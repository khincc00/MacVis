//
//  ContentView.swift
//  MacVis
//

import SwiftUI
import AVFoundation

struct ContentView: View {
    @EnvironmentObject var cameraManager: CameraManager
    @EnvironmentObject var presetStore: PresetStore

    @State private var showSavePresetSheet = false
    @State private var newPresetName = ""

    var body: some View {
        NavigationSplitView {
            PresetSidebar(showSavePresetSheet: $showSavePresetSheet)
                .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 320)
        } content: {
            PreviewPane()
                .navigationSplitViewColumnWidth(min: 500, ideal: 700)
        } detail: {
            ControlsPane()
                .navigationSplitViewColumnWidth(min: 320, ideal: 360, max: 420)
        }
        .navigationTitle("MacVis")
        .toolbar { toolbarContent }
        .sheet(isPresented: $showSavePresetSheet) {
            SavePresetSheet(name: $newPresetName) { name in
                let preset = CameraPreset(
                    name: name,
                    settings: cameraManager.settings,
                    deviceName: cameraManager.selectedDevice?.localizedName
                )
                presetStore.add(preset)
            }
        }
        .alert("Camera Error",
               isPresented: Binding(
                get: { cameraManager.errorMessage != nil },
                set: { if !$0 { cameraManager.errorMessage = nil } }
               ),
               actions: { Button("OK") { cameraManager.errorMessage = nil } },
               message: { Text(cameraManager.errorMessage ?? "") })
        .background(KeyEventHandler { event in
            handleHotkey(event)
        })
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            DevicePicker()
        }
        ToolbarItem(placement: .primaryAction) {
            Button {
                cameraManager.toggleRecording()
            } label: {
                Label(cameraManager.isRecording ? "Stop" : "Record",
                      systemImage: cameraManager.isRecording ? "stop.circle.fill" : "record.circle")
                    .foregroundStyle(cameraManager.isRecording ? .red : .primary)
            }
            .help("⇧⌘R")
        }
        ToolbarItem(placement: .primaryAction) {
            Button {
                cameraManager.saveSnapshot()
            } label: {
                Label("Snapshot", systemImage: "camera.aperture")
            }
            .help("⌘S")
        }
        ToolbarItem(placement: .primaryAction) {
            Button {
                showSavePresetSheet = true
            } label: {
                Label("Save Preset", systemImage: "square.and.arrow.down")
            }
        }
    }

    private func handleHotkey(_ event: NSEvent) -> Bool {
        guard event.modifierFlags.contains(.command),
              let chars = event.charactersIgnoringModifiers,
              let digit = Int(chars), digit >= 1 && digit <= 9,
              let preset = presetStore.preset(forHotkey: digit) else { return false }
        cameraManager.apply(preset: preset)
        return true
    }
}

// MARK: - Toolbar device picker

struct DevicePicker: View {
    @EnvironmentObject var cameraManager: CameraManager

    var body: some View {
        Menu {
            ForEach(cameraManager.availableDevices, id: \.uniqueID) { device in
                Button {
                    cameraManager.selectedDevice = device
                } label: {
                    HStack {
                        Text(device.localizedName)
                        if cameraManager.selectedDevice?.uniqueID == device.uniqueID {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
            Divider()
            Button("Refresh Devices") { cameraManager.discoverDevices() }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "video.fill")
                Text(cameraManager.selectedDevice?.localizedName ?? "No Camera")
                    .lineLimit(1)
            }
        }
        .menuStyle(.borderlessButton)
        .frame(minWidth: 180)
    }
}

// MARK: - Save preset sheet

struct SavePresetSheet: View {
    @Binding var name: String
    let onSave: (String) -> Void
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Save Preset")
                .font(.title2.bold())
            Text("Save the current exposure, focus, white balance and image settings as a reusable preset.")
                .foregroundStyle(.secondary)
                .font(.callout)
            TextField("Preset name", text: $name)
                .textFieldStyle(.roundedBorder)
                .onSubmit { commit() }
            HStack {
                Spacer()
                Button("Cancel") {
                    name = ""
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                Button("Save") { commit() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 420)
    }

    private func commit() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        onSave(trimmed)
        name = ""
        dismiss()
    }
}

// MARK: - Key event handler (for ⌘1–⌘9 preset hotkeys)

struct KeyEventHandler: NSViewRepresentable {
    let onKey: (NSEvent) -> Bool

    func makeNSView(context: Context) -> NSView {
        let v = KeyView()
        v.onKey = onKey
        return v
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        (nsView as? KeyView)?.onKey = onKey
    }

    final class KeyView: NSView {
        var onKey: ((NSEvent) -> Bool)?
        override var acceptsFirstResponder: Bool { true }
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            window?.makeFirstResponder(self)
        }
        override func keyDown(with event: NSEvent) {
            if onKey?(event) == true { return }
            super.keyDown(with: event)
        }
    }
}
