//
//  main.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Created by Jomar Andres.
//
//  NEXUS builds its whole interface in code (no storyboards or nibs), so the
//  application delegate is wired up manually here instead of @NSApplicationMain.
//

import Cocoa

let application = NSApplication.shared
let appDelegate = AppDelegate()
application.delegate = appDelegate
_ = NSApplicationMain(CommandLine.argc, CommandLine.unsafeArgv)
