import AVFoundation
import Combine
import UIKit

final class CameraManager: NSObject, ObservableObject {
    let session = AVCaptureSession()
    let previewLayer = AVCaptureVideoPreviewLayer()

    @Published private(set) var authorizationStatus: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @Published private(set) var setupFailedMessage: String?

    /// Invoked on the video output queue for each captured frame.
    var onFrame: ((CVPixelBuffer, CGImagePropertyOrientation) -> Void)?

    private let sessionQueue = DispatchQueue(label: "com.mickeyfinder.session")
    private let videoDataQueue = DispatchQueue(label: "com.mickeyfinder.video", qos: .userInitiated)
    private var videoOutput: AVCaptureVideoDataOutput?

    override init() {
        super.init()
        previewLayer.session = session
        previewLayer.videoGravity = .resizeAspectFill
        UIDevice.current.beginGeneratingDeviceOrientationNotifications()
    }

    func requestAccessIfNeeded() {
        switch authorizationStatus {
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    self.authorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
                    if granted {
                        self.configureAndStart()
                    }
                }
            }
        case .authorized:
            configureAndStart()
        default:
            break
        }
    }

    func configureAndStart() {
        sessionQueue.async {
            let errorMessage = self.configureSession()
            DispatchQueue.main.async {
                self.setupFailedMessage = errorMessage
            }
            guard errorMessage == nil else { return }
            self.session.startRunning()
        }
    }

    func stopSession() {
        sessionQueue.async {
            if self.session.isRunning {
                self.session.stopRunning()
            }
        }
    }

    /// Returns an error message if configuration failed, otherwise `nil`.
    private func configureSession() -> String? {
        session.beginConfiguration()
        defer { session.commitConfiguration() }

        session.inputs.forEach { session.removeInput($0) }
        session.outputs.forEach { session.removeOutput($0) }

        session.sessionPreset = .hd1280x720

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            return "No back camera available."
        }

        do {
            let input = try AVCaptureDeviceInput(device: device)
            guard session.canAddInput(input) else {
                return "Cannot add camera input."
            }
            session.addInput(input)
        } catch {
            return error.localizedDescription
        }

        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.setSampleBufferDelegate(self, queue: videoDataQueue)

        guard session.canAddOutput(output) else {
            return "Cannot add video output."
        }
        session.addOutput(output)
        videoOutput = output

        if let connection = output.connection(with: .video) {
            if connection.isVideoOrientationSupported {
                connection.videoOrientation = .portrait
            }
        }

        return nil
    }

    func videoOrientationForVision() -> CGImagePropertyOrientation {
        switch UIDevice.current.orientation {
        case .portrait: return .right
        case .portraitUpsideDown: return .left
        case .landscapeLeft: return .up
        case .landscapeRight: return .down
        default: return .right
        }
    }
}

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let orientation = videoOrientationForVision()
        onFrame?(buffer, orientation)
    }
}
