# Six-Class YOLOv8 Training History Investigation

**Investigation date:** 2026-11-19  
**Active checkpoint:** `backend/ml/weights/best.pt`  
**Conclusion: PARTIALLY VERIFIED**

## Findings

No standalone YOLO training run directory or conventional run artifacts were
found in the project. In particular, there is no project `runs/detect/` or
`runs/train/` history, `results.csv`, `args.yaml`, `results.png`,
`confusion_matrix.png`, `PR_curve.png`, `F1_curve.png`, or `last.pt`.
The only project checkpoint named `best.pt` is the active file at
`backend/ml/weights/best.pt`.

The active checkpoint itself contains embedded Ultralytics `train_args`,
`train_results`, and `train_metrics`. Therefore, the history and metrics below
are linked to this checkpoint file, rather than inferred from a similarly
named run elsewhere.

## Checkpoint Metadata

Inspection used the project's `backend/.venv`:

- Installed Ultralytics: `8.4.190`
- Installed PyTorch: `2.14.1+cpu`
- Ultralytics version recorded inside the checkpoint: `8.3.199`
- Task/model: object detection, `yolov8n.pt` initialization, pretrained
- Input size: 640
- Batch size: 2
- Device: CPU
- Checkpoint-recorded date: `2026-10-22T04:47:52.474371`
- File modification time: `2026-10-27 13:39:03`
- File size: 6,246,378 bytes
- SHA-256:
  `1887D9F5D87A4C04AC4C20241AD08D83374F92AC12A084FB18FFBC876201EE2A`

While loading the checkpoint, Ultralytics emitted a notice that it updated its
user-level settings schema and preserved existing values. This was outside
the project directory; no project configuration or model file was changed.

The checkpoint's `epoch` field is `-1`, so that field alone does not establish
the final epoch. Its embedded `train_results` contains rows for epochs 1
through 5, and its embedded arguments specify `epochs: 5`.

## Training Run and Epochs

- **Run location in arguments:** `runs/agriassist/rice_pest_detection_test`
- **Run directory present in the project:** no
- **Configured epochs:** 5, recorded in the checkpoint
- **Completed epochs represented in checkpoint history:** 5 (epochs 1–5)
- **Checkpoint time history at epoch 5:** 11,263.2 seconds (approximately
  3 hours, 7 minutes, 43 seconds). This is the cumulative `time` value stored
  in the checkpoint, not an independently retained wall-clock log.
- **Training date:** checkpoint metadata records `2026-10-22T04:47:52.474371`.
  No separate run-start/end timestamps were found.

## Recorded Metrics

Values below are the final (epoch 5) entries stored in the checkpoint.
Precision, recall, and mAP are detection validation metrics; losses are the
checkpoint's recorded train/validation losses.

| Metric | Epoch 5 value |
|---|---:|
| Train box loss | 1.35667 |
| Train classification loss | 1.76385 |
| Train DFL loss | 1.50590 |
| Validation box loss | 1.31347 |
| Validation classification loss | 1.33701 |
| Validation DFL loss | 1.52699 |
| Precision (B) | 0.77468 |
| Recall (B) | 0.73281 |
| mAP50 (B) | 0.80232 |
| mAP50-95 (B) | 0.47292 |

These are checkpoint-embedded values. No standalone CSV, plots, per-class
metrics, test-split metrics, or independent evaluation report was found.

## Dataset Provenance and Class Verification

The checkpoint records the training data argument as `data_detection.yaml`.
That file is not present at the project root, under `backend/`, or under
`dataset/`; no copy of it or run configuration was found. Consequently, the
dataset used for this run cannot be verified from the available evidence.

The checkpoint's model names are exactly:

0. `brown-planthopper`
1. `green-leafhopper`
2. `leaf-folder`
3. `rice-bug`
4. `stem-borer`
5. `whorl-maggot`

These match the original six-class dataset configurations, but matching class
names alone do not prove that the run used those dataset images or splits.
The training script's documented default example points to
`dataset/rice-pests/data.yaml`, but the embedded checkpoint argument is
`data_detection.yaml`; the script example is not evidence that this
checkpoint used that dataset.

## Missing Evidence and Conclusion

The embedded checkpoint establishes a five-epoch training history and records
the metrics above for the active model. The intended run folder, standalone
logs/plots, and dataset YAML named in the checkpoint are missing. Dataset
identity and split provenance therefore remain unverified, and there is no
independent test-set performance evidence.

**Final conclusion: PARTIALLY VERIFIED.** Training history and performance
metrics are embedded in and reliably linked to the active checkpoint, but the
dataset used and independent evaluation cannot be verified.
