//
//  PreviewPane.swift
//  MacVis
//

import SwiftUI

struct PreviewPane: View {
    @EnvironmentObject var cameraManager: CameraManager

    var body: some View {
        ZStack {
            Color.black

            if let frame = cameraManager.currentFrame {
                Image(decorative: frame, scale: 1.0, orientation: .up)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .padding(8)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "video.slash")
                        .font(.system(size: 48))
                        .foregroundStyle(.secondary)
                    Text(cameraManager.selectedDevice == nil ? "No camera selected" : "Starting camera…")
                        .foregroundStyle(.secondary)
                }
            }

            VStack {
                HStack {
                    if cameraManager.isRecording {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color.red)
                                .frame(width: 10, height: 10)
                            Text("REC")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(.black.opacity(0.6), in: Capsule())
                        .padding(12)
                    }
                    Spacer()
                }
                Spacer()
                if let device = cameraManager.selectedDevice {
                    HStack {
                        Spacer()
                        Text(device.localizedName)
                            .font(.caption)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(.black.opacity(0.5), in: Capsule())
                            .padding(12)
                    }
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(12)
    }
}
