"""Export a trained YOLO checkpoint to Core ML for the iOS app."""

from __future__ import annotations

import argparse
from pathlib import Path

from ultralytics import YOLO


def main() -> None:
    parser = argparse.ArgumentParser(description="Export YOLO .pt to Core ML (.mlpackage).")
    parser.add_argument("weights", type=Path, help="Path to best.pt (or other .pt).")
    parser.add_argument(
        "--imgsz",
        type=int,
        default=640,
        help="Square input size; must match what the app expects.",
    )
    parser.add_argument(
        "--half",
        action="store_true",
        help="FP16 weights where supported (smaller package).",
    )
    parser.add_argument(
        "--nms",
        action="store_true",
        default=True,
        help="Embed NMS for Vision-friendly output (default: on).",
    )
    parser.add_argument(
        "--no-nms",
        dest="nms",
        action="store_false",
        help="Disable embedded NMS.",
    )
    args = parser.parse_args()

    model = YOLO(str(args.weights))
    model.export(
        format="coreml",
        imgsz=args.imgsz,
        half=args.half,
        nms=args.nms,
    )


if __name__ == "__main__":
    main()
