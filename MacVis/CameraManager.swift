//
//  CameraManager.swift
//  MacVis
//
//  Discovers cameras, applies manual settings, drives preview,
//  and exposes recording / snapshot helpers.
//
//  Threading model:
//  - `@Published` state is updated only on the main thread.
//  - All AVCaptureSession mutations happen on `sessionQueue`.
//  - Sample buffers arrive on `videoOutputQueue` and read a
//    lock-protected snapshot of `settings`.
//

import Foundation
import AVFoundation
import CoreImage
import AppKit
import Combine

final class CameraManager: NSObject, ObservableObject {

    // MARK: - Published state (main-thread only)

    @Published var availableDevices: [AVCaptureDevice] = []
    @Published var selectedDevice: AVCaptureDevice? {
        didSet {
            guard oldValue?.uniqueID != selectedDevice?.uniqueID else { return }
            configureSession()
        }
    }

    @Published var settings: CameraSettings = CameraSettings() {
        didSet {
            settingsLock.lock()
            settingsMirror = settings
            settingsLock.unlock()
            applySettings()
        }
    }

    @Published var isRunning: Bool = false
    @Published var isRecording: Bool = false
    @Published var errorMessage: String?
    @Published var currentFrame: CGImage?

    // Capabilities
    @Published var minISO: Float = 0
    @Published var maxISO: Float = 1600
    @Published var minExposureDuration: Double = 1.0 / 8000
    @Published var maxExposureDuration: Double = 1.0
    @Published var supportsManualExposure: Bool = false
    @Published var supportsManualFocus: Bool = false
    @Published var supportsManualWhiteBalance: Bool = false

    // MARK: - Capture pipeline

    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "macvis.session.queue")
    private let videoOutputQueue = DispatchQueue(label: "macvis.video.queue")

    private var videoInput: AVCaptureDeviceInput?
    private var videoDataOutput: AVCaptureVideoDataOutput?
    private var movieOutput: AVCaptureMovieFileOutput?
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    // Lock-protected snapshot of settings for off-main reads
    private var settingsMirror = CameraSettings()
    private let settingsLock = NSLock()

    // MARK: - Lifecycle

    override init() {
        super.init()
        session.sessionPreset = .high
        requestAuthorizationAndDiscover()
    }

    private func requestAuthorizationAndDiscover() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            discoverDevices()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted {
                        self?.discoverDevices()
                    } else {
                        self?.errorMessage = "Camera access denied. Enable it in System Settings → Privacy & Security → Camera."
                    }
                }
            }
        default:
            errorMessage = "Camera access denied. Enable it in System Settings → Privacy & Security → Camera."
        }
    }

    // MARK: - Device discovery

    func discoverDevices() {
        var types: [AVCaptureDevice.DeviceType] = [.builtInWideAngleCamera, .externalUnknown]
        if #available(macOS 14.0, *) {
            types.append(.continuityCamera)
            types.append(.deskViewCamera)
            types.append(.external)
        }
        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: types,
            mediaType: .video,
            position: .unspecified
        )
        availableDevices = discovery.devices
        if selectedDevice == nil, let first = availableDevices.first {
            selectedDevice = first
        }
    }

    // MARK: - Session configuration

    private func configureSession() {
        guard let device = selectedDevice else { return }

        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()

            self.session.inputs.forEach { self.session.removeInput($0) }
            self.session.outputs.forEach { self.session.removeOutput($0) }

            do {
                let input = try AVCaptureDeviceInput(device: device)
                if self.session.canAddInput(input) {
                    self.session.addInput(input)
                    self.videoInput = input
                }
            } catch {
                let msg = error.localizedDescription
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to open device: \(msg)"
                }
                self.session.commitConfiguration()
                return
            }

            let videoOut = AVCaptureVideoDataOutput()
            videoOut.alwaysDiscardsLateVideoFrames = true
            videoOut.videoSettings = [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
            ]
            videoOut.setSampleBufferDelegate(self, queue: self.videoOutputQueue)
            if self.session.canAddOutput(videoOut) {
                self.session.addOutput(videoOut)
                self.videoDataOutput = videoOut
            }

            let movieOut = AVCaptureMovieFileOutput()
            if self.session.canAddOutput(movieOut) {
                self.session.addOutput(movieOut)
                self.movieOutput = movieOut
            }

            self.session.commitConfiguration()

            if !self.session.isRunning {
                self.session.startRunning()
            }

            let running = self.session.isRunning
            DispatchQueue.main.async {
                self.isRunning = running
                self.refreshCapabilities(for: device)
                self.applySettings()
            }
        }
    }

    private func refreshCapabilities(for device: AVCaptureDevice) {
        // AVCaptureDevice's ISO / exposure-duration / lens-position /
        // WB-gain APIs are iOS-only. On macOS we emulate manual control
        // via Core Image filters applied to the captured frames, so the
        // controls are always usable. Provide sensible slider ranges.
        _ = device
        minISO = 50
        maxISO = 6400
        minExposureDuration = 1.0 / 8000
        maxExposureDuration = 1.0

        supportsManualExposure = true
        supportsManualFocus = true
        supportsManualWhiteBalance = true
    }

    // MARK: - Apply settings to hardware

    private func applySettings() {
        guard let device = selectedDevice else { return }
        let snap = settings

        sessionQueue.async { [weak self] in
            guard let self else { return }
            do {
                try device.lockForConfiguration()
                defer { device.unlockForConfiguration() }

                // Manual exposure / focus / white balance are emulated via
                // Core Image filters on the captured frames. On the hardware
                // side we lock the corresponding mode (when supported) so the
                // camera does not auto-correct against our software adjustments.
                if snap.exposureMode == .manual && device.isExposureModeSupported(.locked) {
                    device.exposureMode = .locked
                } else if device.isExposureModeSupported(.continuousAutoExposure) {
                    device.exposureMode = .continuousAutoExposure
                }

                if snap.focusMode == .manual && device.isFocusModeSupported(.locked) {
                    device.focusMode = .locked
                } else if device.isFocusModeSupported(.continuousAutoFocus) {
                    device.focusMode = .continuousAutoFocus
                }

                if snap.whiteBalanceMode == .manual && device.isWhiteBalanceModeSupported(.locked) {
                    device.whiteBalanceMode = .locked
                } else if device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
                    device.whiteBalanceMode = .continuousAutoWhiteBalance
                }
            } catch {
                let msg = error.localizedDescription
                DispatchQueue.main.async {
                    self.errorMessage = "Could not apply settings: \(msg)"
                }
            }
        }
    }

    // MARK: - Preset application

    func apply(preset: CameraPreset) {
        settings = preset.settings
    }

    // MARK: - Recording

    func toggleRecording() {
        guard let movieOutput else { return }
        if movieOutput.isRecording {
            movieOutput.stopRecording()
        } else {
            let url = recordingURL()
            movieOutput.startRecording(to: url, recordingDelegate: self)
        }
    }

    private func recordingURL() -> URL {
        let docs = FileManager.default.urls(for: .moviesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folder = docs.appendingPathComponent("MacVis", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return folder.appendingPathComponent("MacVis_\(fmt.string(from: Date())).mov")
    }

    // MARK: - Snapshot

    func saveSnapshot() {
        guard let cg = currentFrame else { return }
        let nsImage = NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))

        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png, .jpeg]
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        panel.nameFieldStringValue = "MacVis_\(fmt.string(from: Date())).png"

        panel.begin { resp in
            guard resp == .OK, let url = panel.url else { return }
            guard let tiff = nsImage.tiffRepresentation,
                  let rep = NSBitmapImageRep(data: tiff) else { return }
            let ext = url.pathExtension.lowercased()
            let isJPEG = (ext == "jpg" || ext == "jpeg")
            let data = rep.representation(
                using: isJPEG ? .jpeg : .png,
                properties: isJPEG ? [.compressionFactor: 0.9] : [:]
            )
            try? data?.write(to: url)
        }
    }
}

// MARK: - Video sample buffer delegate

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        var ciImage = CIImage(cvPixelBuffer: pixelBuffer)

        settingsLock.lock()
        let snap = settingsMirror
        settingsLock.unlock()

        if snap.mirrored {
            ciImage = ciImage.transformed(by: CGAffineTransform(scaleX: -1, y: 1)
                .translatedBy(x: -ciImage.extent.width, y: 0))
        }

        // Manual exposure → EV shift derived from ISO and shutter, using
        // ISO 100 @ 1/60s as the 0 EV baseline.
        if snap.exposureMode == .manual, let f = CIFilter(name: "CIExposureAdjust") {
            let isoStops = log2(max(1, snap.iso) / 100.0)
            let durStops = log2(max(1e-6, Float(snap.exposureDurationSeconds) * 60.0))
            f.setValue(ciImage, forKey: kCIInputImageKey)
            f.setValue(isoStops + durStops, forKey: kCIInputEVKey)
            if let out = f.outputImage { ciImage = out }
        }

        // Manual white balance → temperature & tint correction.
        if snap.whiteBalanceMode == .manual, let f = CIFilter(name: "CITemperatureAndTint") {
            f.setValue(ciImage, forKey: kCIInputImageKey)
            f.setValue(CIVector(x: CGFloat(snap.temperature), y: CGFloat(snap.tint)),
                       forKey: "inputNeutral")
            f.setValue(CIVector(x: 6500, y: 0), forKey: "inputTargetNeutral")
            if let out = f.outputImage { ciImage = out }
        }

        // Manual focus → software defocus blur. Slider at 0.5 is sharp;
        // moving toward 0.0 (near) or 1.0 (far) adds Gaussian blur.
        if snap.focusMode == .manual {
            let amount = abs(snap.focusLensPosition - 0.5) * 2
            if amount > 0.01, let f = CIFilter(name: "CIGaussianBlur") {
                let originalExtent = ciImage.extent
                f.setValue(ciImage, forKey: kCIInputImageKey)
                f.setValue(CGFloat(amount) * 12.0, forKey: kCIInputRadiusKey)
                if let out = f.outputImage {
                    ciImage = out.cropped(to: originalExtent)
                }
            }
        }

        if let f = CIFilter(name: "CIColorControls") {
            f.setValue(ciImage, forKey: kCIInputImageKey)
            f.setValue(snap.brightness, forKey: kCIInputBrightnessKey)
            f.setValue(snap.contrast, forKey: kCIInputContrastKey)
            f.setValue(snap.saturation, forKey: kCIInputSaturationKey)
            if let out = f.outputImage { ciImage = out }
        }

        if snap.sharpness > 0, let f = CIFilter(name: "CISharpenLuminance") {
            f.setValue(ciImage, forKey: kCIInputImageKey)
            f.setValue(snap.sharpness * 2.0, forKey: kCIInputSharpnessKey)
            if let out = f.outputImage { ciImage = out }
        }

        if snap.zoom > 1.0 {
            let z = CGFloat(snap.zoom)
            let extent = ciImage.extent
            let w = extent.width / z
            let h = extent.height / z
            let x = extent.origin.x + (extent.width - w) / 2
            let y = extent.origin.y + (extent.height - h) / 2
            let cropped = ciImage.cropped(to: CGRect(x: x, y: y, width: w, height: h))
            ciImage = cropped
                .transformed(by: CGAffineTransform(translationX: -x, y: -y))
                .transformed(by: CGAffineTransform(scaleX: z, y: z))
        }

        guard let cg = ciContext.createCGImage(ciImage, from: ciImage.extent) else { return }
        DispatchQueue.main.async { [weak self] in
            self?.currentFrame = cg
        }
    }
}

// MARK: - Recording delegate

extension CameraManager: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput,
                    didStartRecordingTo fileURL: URL,
                    from connections: [AVCaptureConnection]) {
        DispatchQueue.main.async { self.isRecording = true }
    }

    func fileOutput(_ output: AVCaptureFileOutput,
                    didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection],
                    error: Error?) {
        DispatchQueue.main.async {
            self.isRecording = false
            if let error {
                self.errorMessage = "Recording error: \(error.localizedDescription)"
            } else {
                NSWorkspace.shared.activateFileViewerSelecting([outputFileURL])
            }
        }
    }
}
