//
//  ControlsPanel.swift
//  Right-side panel with all manual controls.
//

import SwiftUI
import AVFoundation

struct ControlsPanel: View {
    @EnvironmentObject var camera: CameraManager

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {

                // Exposure
                ControlSection(title: "Exposure",
                               icon: "sun.max.fill",
                               supported: camera.supportsExposureManual || camera.supportsExposureBias) {
                    if camera.supportsExposureManual {
                        Picker("Mode", selection: Binding(
                            get: { camera.exposureMode == .custom ? "Manual" : "Auto" },
                            set: { newVal in
                                if newVal == "Manual" {
                                    camera.applyManualExposure(
                                        durationNorm: camera.exposureDurationNormalized,
                                        isoNorm: camera.isoNormalized)
                                } else {
                                    camera.setExposureMode(.continuousAutoExposure)
                                }
                            })) {
                            Text("Auto").tag("Auto")
                            Text("Manual").tag("Manual")
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()

                        if camera.exposureMode == .custom {
                            LabeledSlider(label: "Shutter",
                                          value: Binding(
                                            get: { camera.exposureDurationNormalized },
                                            set: { v in
                                                camera.applyManualExposure(
                                                    durationNorm: v,
                                                    isoNorm: camera.isoNormalized)
                                            }),
                                          range: 0...1,
                                          valueLabel: shutterLabel)
                            LabeledSlider(label: "ISO",
                                          value: Binding(
                                            get: { camera.isoNormalized },
                                            set: { v in
                                                camera.applyManualExposure(
                                                    durationNorm: camera.exposureDurationNormalized,
                                                    isoNorm: v)
                                            }),
                                          range: 0...1,
                                          valueLabel: { _ in String(format: "%.0f", camera.iso) })
                        }
                    }
                    if camera.supportsExposureBias {
                        LabeledSlider(label: "EV Bias",
                                      value: Binding(
                                        get: { Double(camera.exposureTargetBias) },
                                        set: { camera.setExposureBias(Float($0)) }),
                                      range: -3...3,
                                      valueLabel: { v in String(format: "%+.1f EV", v) })
                    }
                }

                // Focus
                ControlSection(title: "Focus",
                               icon: "camera.metering.center.weighted",
                               supported: camera.supportsFocusManual) {
                    Picker("Mode", selection: Binding(
                        get: { camera.focusMode == .locked ? "Manual" : "Auto" },
                        set: { v in
                            if v == "Manual" {
                                camera.setFocusMode(.locked)
                                camera.setLensPosition(camera.lensPosition)
                            } else {
                                camera.setFocusMode(.continuousAutoFocus)
                            }
                        })) {
                        Text("Auto").tag("Auto")
                        Text("Manual").tag("Manual")
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()

                    if camera.focusMode == .locked {
                        LabeledSlider(label: "Distance",
                                      value: Binding(
                                        get: { Double(camera.lensPosition) },
                                        set: { camera.setLensPosition(Float($0)) }),
                                      range: 0...1,
                                      valueLabel: { v in
                                          v < 0.05 ? "Near" : (v > 0.95 ? "Far" : String(format: "%.0f%%", v * 100))
                                      })
                    }
                }

                // White Balance
                ControlSection(title: "White Balance",
                               icon: "thermometer.sun.fill",
                               supported: camera.supportsWhiteBalanceManual) {
                    Picker("Mode", selection: Binding(
                        get: { camera.whiteBalanceMode == .locked ? "Manual" : "Auto" },
                        set: { v in
                            if v == "Manual" {
                                camera.applyTemperatureTint(temp: camera.temperature,
                                                            tint: camera.tint)
                            } else {
                                camera.setWhiteBalanceMode(.continuousAutoWhiteBalance)
                            }
                        })) {
                        Text("Auto").tag("Auto")
                        Text("Manual").tag("Manual")
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()

                    if camera.whiteBalanceMode == .locked {
                        LabeledSlider(label: "Temp",
                                      value: Binding(
                                        get: { Double(camera.temperature) },
                                        set: { camera.applyTemperatureTint(temp: Float($0),
                                                                           tint: camera.tint) }),
                                      range: 2500...8500,
                                      valueLabel: { v in "\(Int(v)) K" })
                        LabeledSlider(label: "Tint",
                                      value: Binding(
                                        get: { Double(camera.tint) },
                                        set: { camera.applyTemperatureTint(temp: camera.temperature,
                                                                           tint: Float($0)) }),
                                      range: -150...150,
                                      valueLabel: { v in String(format: "%+.0f", v) })

                        HStack(spacing: 6) {
                            wbPresetButton("Tungsten", temp: 3200, tint: 0)
                            wbPresetButton("Daylight", temp: 5500, tint: 0)
                            wbPresetButton("Cloudy", temp: 6500, tint: 5)
                            wbPresetButton("Shade", temp: 7500, tint: 10)
                        }
                    }
                }

                // Zoom
                ControlSection(title: "Zoom",
                               icon: "plus.magnifyingglass",
                               supported: camera.supportsZoom) {
                    LabeledSlider(label: "Factor",
                                  value: Binding(
                                    get: { Double(camera.zoomFactor) },
                                    set: { camera.setZoom(CGFloat($0)) }),
                                  range: 1...Double(camera.maxZoomFactor),
                                  valueLabel: { v in String(format: "%.1f×", v) })
                }

                Spacer(minLength: 0)
            }
            .padding(18)
        }
    }

    private func shutterLabel(_ norm: Double) -> String {
        guard let device = camera.selectedDevice else { return "—" }
        let minSec = max(CMTimeGetSeconds(device.activeFormat.minExposureDuration), 1.0/10000.0)
        let maxSec = min(CMTimeGetSeconds(device.activeFormat.maxExposureDuration), 1.0)
        let sec = exp(log(minSec) + (log(maxSec) - log(minSec)) * norm)
        if sec >= 1 {
            return String(format: "%.1fs", sec)
        } else {
            return "1/\(Int(1.0 / sec))"
        }
    }

    private func wbPresetButton(_ label: String, temp: Float, tint: Float) -> some View {
        Button(label) {
            camera.applyTemperatureTint(temp: temp, tint: tint)
        }
        .font(.caption)
        .buttonStyle(.bordered)
        .controlSize(.small)
    }
}

// MARK: - Reusable

struct ControlSection<Content: View>: View {
    let title: String
    let icon: String
    let supported: Bool
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: icon).foregroundStyle(.tint)
                Text(title).font(.headline)
                if !supported {
                    Text("Not supported")
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.gray.opacity(0.2))
                        .clipShape(Capsule())
                }
            }
            if supported {
                content
            } else {
                Text("This camera does not expose this control.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(Color(NSColor.controlBackgroundColor).opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct LabeledSlider: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let valueLabel: (Double) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text(valueLabel(value))
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.primary)
            }
            Slider(value: $value, in: range)
                .controlSize(.small)
        }
    }
}
