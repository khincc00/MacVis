//
//  MacVisApp.swift
//  MacVis
//
//  Manual webcam control with presets for macOS
//

import SwiftUI

@main
struct MacVisApp: App {
    @StateObject private var cameraManager = CameraManager()
    @StateObject private var presetStore = PresetStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(cameraManager)
                .environmentObject(presetStore)
                .frame(minWidth: 1100, minHeight: 700)
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
        .commands {
            CommandGroup(replacing: .newItem) { }
            CommandMenu("Camera") {
                Button("Refresh Devices") {
                    cameraManager.discoverDevices()
                }
                .keyboardShortcut("r", modifiers: [.command])

                Divider()

                Button("Start / Stop Recording") {
                    cameraManager.toggleRecording()
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])

                Button("Save Snapshot") {
                    cameraManager.saveSnapshot()
                }
                .keyboardShortcut("s", modifiers: [.command])
            }
        }
    }
}
