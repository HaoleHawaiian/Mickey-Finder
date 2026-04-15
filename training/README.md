# Training: Hidden Mickey YOLO

## Setup

```bash
cd training
python -m venv .venv
# Windows:
.venv\Scripts\activate
# macOS/Linux:
# source .venv/bin/activate

pip install -r requirements.txt
```

## Dataset

See [../datasets/README.md](../datasets/README.md) for folder layout and labeling.

Ensure `data.yaml` `path` points at your dataset root (default: `../datasets/hidden_mickey`).

## Train

From `training/`:

```bash
python train.py --model yolov8n.pt --epochs 100 --imgsz 640 --batch 16
```

Weights are written under `runs/detect/train*/weights/best.pt` (path shown at end of training).

## Export Core ML (for iOS)

After training, export `best.pt`:

```bash
python export_coreml.py runs/detect/train/weights/best.pt --imgsz 640
```

This produces `best.mlpackage` next to the checkpoint (Ultralytics default export location). For Vision-friendly bounding boxes on-device, keep **embedded NMS** enabled (default in `export_coreml.py`).

Rename the package to **`HiddenMickey.mlpackage`** and add it to the Xcode target: drag into the `MickeyFinder` group, check **Copy items if needed**, and ensure **Target Membership** includes `MickeyFinder`.

If export fails on your platform, try the same export on macOS or use ONNX as an intermediate per Ultralytics docs.

## iOS model bundle

The Swift app loads the compiled model named **`HiddenMickey`** from the app bundle. The filename (without extension) must match `ModelConfiguration.modelName` in `ObjectDetector.swift`.

Xcode embedding steps: [../ios/MickeyFinder/README.md](../ios/MickeyFinder/README.md).
