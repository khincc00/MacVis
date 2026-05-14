//
//  CameraSettings.swift
//  MacVis
//

import Foundation
import AVFoundation

/// A snapshot of all manually controllable camera parameters.
/// Stored values are normalized so presets remain portable between devices.
struct CameraSettings: Codable, Equatable {
    // Exposure
    var exposureMode: ExposureMode = .auto
    var exposureDurationSeconds: Double = 1.0 / 60.0   // 1/60s default
    var iso: Float = 200

    // Focus
    var focusMode: FocusMode = .auto
    var focusLensPosition: Float = 0.5  // 0.0 = near, 1.0 = far

    // White Balance
    var whiteBalanceMode: WhiteBalanceMode = .auto
    var temperature: Float = 5500       // Kelvin
    var tint: Float = 0                 // -150 to 150

    // Image adjustments (post-processing)
    var brightness: Double = 0          // -1 .. 1
    var contrast: Double = 1            // 0 .. 2
    var saturation: Double = 1          // 0 .. 2
    var sharpness: Double = 0           // 0 .. 1

    // Zoom (digital crop applied to preview / output)
    var zoom: Double = 1.0              // 1.0 .. 5.0

    // Mirror
    var mirrored: Bool = false

    enum ExposureMode: String, Codable, CaseIterable, Identifiable {
        case auto, manual
        var id: String { rawValue }
        var label: String { self == .auto ? "Auto" : "Manual" }
    }

    enum FocusMode: String, Codable, CaseIterable, Identifiable {
        case auto, manual
        var id: String { rawValue }
        var label: String { self == .auto ? "Auto" : "Manual" }
    }

    enum WhiteBalanceMode: String, Codable, CaseIterable, Identifiable {
        case auto, manual
        var id: String { rawValue }
        var label: String { self == .auto ? "Auto" : "Manual" }
    }
}

/// A user-saved preset of camera settings.
struct CameraPreset: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var settings: CameraSettings
    var createdAt: Date = Date()
    var deviceName: String?

    /// Optional hotkey index (1-9) for quick recall.
    var hotkeyIndex: Int?
}
