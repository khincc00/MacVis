//
//  PresetSidebar.swift
//  MacVis
//

import SwiftUI

struct PresetSidebar: View {
    @EnvironmentObject var cameraManager: CameraManager
    @EnvironmentObject var presetStore: PresetStore
    @Binding var showSavePresetSheet: Bool

    @State private var renameTarget: CameraPreset?
    @State private var newName: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Presets")
                    .font(.title3.bold())
                Spacer()
                Button {
                    showSavePresetSheet = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                }
                .buttonStyle(.plain)
                .help("Save current settings as a new preset")
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 8)

            if presetStore.presets.isEmpty {
                emptyState
            } else {
                List {
                    ForEach(presetStore.presets) { preset in
                        PresetRow(preset: preset,
                                  onApply: { cameraManager.apply(preset: preset) },
                                  onRename: { renameTarget = preset; newName = preset.name },
                                  onAssignHotkey: { idx in
                                      presetStore.assignHotkey(idx, to: preset)
                                  },
                                  onDelete: { presetStore.delete(preset) },
                                  onUpdate: {
                                      var updated = preset
                                      updated.settings = cameraManager.settings
                                      presetStore.update(updated)
                                  })
                    }
                }
                .listStyle(.sidebar)
            }

            Divider()
            footer
        }
        .sheet(item: $renameTarget) { target in
            RenamePresetSheet(name: $newName) { newName in
                presetStore.rename(target, to: newName)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray")
                .font(.system(size: 32))
                .foregroundStyle(.secondary)
            Text("No presets yet")
                .font(.callout)
                .foregroundStyle(.secondary)
            Button("Save Current Settings") {
                showSavePresetSheet = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("⌘1–⌘9 to recall presets", systemImage: "command")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Label("⌘S snapshot · ⇧⌘R record", systemImage: "keyboard")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

// MARK: - Preset row

struct PresetRow: View {
    let preset: CameraPreset
    let onApply: () -> Void
    let onRename: () -> Void
    let onAssignHotkey: (Int?) -> Void
    let onDelete: () -> Void
    let onUpdate: () -> Void

    var body: some View {
        Button(action: onApply) {
            HStack(spacing: 10) {
                Image(systemName: "camera.filters")
                    .foregroundStyle(.tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.name)
                        .font(.callout)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        if let dev = preset.deviceName {
                            Text(dev)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
                Spacer()
                if let hk = preset.hotkeyIndex {
                    Text("⌘\(hk)")
                        .font(.caption.monospaced())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.quaternary, in: RoundedRectangle(cornerRadius: 4))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Apply") { onApply() }
            Button("Update with current settings") { onUpdate() }
            Button("Rename…") { onRename() }
            Menu("Assign Hotkey") {
                ForEach(1...9, id: \.self) { i in
                    Button("⌘\(i)") { onAssignHotkey(i) }
                }
                Divider()
                Button("Clear Hotkey") { onAssignHotkey(nil) }
            }
            Divider()
            Button("Delete", role: .destructive) { onDelete() }
        }
    }
}

// MARK: - Rename sheet

struct RenamePresetSheet: View {
    @Binding var name: String
    let onSave: (String) -> Void
    @Environment(\.dismiss) var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Rename Preset").font(.title2.bold())
            TextField("Name", text: $name)
                .textFieldStyle(.roundedBorder)
                .onSubmit(commit)
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Save") { commit() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 380)
    }

    private func commit() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        onSave(trimmed)
        dismiss()
    }
}
