#!/usr/bin/env python3
"""Regenerates NEXUS.xcodeproj/project.pbxproj from the Swift files in NEXUS/.

Run after adding or removing a source file:  python3 scripts/generate_xcodeproj.py
Object IDs are derived from file names, so output is stable between runs.
"""
import hashlib, os, glob
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
def oid(s): return hashlib.md5(s.encode()).hexdigest()[:24].upper()
swift = sorted(os.path.basename(p) for p in glob.glob("NEXUS/*.swift"))
swift.remove("main.swift"); swift.insert(0, "main.swift")
P=oid("project");T=oid("target");MG=oid("maingroup");SG=oid("nexusgroup");RG=oid("resgroup");PG=oid("products")
APP=oid("app");ASSETS=oid("assets");ASSETSB=oid("assetsbuild");PLIST=oid("plist")
SRC=oid("srcphase");FW=oid("fwphase");RES=oid("resphase")
PCL=oid("pcl");TCL=oid("tcl");PD=oid("pdebug");PR=oid("prelease");TD=oid("tdebug");TR=oid("trelease")
fr={f:oid("fr"+f) for f in swift}; bf={f:oid("bf"+f) for f in swift}
L=[]; a=L.append
a("// !$*UTF8*$!\n{\n\tarchiveVersion = 1;\n\tclasses = {\n\t};\n\tobjectVersion = 50;\n\tobjects = {\n")
a("\n/* Begin PBXBuildFile section */\n")
for f in swift: a(f"\t\t{bf[f]} /* {f} in Sources */ = {{isa = PBXBuildFile; fileRef = {fr[f]} /* {f} */; }};\n")
a(f"\t\t{ASSETSB} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {ASSETS} /* Assets.xcassets */; }};\n")
a("/* End PBXBuildFile section */\n\n/* Begin PBXFileReference section */\n")
a(f"\t\t{APP} /* NEXUS.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = NEXUS.app; sourceTree = BUILT_PRODUCTS_DIR; }};\n")
for f in swift: a(f"\t\t{fr[f]} /* {f} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {f}; sourceTree = \"<group>\"; }};\n")
a(f"\t\t{ASSETS} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = \"<group>\"; }};\n")
a(f"\t\t{PLIST} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = \"<group>\"; }};\n")
a("/* End PBXFileReference section */\n\n/* Begin PBXFrameworksBuildPhase section */\n")
a(f"\t\t{FW} /* Frameworks */ = {{\n\t\t\tisa = PBXFrameworksBuildPhase;\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tfiles = (\n\t\t\t);\n\t\t\trunOnlyForDeploymentPostprocessing = 0;\n\t\t}};\n")
a("/* End PBXFrameworksBuildPhase section */\n\n/* Begin PBXGroup section */\n")
a(f"\t\t{MG} = {{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n\t\t\t\t{SG} /* NEXUS */,\n\t\t\t\t{PG} /* Products */,\n\t\t\t);\n\t\t\tsourceTree = \"<group>\";\n\t\t}};\n")
a(f"\t\t{PG} /* Products */ = {{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n\t\t\t\t{APP} /* NEXUS.app */,\n\t\t\t);\n\t\t\tname = Products;\n\t\t\tsourceTree = \"<group>\";\n\t\t}};\n")
ch="".join(f"\t\t\t\t{fr[f]} /* {f} */,\n" for f in swift)
a(f"\t\t{SG} /* NEXUS */ = {{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n{ch}\t\t\t\t{RG} /* Resources */,\n\t\t\t\t{PLIST} /* Info.plist */,\n\t\t\t);\n\t\t\tpath = NEXUS;\n\t\t\tsourceTree = \"<group>\";\n\t\t}};\n")
a(f"\t\t{RG} /* Resources */ = {{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n\t\t\t\t{ASSETS} /* Assets.xcassets */,\n\t\t\t);\n\t\t\tpath = Resources;\n\t\t\tsourceTree = \"<group>\";\n\t\t}};\n")
a("/* End PBXGroup section */\n\n/* Begin PBXNativeTarget section */\n")
a(f"\t\t{T} /* NEXUS */ = {{\n\t\t\tisa = PBXNativeTarget;\n\t\t\tbuildConfigurationList = {TCL} /* Build configuration list for PBXNativeTarget \"NEXUS\" */;\n\t\t\tbuildPhases = (\n\t\t\t\t{SRC} /* Sources */,\n\t\t\t\t{FW} /* Frameworks */,\n\t\t\t\t{RES} /* Resources */,\n\t\t\t);\n\t\t\tbuildRules = (\n\t\t\t);\n\t\t\tdependencies = (\n\t\t\t);\n\t\t\tname = NEXUS;\n\t\t\tproductName = NEXUS;\n\t\t\tproductReference = {APP} /* NEXUS.app */;\n\t\t\tproductType = \"com.apple.product-type.application\";\n\t\t}};\n")
a("/* End PBXNativeTarget section */\n\n/* Begin PBXProject section */\n")
a(f"\t\t{P} /* Project object */ = {{\n\t\t\tisa = PBXProject;\n\t\t\tattributes = {{\n\t\t\t\tLastSwiftUpdateCheck = 1010;\n\t\t\t\tLastUpgradeCheck = 1010;\n\t\t\t\tORGANIZATIONNAME = \"Jomar Andres\";\n\t\t\t\tTargetAttributes = {{\n\t\t\t\t\t{T} = {{\n\t\t\t\t\t\tCreatedOnToolsVersion = 10.1;\n\t\t\t\t\t}};\n\t\t\t\t}};\n\t\t\t}};\n\t\t\tbuildConfigurationList = {PCL} /* Build configuration list for PBXProject \"NEXUS\" */;\n\t\t\tcompatibilityVersion = \"Xcode 9.3\";\n\t\t\tdevelopmentRegion = en;\n\t\t\thasScannedForEncodings = 0;\n\t\t\tknownRegions = (\n\t\t\t\ten,\n\t\t\t\tBase,\n\t\t\t);\n\t\t\tmainGroup = {MG};\n\t\t\tproductRefGroup = {PG} /* Products */;\n\t\t\tprojectDirPath = \"\";\n\t\t\tprojectRoot = \"\";\n\t\t\ttargets = (\n\t\t\t\t{T} /* NEXUS */,\n\t\t\t);\n\t\t}};\n")
a("/* End PBXProject section */\n\n/* Begin PBXResourcesBuildPhase section */\n")
a(f"\t\t{RES} /* Resources */ = {{\n\t\t\tisa = PBXResourcesBuildPhase;\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tfiles = (\n\t\t\t\t{ASSETSB} /* Assets.xcassets in Resources */,\n\t\t\t);\n\t\t\trunOnlyForDeploymentPostprocessing = 0;\n\t\t}};\n")
a("/* End PBXResourcesBuildPhase section */\n\n/* Begin PBXSourcesBuildPhase section */\n")
sf="".join(f"\t\t\t\t{bf[f]} /* {f} in Sources */,\n" for f in swift)
a(f"\t\t{SRC} /* Sources */ = {{\n\t\t\tisa = PBXSourcesBuildPhase;\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tfiles = (\n{sf}\t\t\t);\n\t\t\trunOnlyForDeploymentPostprocessing = 0;\n\t\t}};\n")
a("/* End PBXSourcesBuildPhase section */\n\n/* Begin XCBuildConfiguration section */\n")
def cfg(i,name,settings):
    body="".join(f"\t\t\t\t{k} = {v};\n" for k,v in settings)
    a(f"\t\t{i} /* {name} */ = {{\n\t\t\tisa = XCBuildConfiguration;\n\t\t\tbuildSettings = {{\n{body}\t\t\t}};\n\t\t\tname = {name};\n\t\t}};\n")
common=[("ALWAYS_SEARCH_USER_PATHS","NO"),("CLANG_ANALYZER_NONNULL","YES"),("CLANG_CXX_LANGUAGE_STANDARD","\"gnu++14\""),("CLANG_ENABLE_MODULES","YES"),("CLANG_ENABLE_OBJC_ARC","YES"),("CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS","YES"),("CLANG_WARN_UNREACHABLE_CODE","YES"),("CODE_SIGN_IDENTITY","\"-\""),("ENABLE_STRICT_OBJC_MSGSEND","YES"),("GCC_C_LANGUAGE_STANDARD","gnu11"),("GCC_NO_COMMON_BLOCKS","YES"),("GCC_WARN_UNUSED_VARIABLE","YES"),("MACOSX_DEPLOYMENT_TARGET","10.13"),("SDKROOT","macosx"),("SWIFT_VERSION","4.2")]
cfg(PD,"Debug",common+[("COPY_PHASE_STRIP","NO"),("DEBUG_INFORMATION_FORMAT","dwarf"),("ENABLE_TESTABILITY","YES"),("GCC_DYNAMIC_NO_PIC","NO"),("GCC_OPTIMIZATION_LEVEL","0"),("GCC_PREPROCESSOR_DEFINITIONS","(\n\t\t\t\t\t\"DEBUG=1\",\n\t\t\t\t\t\"$(inherited)\",\n\t\t\t\t)"),("MTL_ENABLE_DEBUG_INFO","YES"),("ONLY_ACTIVE_ARCH","YES"),("SWIFT_ACTIVE_COMPILATION_CONDITIONS","DEBUG"),("SWIFT_OPTIMIZATION_LEVEL","\"-Onone\"")])
cfg(PR,"Release",common+[("COPY_PHASE_STRIP","NO"),("DEAD_CODE_STRIPPING","YES"),("DEBUG_INFORMATION_FORMAT","\"dwarf-with-dsym\""),("ENABLE_NS_ASSERTIONS","NO"),("GCC_OPTIMIZATION_LEVEL","s"),("MTL_ENABLE_DEBUG_INFO","NO"),("ONLY_ACTIVE_ARCH","NO"),("SWIFT_COMPILATION_MODE","wholemodule"),("SWIFT_OPTIMIZATION_LEVEL","\"-O\""),("VALIDATE_PRODUCT","YES")])
tcommon=[("ARCHS","x86_64"),("VALID_ARCHS","x86_64"),("ASSETCATALOG_COMPILER_APPICON_NAME","AppIcon"),("CODE_SIGN_IDENTITY","\"-\""),("CODE_SIGN_STYLE","Manual"),("COMBINE_HIDPI_IMAGES","YES"),("DEVELOPMENT_TEAM","\"\""),("INFOPLIST_FILE","NEXUS/Info.plist"),("LD_RUNPATH_SEARCH_PATHS","(\n\t\t\t\t\t\"$(inherited)\",\n\t\t\t\t\t\"@executable_path/../Frameworks\",\n\t\t\t\t)"),("MACOSX_DEPLOYMENT_TARGET","10.13"),("PRODUCT_BUNDLE_IDENTIFIER","\"com.jomarandres.nexus-desktop\""),("PRODUCT_NAME","NEXUS"),("PROVISIONING_PROFILE_SPECIFIER","\"\""),("SWIFT_VERSION","4.2")]
cfg(TD,"Debug",tcommon)
cfg(TR,"Release",tcommon+[("DEAD_CODE_STRIPPING","YES"),("STRIP_INSTALLED_PRODUCT","YES"),("STRIP_STYLE","all")])
a("/* End XCBuildConfiguration section */\n\n/* Begin XCConfigurationList section */\n")
a(f"\t\t{PCL} /* Build configuration list for PBXProject \"NEXUS\" */ = {{\n\t\t\tisa = XCConfigurationList;\n\t\t\tbuildConfigurations = (\n\t\t\t\t{PD} /* Debug */,\n\t\t\t\t{PR} /* Release */,\n\t\t\t);\n\t\t\tdefaultConfigurationIsVisible = 0;\n\t\t\tdefaultConfigurationName = Release;\n\t\t}};\n")
a(f"\t\t{TCL} /* Build configuration list for PBXNativeTarget \"NEXUS\" */ = {{\n\t\t\tisa = XCConfigurationList;\n\t\t\tbuildConfigurations = (\n\t\t\t\t{TD} /* Debug */,\n\t\t\t\t{TR} /* Release */,\n\t\t\t);\n\t\t\tdefaultConfigurationIsVisible = 0;\n\t\t\tdefaultConfigurationName = Release;\n\t\t}};\n")
a("/* End XCConfigurationList section */\n\t};\n\trootObject = "+P+" /* Project object */;\n}\n")
open("NEXUS.xcodeproj/project.pbxproj","w").write("".join(L))
print(f"Wrote project with {len(swift)} Swift files")
