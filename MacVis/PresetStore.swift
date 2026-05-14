//
//  PresetStore.swift
//  MacVis
//
//  Persists user-defined camera presets to disk so they survive restarts.
//

import Foundation
import Combine

final class PresetStore: ObservableObject {

    @Published private(set) var presets: [CameraPreset] = []

    private let fileURL: URL = {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory,
                                                  in: .userDomainMask).first!
        let folder = appSupport.appendingPathComponent("MacVis", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("presets.json")
    }()

    init() {
        load()
        if presets.isEmpty {
            seedDefaults()
        }
    }

    // MARK: - CRUD

    func add(_ preset: CameraPreset) {
        presets.append(preset)
        save()
    }

    func update(_ preset: CameraPreset) {
        guard let idx = presets.firstIndex(where: { $0.id == preset.id }) else { return }
        presets[idx] = preset
        save()
    }

    func delete(_ preset: CameraPreset) {
        presets.removeAll { $0.id == preset.id }
        save()
    }

    func rename(_ preset: CameraPreset, to newName: String) {
        guard let idx = presets.firstIndex(where: { $0.id == preset.id }) else { return }
        presets[idx].name = newName
        save()
    }

    func assignHotkey(_ index: Int?, to preset: CameraPreset) {
        // Clear existing hotkey on others
        if let index {
            for i in presets.indices where presets[i].hotkeyIndex == index {
                presets[i].hotkeyIndex = nil
            }
        }
        if let idx = presets.firstIndex(where: { $0.id == preset.id }) {
            presets[idx].hotkeyIndex = index
        }
        save()
    }

    func preset(forHotkey index: Int) -> CameraPreset? {
        presets.first { $0.hotkeyIndex == index }
    }

    // MARK: - Persistence

    private func save() {
        do {
            let data = try JSONEncoder().encode(presets)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("PresetStore save error: \(error)")
        }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            presets = try JSONDecoder().decode([CameraPreset].self, from: data)
        } catch {
            print("PresetStore load error: \(error)")
        }
    }

    // MARK: - Defaults

    private func seedDefaults() {
        var meeting = CameraSettings()
        meeting.exposureMode = .auto
        meeting.whiteBalanceMode = .manual
        meeting.temperature = 5200
        meeting.brightness = 0.05
        meeting.contrast = 1.05
        meeting.saturation = 1.0
        meeting.sharpness = 0.2

        var lowLight = CameraSettings()
        lowLight.exposureMode = .manual
        lowLight.iso = 800
        lowLight.exposureDurationSeconds = 1.0 / 30.0
        lowLight.whiteBalanceMode = .manual
        lowLight.temperature = 3200
        lowLight.brightness = 0.1
        lowLight.contrast = 1.1

        var studio = CameraSettings()
        studio.exposureMode = .manual
        studio.iso = 200
        studio.exposureDurationSeconds = 1.0 / 60.0
        studio.whiteBalanceMode = .manual
        studio.temperature = 5500
        studio.contrast = 1.1
        studio.saturation = 1.05
        studio.sharpness = 0.3

        presets = [
            CameraPreset(name: "Meeting (Daylight)", settings: meeting, hotkeyIndex: 1),
            CameraPreset(name: "Low Light Room", settings: lowLight, hotkeyIndex: 2),
            CameraPreset(name: "Studio Streaming", settings: studio, hotkeyIndex: 3),
        ]
        save()
    }
}
