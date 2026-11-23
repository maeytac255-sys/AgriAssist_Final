# Six-Class YOLOv8 Training Configuration Reconstruction Report

**Investigation date:** 2026-11-19  
**Active checkpoint:** `backend/ml/weights/best.pt`  
**Conclusion: PARTIALLY RECONSTRUCTED**

## Files and References Discovered

- No `data_detection.yaml` or `data_detection.yml` exists in the project,
  including searched hidden/backup locations.
- No YOLO training run folder or standalone `results.csv`, `args.yaml`,
  results/metric plots, or `last.pt` was found.
- `backend/ml/weights/best.pt` embeds training arguments and epoch results.
  Its recorded `data` argument is `data_detection.yaml`; its recorded run
  location is `runs/agriassist/rice_pest_detection_test`.
- The checkpoint also records `epochs: 5`, `imgsz: 640`, `batch: 2`,
  `device: cpu`, `model: yolov8n.pt`, and `pretrained: true`. These are
  checkpoint metadata, not a recovered command line or dataset config.
- `backend/ml/train.py` accepts a caller-supplied `--data`. Its example uses
  `dataset/rice-pests/data.yaml --epochs 50`; its defaults include 50 epochs,
  640 image size, batch 16, device `0`, project `runs/agriassist`, and name
  `rice_pest_cnn`. These defaults differ from the checkpoint's recorded
  five epochs, batch 2, CPU, and run name, and do not establish which command
  created the checkpoint.
- `dataset/rice-pests/data.yaml` (409 bytes) and
  `dataset/rice-pests/data_backup.yaml` (395 bytes) are present. The backup's
  recorded modification time is 2026-09-25; the current YAML's is
  2026-10-28.
- `dataset/rice-pests-detection-repaired/data.yaml` is also present.
- `dataset/README.txt` documents a 6,040-image dataset under
  `dataset/train`, `dataset/valid`, and `dataset/test`.
- `backend/ml/weights/README.txt` documents the example training command. The
  prior investigation report documents the checkpoint metadata. No other
  matching command/history references were found in project source, scripts,
  Markdown, or logs.

## Original YAML Recovery

The original `data_detection.yaml` was not found. The checkpoint stores only
the filename, not the file contents or a checksum. The available configs are
not identical:

- The current `dataset/rice-pests/data.yaml` specifies `path: ../` with
  `train: train/images`, `val: valid/images`, and `test: test/images`.
  Ultralytics 8.4.190 rejects it in this workspace because the resolved
  validation image path is missing at `C:\xampp_new\htdocs\valid\images`.
- `dataset/rice-pests/data_backup.yaml` specifies `../train/images`,
  `../valid/images`, and `../test/images` without a `path` override.
  Ultralytics resolves these paths to the project `dataset/train`,
  `dataset/valid`, and `dataset/test` directories and accepts the config.
- `dataset/rice-pests-detection-repaired/data.yaml` uses split paths relative
  to its own root and is also accepted by Ultralytics.

The backup YAML is evidence for a viable six-class configuration, but there
is no evidence tying its exact contents to the checkpoint's missing
`data_detection.yaml`. Exact historical reconstruction is therefore
impossible from the available project files.

## Dataset Paths and Split Verification

The project dataset README describes the dataset rooted at `dataset/`, with
the backup YAML resolving to:

| Split | Image path | Images | Labels | Unpaired image/label basenames |
|---|---|---:|---:|---:|
| Train | `dataset/train/images` and `dataset/train/labels` | 4,830 | 4,830 | 0 |
| Validation | `dataset/valid/images` and `dataset/valid/labels` | 602 | 602 | 0 |
| Test | `dataset/test/images` and `dataset/test/labels` | 608 | 608 | 0 |

The repaired dataset has the corresponding paths under
`dataset/rice-pests-detection-repaired/` and the same split counts and
image/label basename pairing. Both available dataset roots therefore fit the
checkpoint's six class names and have matching split statistics. This does
not prove which images, labels, root, or split configuration were used in
training.

## Six-Class Mapping

The active checkpoint's class-name mapping matches the original six-class
configuration order:

| ID | Class |
|---:|---|
| 0 | `brown-planthopper` |
| 1 | `green-leafhopper` |
| 2 | `leaf-folder` |
| 3 | `rice-bug` |
| 4 | `stem-borer` |
| 5 | `whorl-maggot` |

Both YAMLs for the project six-class datasets declare `nc: 6` with these
names/order. Annotation labels in each of the train, validation, and test
splits use IDs 0–5, and image/label basenames pair one-to-one. The mapping is
verified; dataset identity is not.

## Proposed Configuration (Not Historical)

The following is a **proposed** six-class configuration based on the
currently present and Ultralytics-validated `dataset/rice-pests/data_backup.yaml`.
It is not represented as the missing original file and was not written to a
new YAML file:

```yaml
train: ../train/images
val: ../valid/images
test: ../test/images

nc: 6
names: ['brown-planthopper', 'green-leafhopper', 'leaf-folder', 'rice-bug', 'stem-borer', 'whorl-maggot']
```

Validation used the project's `backend/.venv` and Ultralytics 8.4.190.
`check_det_dataset` accepted `dataset/rice-pests/data_backup.yaml` and
`dataset/rice-pests-detection-repaired/data.yaml`, resolving the paths shown
above. It rejected the current `dataset/rice-pests/data.yaml` as described.
No training or model modification was performed.

## Evidence Gaps and Limitations

- No original `data_detection.yaml`, file hash, or archived copy was found.
- The recorded dataset argument is a relative filename with no recoverable
  historical working directory; its original file location is unknown.
- No standalone run arguments, command log, run folder, or `last.pt` is
  available.
- The checkpoint run arguments differ from the current `train.py` defaults.
- Matching class names, split counts, and label IDs do not prove which of the
  two available dataset roots was used.
- No independent test metrics or per-class training evaluation evidence was
  produced by this investigation.

## Final Conclusion

**PARTIALLY RECONSTRUCTED.** A proposed six-class YAML based on the validated
backup configuration is available above. The original historical
`data_detection.yaml` contents and the precise dataset root used by the
checkpoint cannot be recovered or reliably inferred from the existing
evidence.
