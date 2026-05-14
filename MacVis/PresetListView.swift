//
//  PresetListView.swift
//  Sidebar list of saved presets with apply / rename / delete.
//

import SwiftUI

struct PresetListView: View {
    @EnvironmentObject var presetStore: PresetStore
    @EnvironmentObject var cameraManager: CameraManager
    @Binding var showingSaveSheet: Bool

    @State private var renaming: CameraPreset?
    @State private var renameText: String = ""
    @State private var hoveredID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("PRESETS")
                    .font(.caption).fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    showingSaveSheet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
                .help("Save current settings as a new preset")
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 8)

            if presetStore.presets.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "tray")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("No presets yet")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("Adjust settings, then click +")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(presetStore.presets) { preset in
                            presetRow(preset)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.bottom, 10)
                }
            }
        }
        .sheet(item: $renaming) { preset in
            renameSheet(for: preset)
        }
    }

    private func presetRow(_ preset: CameraPreset) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "slider.horizontal.3")
                .foregroundStyle(.tint)
                .frame(width: 16)
            VStack(alignment: .leading, spacing: 1) {
                Text(preset.name)
                    .font(.callout)
                    .lineLimit(1)
                Text(presetSubtitle(preset))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            if hoveredID == preset.id {
                Menu {
                    Button("Apply") { cameraManager.apply(preset: preset) }
                    Button("Rename…") {
                        renameText = preset.name
                        renaming = preset
                    }
                    Button("Update with Current Settings") {
                        var updated = cameraManager.currentSnapshotAsPreset(name: preset.name)
                        updated.id = preset.id
                        updated.createdAt = preset.createdAt
                        presetStore.update(updated)
                    }
                    Divider()
                    Button("Delete", role: .destructive) {
                        presetStore.delete(preset)
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .frame(width: 22)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(hoveredID == preset.id ? Color.accentColor.opacity(0.12) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
        .onHover { hovering in
            hoveredID = hovering ? preset.id : (hoveredID == preset.id ? nil : hoveredID)
        }
        .onTapGesture {
            cameraManager.apply(preset: preset)
        }
        .help("Click to apply • ⋯ for more options")
    }

    private func presetSubtitle(_ p: CameraPreset) -> String {
        var parts: [String] = []
        if let n = p.deviceLocalizedName { parts.append(n) }
        if p.exposureMode == "custom" { parts.append("Exp✓") }
        if p.focusMode == "locked"    { parts.append("Focus✓") }
        if p.whiteBalanceMode == "locked" { parts.append("WB✓") }
        if p.zoom > 1.05 { parts.append(String(format: "%.1f×", p.zoom)) }
        return parts.joined(separator: " · ")
    }

    private func renameSheet(for preset: CameraPreset) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Rename Preset").font(.headline)
            TextField("Preset name", text: $renameText)
                .textFieldStyle(.roundedBorder)
                .onSubmit {
                    presetStore.rename(preset, to: renameText)
                    renaming = nil
                }
            HStack {
                Spacer()
                Button("Cancel") { renaming = nil }
                    .keyboardShortcut(.cancelAction)
                Button("Save") {
                    let t = renameText.trimmingCharacters(in: .whitespaces)
                    if !t.isEmpty {
                        presetStore.rename(preset, to: t)
                    }
                    renaming = nil
                }
                .keyboardShortcut(.defaultAction)
                .disabled(renameText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(22)
        .frame(width: 360)
    }
}
