import SwiftUI

struct ContentView: View {
    @StateObject private var camera = CameraManager()
    @StateObject private var detector = ObjectDetector()

    var body: some View {
        ZStack {
            CameraPreview(camera: camera)
                .ignoresSafeArea()

            GeometryReader { geo in
                ForEach(detector.detections) { det in
                    let r = det.rectInView(geo.size)
                    ZStack(alignment: .topLeading) {
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(.green.opacity(0.9), lineWidth: 2)
                            .background(RoundedRectangle(cornerRadius: 6).fill(.green.opacity(0.08)))
                            .frame(width: r.width, height: r.height)
                            .position(x: r.midX, y: r.midY)

                        Text("\(det.label) \(Int(det.confidence * 100))%")
                            .font(.caption.weight(.semibold))
                            .padding(4)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 4))
                            .position(x: r.midX, y: max(r.minY - 14, 8))
                    }
                    .allowsHitTesting(false)
                }
            }
            .ignoresSafeArea()

            VStack {
                if let err = detector.modelLoadError {
                    Text(err)
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .padding()
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .padding()
                } else if let setup = camera.setupFailedMessage {
                    Text(setup)
                        .font(.footnote)
                        .padding()
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .padding()
                }

                Spacer()

                if camera.authorizationStatus == .denied || camera.authorizationStatus == .restricted {
                    Text("Camera access is off. Enable it in Settings → Privacy → Camera.")
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .padding()
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .padding(.bottom, 24)
                }
            }
        }
        .onAppear {
            camera.onFrame = { buffer, orientation in
                detector.process(pixelBuffer: buffer, orientation: orientation)
            }
            camera.requestAccessIfNeeded()
        }
        .onDisappear {
            camera.stopSession()
        }
    }
}

#Preview {
    ContentView()
}
