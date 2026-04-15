# MickeyFinder (iOS)

SwiftUI app: live camera preview, Vision + Core ML inference, and overlays for detections. Camera permission uses `NSCameraUsageDescription` in [MickeyFinder/Info.plist](MickeyFinder/Info.plist) (merged with generated keys).

## Open in Xcode

1. On a Mac, open `MickeyFinder.xcodeproj`.
2. Select the **MickeyFinder** target → **Signing & Capabilities** → choose your **Team** (replace empty `DEVELOPMENT_TEAM` in the project if you edit the pbxproj directly).
3. Connect an iPhone and run (camera requires a real device).

## Add the Core ML model

The app loads **`HiddenMickey.mlpackage`** (or compiled `HiddenMickey.mlmodelc`) from the bundle. The resource name must match `ModelConfiguration.modelName` in [MickeyFinder/ObjectDetector.swift](MickeyFinder/ObjectDetector.swift).

### Export (Python)

From the repo `training/` folder after you have `best.pt`:

```bash
python export_coreml.py runs/detect/train/weights/best.pt --imgsz 640
```

Rename the exported package to **`HiddenMickey.mlpackage`** if Ultralytics used a different basename.

Export with **embedded NMS** (default in `export_coreml.py`) so Vision returns `VNRecognizedObjectObservation` results that the app already parses.

### Xcode steps

1. Drag **`HiddenMickey.mlpackage`** into the `MickeyFinder` group in the Project Navigator.
2. Enable **Copy items if needed** and **Add to targets: MickeyFinder**.
3. Build. Xcode compiles the package into `HiddenMickey.mlmodelc` inside the app; the runtime loader accepts either the `.mlpackage` or `.mlmodelc` URL from `Bundle.main`.

Until a model is embedded, the app runs and shows an inline message explaining the missing bundle.

## Repository layout

- `MickeyFinder.xcodeproj` — Xcode project
- `MickeyFinder/` — Swift sources, assets, Info.plist

See [../../training/README.md](../../training/README.md) for training and export commands.
