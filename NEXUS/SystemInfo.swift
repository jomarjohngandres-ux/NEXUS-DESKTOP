//
//  SystemInfo.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Read-only hardware and OS information from public APIs available on
//  macOS 10.13: sysctl, Mach host statistics, IOKit power sources and
//  URL resource values. Every reading has a safe fallback, so a missing
//  battery (e.g. a Mac mini) or an unreadable value never crashes NEXUS.
//
//  Readings are taken on demand (when the dashboard refreshes, once per
//  minute while the window is visible) — never in a tight polling loop.
//

import Foundation
import IOKit.ps

struct BatteryStatus {
    let percentage: Int
    let isCharging: Bool
    let isOnACPower: Bool
}

struct StorageStatus {
    let available: Int64
    let total: Int64
    var used: Int64 { return max(0, total - available) }
    var usedFraction: Double { return total > 0 ? Double(used) / Double(total) : 0 }
}

struct MemoryStatus {
    let used: UInt64
    let total: UInt64
    var usedFraction: Double { return total > 0 ? Double(used) / Double(total) : 0 }
}

enum SystemInfo {

    // MARK: Static facts (cached — they never change while running)

    /// e.g. "MacBookAir3,1"
    static let modelIdentifier: String = sysctlString("hw.model") ?? "Mac"

    /// Friendly model name for common identifiers, including the A1370.
    static let modelName: String = {
        let id = modelIdentifier
        let known: [String: String] = [
            "MacBookAir3,1": "MacBook Air (11-inch, Late 2010)",
            "MacBookAir3,2": "MacBook Air (13-inch, Late 2010)",
            "MacBookAir4,1": "MacBook Air (11-inch, Mid 2011)",
            "MacBookAir4,2": "MacBook Air (13-inch, Mid 2011)",
            "MacBookAir5,1": "MacBook Air (11-inch, Mid 2012)",
            "MacBookAir5,2": "MacBook Air (13-inch, Mid 2012)"
        ]
        if let name = known[id] { return name }
        if id.hasPrefix("MacBookAir") { return "MacBook Air" }
        if id.hasPrefix("MacBookPro") { return "MacBook Pro" }
        if id.hasPrefix("MacBook") { return "MacBook" }
        if id.hasPrefix("iMac") { return "iMac" }
        if id.hasPrefix("Macmini") { return "Mac mini" }
        if id.hasPrefix("MacPro") { return "Mac Pro" }
        return id
    }()

    /// True for the 2010–2011 MacBook Air family NEXUS is tuned for.
    static var isLegacyMacBookAir: Bool {
        return modelIdentifier.hasPrefix("MacBookAir3,") || modelIdentifier.hasPrefix("MacBookAir4,")
    }

    /// e.g. "Intel(R) Core(TM)2 Duo CPU U9400 @ 1.40GHz"
    static let cpuBrand: String = {
        let raw = sysctlString("machdep.cpu.brand_string") ?? "Intel processor"
        return raw.replacingOccurrences(of: "(R)", with: "")
            .replacingOccurrences(of: "(TM)", with: "")
            .replacingOccurrences(of: "  ", with: " ")
            .trimmingCharacters(in: .whitespaces)
    }()

    static let cpuCoreCount: Int = ProcessInfo.processInfo.processorCount

    static let physicalMemory: UInt64 = ProcessInfo.processInfo.physicalMemory

    /// e.g. "macOS High Sierra 10.13.6"
    static let osDescription: String = {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let number = version.patchVersion > 0
            ? "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
            : "\(version.majorVersion).\(version.minorVersion)"
        let names: [Int: String] = [
            11: "El Capitan", 12: "Sierra", 13: "High Sierra", 14: "Mojave", 15: "Catalina"
        ]
        if version.majorVersion == 10, let name = names[version.minorVersion] {
            let prefix = version.minorVersion >= 12 ? "macOS" : "OS X"
            return "\(prefix) \(name) \(number)"
        }
        return "macOS \(number)"
    }()

    // MARK: Live readings

    /// nil when the Mac has no internal battery or IOKit gives no data.
    static func battery() -> BatteryStatus? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() else {
            return nil
        }
        let sources = list as NSArray
        for source in sources {
            guard let unmanaged = IOPSGetPowerSourceDescription(info, source as CFTypeRef),
                  let description = unmanaged.takeUnretainedValue() as? [String: Any] else { continue }
            // Only the internal battery, not UPS units.
            if let type = description["Type"] as? String, type != "InternalBattery" { continue }
            guard let current = description["Current Capacity"] as? Int,
                  let maximum = description["Max Capacity"] as? Int, maximum > 0 else { continue }
            let charging = description["Is Charging"] as? Bool ?? false
            let state = description["Power Source State"] as? String
            let percent = Int((Double(current) / Double(maximum) * 100).rounded())
            return BatteryStatus(percentage: min(100, max(0, percent)),
                                 isCharging: charging,
                                 isOnACPower: state == "AC Power")
        }
        return nil
    }

    /// Startup disk usage.
    static func storage() -> StorageStatus? {
        let root = URL(fileURLWithPath: "/")
        guard let values = try? root.resourceValues(forKeys: [.volumeAvailableCapacityKey, .volumeTotalCapacityKey]),
              let available = values.volumeAvailableCapacity,
              let total = values.volumeTotalCapacity else {
            return nil
        }
        return StorageStatus(available: Int64(available), total: Int64(total))
    }

    /// "Used" memory as Activity Monitor roughly reports it: active + wired +
    /// compressed pages. Cached/inactive memory is treated as available.
    static func memory() -> MemoryStatus? {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)
        let result: kern_return_t = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { reboundPointer in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, reboundPointer, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        let pageSize = UInt64(getpagesize())
        let usedPages = UInt64(stats.active_count) + UInt64(stats.wire_count) + UInt64(stats.compressor_page_count)
        let total = physicalMemory
        return MemoryStatus(used: min(total, usedPages * pageSize), total: total)
    }

    // MARK: Formatting

    static func formatBytes(_ bytes: Int64) -> String {
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    static func formatMemory(_ bytes: UInt64) -> String {
        return ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .memory)
    }

    // MARK: sysctl

    private static func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
        return String(cString: buffer)
    }
}
