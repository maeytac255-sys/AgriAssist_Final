# AgriAssist Training Preparation Recommendations

**Audit type:** READ-ONLY inspection and reporting. No cleanup, conversion, merging, remapping, or training was performed. These are recommendations only.

**Audit date and time:** 2026-11-07 (system date 11/7/2026)

**Verified project root:** `C:\xampp_new\htdocs\AgriAssist_Final`

**Related reports (in same directory):**
- `TRAINING_READINESS_REPORT.md`
- `CLASS_MAPPING_AND_DATASET_STATISTICS.md`

No existing project file or dataset was modified to produce this report.

---

## 1. PRIORITY BLOCKERS (must be resolved before combined 15-class training)

| # | Blocker | Severity | Why it blocks combined training |
|---|---|---|---|
| 1 | Class-ID collision (both datasets 0-based: original 0–5, IP102 0–8) | Critical | Direct concatenation collides on IDs 0–5; final 15-class ID scheme must be decided and a new `data.yaml` created (existing YAMLs must NOT be modified). |
| 2 | Unresolved taxonomy (4 classes `PENDING EXPERT VALIDATION`; 5 PARTIALLY VERIFIED) | Critical | Rice Leaf Caterpillar, Paddy Stem Maggot, Rice Stemfly, Grain Spreader Thrips lack verified scientific identity; merging/mapping is premature. |
| 3 | Stem Borer vs Yellow Rice Borer possible overlap | High | Expert approval required before deciding keep-separate vs merge; changes class granularity. |
| 4 | Cross-dataset near-duplicates NOT VERIFIED (~153–154 candidates, no pair file, manual review incomplete) | High | Could cause train/validation/test leakage if combined without review. |
| 5 | IP102 severe class imbalance (3 classes ≤24 images, ≤6 test images) | High | Per-class metrics will have high variance; more data needed before reliable 15-class training. |
| 6 | Predictor hardcodes exactly 6 classes (`CLASS_INFO`) | High | A 15-class model's extra IDs would have no display label unless predictor is extended. |
| 7 | `train.py` default overwrites `backend/ml/weights/best.pt` | High | Default training run would overwrite the active six-class model; must use independent output dir. |
| 8 | CPU-only environment, 8 GB RAM | Medium | 15-class training on ~6,634 images will be slow; no GPU acceleration available. |

---

## 2. RECOMMENDED SEQUENCE (read-only planning; execute only after approval)

**Phase 1 — Taxonomy and duplication (no dataset changes):**
1. Obtain the official IP102 class glossary / original source documentation linking each IP102 class label to a scientific name.
2. Have an entomologist / rice-pest taxonomist resolve the 4 unresolved classes and the 5 partially verified classes. Use `PENDING EXPERT VALIDATION` until resolved.
3. Resolve the Stem Borer vs Yellow Rice Borer question (keep separate vs merge) with expert approval.
4. Complete the cross-dataset near-duplicate candidate-pair review (~153–154 pairs). Produce a report-only candidate manifest inside `reports/training_readiness_audit/` if a new manifest file is permitted; otherwise record findings in this report only. Do NOT delete, move, or quarantine files.
5. Confirm Group 19 quarantine status remains intact; do not reintroduce its 3 images until label conflict resolved.

**Phase 2 — Dataset preparation (new files only, existing files untouched):**
6. Decide a 15-class ID scheme that resolves the 0–5 vs 0–8 collision. Document it but do NOT remap existing annotations.
7. Create a NEW combined `data.yaml` (do not modify `dataset/rice-pests/data.yaml` or `dataset_expansion/cleaned/ip102_9class_yolo/data.yaml`).
8. Address IP102 imbalance: collect more images for Grain Spreader Thrips, Rice Stemfly, Paddy Stem Maggot (target: at least ~50–100 training images each, with proportional validation/test).
9. Generate a report-only duplicate manifest listing exact duplicates and near-duplicate candidates; do not alter files.

**Phase 3 — Training script and app readiness (future code updates, not done now):**
10. Extend `backend/ml/predictor.py` `CLASS_INFO` (and any slug/label mapping) to support 15 classes; keep six-class behavior available via versioned model paths.
11. Configure `backend/ml/train.py` runs to use independent `--project`/`--name` output directories so the active `best.pt` is not overwritten.
12. Update Flutter `frontend/lib/data/pest_catalog.dart` and `backend/database.sql` for 15 classes only after expert approval; keep active six-class workflow intact until then.
13. Verify available disk space before any training (was NOT VERIFIED in this audit).

**Phase 4 — Validation dry-run (no training):**
14. Run Ultralytics `check_det_dataset()` on the proposed combined 15-class YAML to confirm loader compatibility (no model initialization/training).
15. Re-run this readiness audit after any approved dataset or configuration change.


---

## 3. DATA COLLECTION TARGETS (IP102 underrepresented classes)

| Class | Current total images | Current test images | Suggested minimum for reliable evaluation |
|---|---:|---:|---|
| Grain Spreader Thrips | 20 | 4 | ~50–100 total; ≥15 test |
| Rice Stemfly | 23 | 4 | ~50–100 total; ≥15 test |
| Paddy Stem Maggot | 24 | 6 | ~50–100 total; ≥15 test |

These targets are heuristic recommendations, not verified requirements. Additional collection should be guided by expert input and the final 15-class design.

---

## 4. REPORT-ONLY CANDIDATE MANIFEST (no file changes)

The following are candidates to document, NOT to act on:

- **Exact duplicates:** none detected between datasets (per prior audit). Within-dataset exact duplicates: none found in cleaned IP102.
- **Near-duplicate candidates (within IP102, historical):** 34 cross-split groups identified in the converted staging dataset (644 images); cleaned dataset (594 images) reports 0 remaining within-IP102 candidate groups per the cleanup report. Group 19 (3 images: `IP008000626`, `IP009000032`, `IP009000449`) remains quarantined.
- **Cross-dataset near-duplicate candidates:** ~153–154 reported in earlier screening; candidate-pair file NOT found in repository; manual review NOT COMPLETED. Status: `NOT VERIFIED`.

A formal manifest file may be created inside `reports/training_readiness_audit/` if additional report files are permitted; otherwise these findings are recorded here only. No suspected duplicate was deleted, moved, or quarantined.

---

## 5. FILES THAT WOULD REQUIRE FUTURE UPDATES (do not modify now)

- `backend/ml/predictor.py` — `CLASS_INFO` (6-class hardcode), slug/label mapping.
- `backend/ml/train.py` — weights-copy step (safeguard against overwriting `best.pt`), output-directory defaults.
- `backend/ml/weights/best.pt` — active six-class model; must be preserved until a 15-class replacement is approved.
- `frontend/lib/data/pest_catalog.dart` — catalog entries and `activeModelSupported` flags.
- `backend/database.sql` — pest records (currently 6 rows).
- `dataset/rice-pests/data.yaml` — must NOT be modified; a new combined YAML is a separate future artifact.
- `dataset_expansion/cleaned/ip102_9class_yolo/data.yaml` — must NOT be modified.

---

## 6. READINESS SUMMARY (from the audit)

| Decision | Status |
|---|---|
| A. Original six-class dataset | READY |
| B. Additional nine-class IP102 dataset | CONDITIONALLY READY |
| C. Combined 15-class dataset | NOT READY |
| D. YOLOv8 training preparation | CONDITIONALLY READY |
| E. Active AgriAssist application integration | NOT READY |

**Combined 15-class training should not proceed** until blockers 1–5 above are resolved. The original six-class pipeline remains safe and unchanged.

**Were any existing project files or datasets modified? NO.** This report and its companion reports were created new inside `reports/training_readiness_audit/`; nothing else was changed.

