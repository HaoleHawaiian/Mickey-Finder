import Combine
import CoreML
import Vision

/// Bundle name for the Core ML package (without extension). Must match the added `HiddenMickey.mlpackage`.
enum ModelConfiguration {
    static let modelName = "HiddenMickey"
}

struct Detection: Identifiable, Equatable {
    let id = UUID()
    /// Normalized Vision coordinates (origin bottom-left), width/height 0...1.
    let boundingBox: CGRect
    let confidence: Float
    let label: String

    func rectInView(_ size: CGSize) -> CGRect {
        let x = boundingBox.minX * size.width
        let y = (1.0 - boundingBox.maxY) * size.height
        let w = boundingBox.width * size.width
        let h = boundingBox.height * size.height
        return CGRect(x: x, y: y, width: w, height: h)
    }
}

@MainActor
final class ObjectDetector: ObservableObject {
    @Published private(set) var detections: [Detection] = []
    @Published private(set) var modelLoadError: String?

    var confidenceThreshold: Float = 0.35

    private var visionRequest: VNCoreMLRequest?
    private let visionQueue = DispatchQueue(label: "com.mickeyfinder.vision", qos: .userInitiated)
    private var isProcessing = false

    init() {
        loadModel()
    }

    func loadModel() {
        modelLoadError = nil
        visionRequest = nil

        let name = ModelConfiguration.modelName
        let bundle = Bundle.main

        let modelURL: URL?
        if let url = bundle.url(forResource: name, withExtension: "mlpackage") {
            modelURL = url
        } else if let url = bundle.url(forResource: name, withExtension: "mlmodelc") {
            modelURL = url
        } else {
            modelURL = nil
        }

        guard let modelURL else {
            modelLoadError =
                "Missing \(name).mlpackage in the app target. Train, export Core ML, add the package to Xcode, and rebuild. See ios/MickeyFinder/README.md."
            return
        }

        do {
            let config = MLModelConfiguration()
            config.computeUnits = .all
            let mlModel = try MLModel(contentsOf: modelURL, configuration: config)
            let vnModel = try VNCoreMLModel(for: mlModel)
            let request = VNCoreMLRequest(model: vnModel) { [weak self] request, error in
                guard let self else { return }
                if let error {
                    Task { @MainActor in
                        self.modelLoadError = error.localizedDescription
                    }
                    return
                }
                Task { @MainActor in
                    let parsed = Self.parseResults(request.results, threshold: self.confidenceThreshold)
                    self.detections = parsed
                }
            }
            request.imageCropAndScaleOption = .scaleFill
            visionRequest = request
        } catch {
            modelLoadError = "Could not load Core ML model: \(error.localizedDescription)"
        }
    }

    func process(pixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation) {
        guard let request = visionRequest else { return }
        if isProcessing { return }
        isProcessing = true

        visionQueue.async { [weak self] in
            defer {
                Task { @MainActor in
                    self?.isProcessing = false
                }
            }
            let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: orientation, options: [:])
            do {
                try handler.perform([request])
            } catch {
                Task { @MainActor in
                    self?.modelLoadError = error.localizedDescription
                }
            }
        }
    }

    private static func parseResults(_ results: [Any]?, threshold: Float) -> [Detection] {
        guard let results else { return [] }
        var out: [Detection] = []
        for case let obs as VNRecognizedObjectObservation in results where obs.confidence >= threshold {
            let label = obs.labels.first?.identifier ?? "hidden_mickey"
            out.append(
                Detection(
                    boundingBox: obs.boundingBox,
                    confidence: obs.confidence,
                    label: label
                )
            )
        }
        return out
    }
}
