# Dataset: Hidden Mickey (YOLO)

Use **your own** photos and labels. Standard YOLOv8 layout:

```text
hidden_mickey/
  images/
    train/     # .jpg / .png
    val/
  labels/
    train/     # one .txt per image, same basename
    val/
```

## Label format

Each `labels/<split>/<image>.txt` line:

```text
<class_id> <x_center> <y_center> <width> <height>
```

All values are **normalized** to `[0, 1]` relative to image width/height. For a single class, `class_id` is always `0`.

## Exporting from labeling tools

- **Roboflow:** Project → Export → YOLO v8 → download ZIP, merge `train`/`valid` into `images/train`, `images/val` and matching `labels/`.
- **CVAT:** Export as **YOLO 1.1**; rename folders to match the tree above.
- **Label Studio:** Use the YOLO export converter or export COCO and convert with a small script (not included here).

## Splits

Keep **validation** images disjoint from training. Include **hard negatives** (scenes with circles, ears, or similar shapes) with **empty** label files (no lines) so the model learns to suppress false positives.

## Git

Binary images and labels are ignored by the repo root `.gitignore` under `datasets/hidden_mickey/`. Keep a private copy or use Git LFS if you need versioned media.
