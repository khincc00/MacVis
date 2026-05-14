//
//  RecordingManager.swift
//  Saves captured video to ~/Movies/MacVis/
//

import Foundation
import AVFoundation
import AppKit

final class RecordingManager: NSObject, ObservableObject {
    @Published var isRecording: Bool = false
    @Published var lastRecordingURL: URL?
    @Published var errorMessage: String?
    @Published var elapsedSeconds: TimeInterval = 0

    private var timer: Timer?
    private var startedAt: Date?

    private let outputDir: URL = {
        let movies = FileManager.default.urls(for: .moviesDirectory,
                                              in: .userDomainMask).first!
        let dir = movies.appendingPathComponent("MacVis", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir,
                                                 withIntermediateDirectories: true)
        return dir
    }()

    func toggleRecording(using manager: CameraManager) {
        if isRecording {
            stop(using: manager)
        } else {
            start(using: manager)
        }
    }

    private func start(using manager: CameraManager) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let filename = "MacVis_\(formatter.string(from: Date())).mov"
        let url = outputDir.appendingPathComponent(filename)
        manager.movieOutput.startRecording(to: url, recordingDelegate: self)
        startedAt = Date()
        elapsedSeconds = 0
        isRecording = true
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            guard let self, let s = self.startedAt else { return }
            self.elapsedSeconds = Date().timeIntervalSince(s)
        }
    }

    private func stop(using manager: CameraManager) {
        manager.movieOutput.stopRecording()
    }

    func revealLastRecording() {
        guard let url = lastRecordingURL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func revealRecordingsFolder() {
        NSWorkspace.shared.open(outputDir)
    }
}

extension RecordingManager: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput,
                    didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection],
                    error: Error?) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.isRecording = false
            self.timer?.invalidate()
            self.timer = nil
            if let error {
                self.errorMessage = "Recording error: \(error.localizedDescription)"
            } else {
                self.lastRecordingURL = outputFileURL
            }
        }
    }
}
