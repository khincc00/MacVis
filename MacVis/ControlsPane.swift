//
//  ControlsPane.swift
//  MacVis
//

import SwiftUI

struct ControlsPane: View {
    @EnvironmentObject var cameraManager: CameraManager

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                exposureSection
                Divider()
                focusSection
                Divider()
                whiteBalanceSection
                Divider()
                imageSection
                Divider()
                framingSection
                Divider()
                resetButton
            }
            .padding(16)
        }
    }

    // MARK: - Exposure

    private var exposureSection: some View {
        SectionView(title: "Exposure", systemImage: "sun.max") {
            Picker("Mode", selection: $cameraManager.settings.exposureMode) {
                ForEach(CameraSettings.ExposureMode.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            .disabled(!cameraManager.supportsManualExposure)

            if !cameraManager.supportsManualExposure {
                Text("Selected device doesn't support manual exposure.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if cameraManager.settings.exposureMode == .manual {
                LabeledSlider(
                    title: "Shutter",
                    value: Binding(
                        get: { fractionFromSeconds(cameraManager.settings.exposureDurationSeconds) },
                        set: { cameraManager.settings.exposureDurationSeconds = secondsFromFraction($0) }
                    ),
                    range: 1...8000,
                    valueFormatter: { "1/\(Int($0))s" }
                )
                LabeledSlider(
                    title: "ISO",
                    value: Binding(
                        get: {
                            let v = Double(cameraManager.settings.iso)
                            let lo = Double(cameraManager.minISO)
                            let hi = max(lo + 1, Double(cameraManager.maxISO))
                            return min(max(v, lo), hi)
                        },
                        set: { cameraManager.settings.iso = Float($0) }
                    ),
                    range: Double(cameraManager.minISO)...max(Double(cameraManager.minISO) + 1, Double(cameraManager.maxISO)),
                    valueFormatter: { String(Int($0)) }
                )
            }
        }
    }

    private func fractionFromSeconds(_ s: Double) -> Double {
        guard s > 0 else { return 60 }
        return 1.0 / s
    }
    private func secondsFromFraction(_ f: Double) -> Double {
        guard f > 0 else { return 1.0 / 60.0 }
        return 1.0 / f
    }

    // MARK: - Focus

    private var focusSection: some View {
        SectionView(title: "Focus", systemImage: "scope") {
            Picker("Mode", selection: $cameraManager.settings.focusMode) {
                ForEach(CameraSettings.FocusMode.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            .disabled(!cameraManager.supportsManualFocus)

            if !cameraManager.supportsManualFocus {
                Text("Selected device doesn't support manual focus.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if cameraManager.settings.focusMode == .manual {
                LabeledSlider(
                    title: "Focus",
                    value: Binding(
                        get: { Double(cameraManager.settings.focusLensPosition) },
                        set: { cameraManager.settings.focusLensPosition = Float($0) }
                    ),
                    range: 0...1,
                    valueFormatter: { String(format: "%.0f%%", $0 * 100) }
                )
                HStack {
                    Text("Near").font(.caption2).foregroundStyle(.secondary)
                    Spacer()
                    Text("Far").font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - White Balance

    private var whiteBalanceSection: some View {
        SectionView(title: "White Balance", systemImage: "thermometer.sun") {
            Picker("Mode", selection: $cameraManager.settings.whiteBalanceMode) {
                ForEach(CameraSettings.WhiteBalanceMode.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            .disabled(!cameraManager.supportsManualWhiteBalance)

            if !cameraManager.supportsManualWhiteBalance {
                Text("Selected device doesn't support manual white balance.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if cameraManager.settings.whiteBalanceMode == .manual {
                LabeledSlider(
                    title: "Temperature",
                    value: Binding(
                        get: { Double(cameraManager.settings.temperature) },
                        set: { cameraManager.settings.temperature = Float($0) }
                    ),
                    range: 2500...10000,
                    valueFormatter: { "\(Int($0)) K" }
                )
                LabeledSlider(
                    title: "Tint",
                    value: Binding(
                        get: { Double(cameraManager.settings.tint) },
                        set: { cameraManager.settings.tint = Float($0) }
                    ),
                    range: -150...150,
                    valueFormatter: { String(Int($0)) }
                )

                HStack(spacing: 6) {
                    wbPresetButton("Tungsten", temp: 3200)
                    wbPresetButton("Fluorescent", temp: 4000)
                    wbPresetButton("Daylight", temp: 5500)
                    wbPresetButton("Cloudy", temp: 6500)
                }
                .padding(.top, 4)
            }
        }
    }

    private func wbPresetButton(_ label: String, temp: Float) -> some View {
        Button(label) {
            cameraManager.settings.temperature = temp
            cameraManager.settings.tint = 0
        }
        .font(.caption)
        .buttonStyle(.bordered)
        .controlSize(.small)
    }

    // MARK: - Image adjustments

    private var imageSection: some View {
        SectionView(title: "Image", systemImage: "slider.horizontal.3") {
            LabeledSlider(
                title: "Brightness",
                value: $cameraManager.settings.brightness,
                range: -0.5...0.5,
                valueFormatter: { String(format: "%+.2f", $0) }
            )
            LabeledSlider(
                title: "Contrast",
                value: $cameraManager.settings.contrast,
                range: 0.5...1.8,
                valueFormatter: { String(format: "%.2f", $0) }
            )
            LabeledSlider(
                title: "Saturation",
                value: $cameraManager.settings.saturation,
                range: 0...2,
                valueFormatter: { String(format: "%.2f", $0) }
            )
            LabeledSlider(
                title: "Sharpness",
                value: $cameraManager.settings.sharpness,
                range: 0...1,
                valueFormatter: { String(format: "%.2f", $0) }
            )
        }
    }

    // MARK: - Framing

    private var framingSection: some View {
        SectionView(title: "Framing", systemImage: "viewfinder") {
            LabeledSlider(
                title: "Zoom",
                value: $cameraManager.settings.zoom,
                range: 1...5,
                valueFormatter: { String(format: "%.1fx", $0) }
            )
            Toggle("Mirror Image", isOn: $cameraManager.settings.mirrored)
                .toggleStyle(.switch)
        }
    }

    // MARK: - Reset

    private var resetButton: some View {
        Button {
            cameraManager.settings = CameraSettings()
        } label: {
            Label("Reset All to Auto", systemImage: "arrow.counterclockwise")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
    }
}

// MARK: - Section helper

struct SectionView<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: systemImage)
                .font(.headline)
            content
        }
    }
}

// MARK: - Labeled slider

struct LabeledSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let valueFormatter: (Double) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.callout)
                Spacer()
                Text(valueFormatter(value))
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(value: $value, in: range)
        }
    }
}
