# AgriAssist 15-Class YOLOv8 Training Readiness Audit

**Audit type:** READ-ONLY inspection and reporting. No training, merging, remapping, conversion, cleanup, or file modification was performed.

**Audit date and time:** 2026-11-07 (session run; system date 11/7/2026)

**Verified project root:** `C:\xampp_new\htdocs\AgriAssist_Final`

**Verified dataset paths:**
- Original AgriAssist dataset: `C:\xampp_new\htdocs\AgriAssist_Final\dataset\` (YOLO root `dataset/`, YAML `dataset/rice-pests/data.yaml`)
- Additional IP102 cleaned dataset: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\` (YAML `data.yaml`)
- IP102 converted staging: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\converted\ip102_9class_yolo\`
- IP102 quarantine: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\quarantine\ip102_9class_group19\`
- IP102 raw sources: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\raw\`
- Active model weights: `C:\xampp_new\htdocs\AgriAssist_Final\backend\ml\weights\best.pt`
- Training script: `C:\xampp_new\htdocs\AgriAssist_Final\backend\ml\train.py`
- Predictor script: `C:\xampp_new\htdocs\AgriAssist_Final\backend\ml\predictor.py`

**Report files produced (exactly three, all new, inside `reports/training_readiness_audit/`):**
1. `TRAINING_READINESS_REPORT.md` (this file)
2. `CLASS_MAPPING_AND_DATASET_STATISTICS.md`
3. `TRAINING_PREPARATION_RECOMMENDATIONS.md`

No existing project file, dataset image, annotation, YAML, model weight, script, frontend, backend, database, or application configuration was modified during this audit.

---

## 1. READ-ONLY CONSTRAINTS OBSERVED

This audit is strictly inspection and reporting. The following were NOT performed:

- No modification, rename, move, delete, overwrite, or reorganization of existing project files.
- No modification of dataset images or annotations.
- No modification of any `data.yaml` file.
- No modification of Python training or prediction scripts.
- No modification of model weights (`best.pt`, `last.pt`).
- No modification of backend, frontend, database, API, or application configuration.
- No package installation or uninstallation.
- No training, fine-tuning, or model evaluation that changes files.
- No generation of new dataset splits.
- No merging of datasets.
- No remapping of class IDs.
- No changing of existing application behavior.
- No automatic fixing or cleaning of dataset problems.

Where a check would have required modifying, extracting, converting, or generating files, it was skipped and the limitation is noted.


---

## 2. DATASET DISCOVERY AND VERIFIED COUNTS

### 2.1 Original AgriAssist six-class dataset (`dataset/`)

YAML: `dataset/rice-pests/data.yaml`
- `path: ../` (resolves to `dataset/` root)
- `train: train/images`, `val: valid/images`, `test: test/images`
- `nc: 6`
- `names: ['brown-planthopper', 'green-leafhopper', 'leaf-folder', 'rice-bug', 'stem-borer', 'whorl-maggot']`
- License: CC BY 4.0 (Roboflow: data-science-project / common-rice-pests-philippines / version 1)

**Verified image/label counts (recalculated from actual files):**

| Split | Images | Labels | Paired? | Missing labels | Unmatched labels |
|---|---:|---:|---|---:|---:|
| Train | 4,830 | 4,830 | PASS | 0 | 0 |
| Validation | 602 | 602 | PASS | 0 | 0 |
| Test | 608 | 608 | PASS | 0 | 0 |
| **Total** | **6,040** | **6,040** | **PASS** | **0** | **0** |

These match the previously reported 4,830 / 602 / 608 / 6,040 exactly.

**Verified annotation counts (recalculated by parsing every `.txt` label file):**

| Split | Annotation rows | Valid bounding boxes | Zero-dimension boxes |
|---|---:|---:|---:|
| Train | 8,183 | 8,180 | 3 |
| Validation | 1,091 | 1,090 | 1 |
| Test | 1,028 | 1,028 | 0 |
| **Total** | **10,302** | **10,298** | **4** |

The 4 zero-dimension boxes (width <= 0 or height <= 0) are excluded from valid bounding boxes: Train = 3 (2 Brown Planthopper, 1 Stem Borer), Validation = 1 (Stem Borer), Test = 0. Therefore annotation rows (10,302) exceed valid boxes (10,298) by exactly 4. There were 17 empty label files (no annotation rows); 0 malformed rows, 0 invalid class IDs, and 0 out-of-range coordinates.

Per-class valid-box totals below sum to 10,298, and percentages use 10,298 as the denominator.

**Class distribution (valid boxes / % of total):**

| ID | Class | Train | Valid | Test | Total | % |
|---|---|---:|---:|---:|---:|---:|
| 0 | Brown Planthopper | 2,274 | 388 | 256 | 2,918 | 28.3% |
| 1 | Green Leafhopper | 827 | 103 | 104 | 1,034 | 10.0% |
| 2 | Leaf Folder | 1,169 | 138 | 152 | 1,459 | 14.2% |
| 3 | Rice Bug | 1,026 | 131 | 137 | 1,294 | 12.6% |
| 4 | Stem Borer | 859 | 109 | 110 | 1,078 | 10.5% |
| 5 | Whorl Maggot | 2,025 | 221 | 269 | 2,515 | 24.4% |

**Image integrity:** All 6,040 images are `.jpg`; zero-byte files = 0; a 60-image sampled PIL decode found 0 corrupt images. Full decode was not completed due to runtime constraints, so full-image corruption status is `NOT VERIFIED` beyond the sample.

**Multi-object / multi-class:** 1,373 images contain multiple objects; 0 images contain multiple distinct classes (each image is single-class). Segmentation/polygon annotations: none found (YOLO bounding-box format only).
### 2.2 Additional IP102 nine-class cleaned dataset (`dataset_expansion/cleaned/ip102_9class_yolo/`)

YAML: `data.yaml`
- `path: 'C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo'` (absolute)
- `train: images/train`, `val: images/valid`, `test: images/test`
- `nc: 9`
- `names: 0 Rice Leaf Caterpillar, 1 Paddy Stem Maggot, 2 Yellow Rice Borer, 3 Rice Gall Midge, 4 Rice Stemfly, 5 White-backed Planthopper, 6 Small Brown Planthopper, 7 Rice Water Weevil, 8 Grain Spreader Thrips`

**Verified image/label counts (recalculated from actual files):**

| Split | Images | Labels | Paired? | Missing labels | Unmatched labels |
|---|---:|---:|---|---:|---:|
| Train | 377 | 377 | PASS | 0 | 0 |
| Validation | 97 | 97 | PASS | 0 | 0 |
| Test | 120 | 120 | PASS | 0 | 0 |
| **Total** | **594** | **594** | **PASS** | **0** | **0** |

These match the previously reported 377 / 97 / 120 / 594 exactly.

**Verified annotation counts (recalculated by parsing every `.txt` label file):**

| Split | Valid bounding boxes |
|---|---:|
| Train | 388 |
| Validation | 102 |
| Test | 124 |
| **Total** | **614** |

This matches the previously reported 614 exactly. 0 empty labels, 0 malformed, 0 invalid class IDs, 0 bad coordinates, 0 zero-dimension boxes.

**Class distribution (valid boxes / % of total):**

| ID | Class | Train | Valid | Test | Total | % |
|---|---|---:|---:|---:|---:|---:|
| 0 | Rice Leaf Caterpillar | 79 | 23 | 26 | 128 | 20.8% |
| 1 | Paddy Stem Maggot | 14 | 4 | 6 | 24 | 3.9% |
| 2 | Yellow Rice Borer | 56 | 7 | 16 | 79 | 12.9% |
| 3 | Rice Gall Midge | 52 | 12 | 13 | 77 | 12.5% |
| 4 | Rice Stemfly | 14 | 5 | 4 | 23 | 3.7% |
| 5 | White-backed Planthopper | 45 | 13 | 15 | 73 | 11.9% |
| 6 | Small Brown Planthopper | 31 | 6 | 11 | 48 | 7.8% |
| 7 | Rice Water Weevil | 87 | 26 | 29 | 142 | 23.1% |
| 8 | Grain Spreader Thrips | 10 | 6 | 4 | 20 | 3.3% |

**Image integrity:** All 594 images are `.jpg`; zero-byte files = 0; a 60-image sampled PIL decode found 0 corrupt images. Full decode `NOT VERIFIED` beyond the sample.

**Multi-object / multi-class:** 19 images contain multiple objects; 0 images contain multiple distinct classes. Segmentation/polygon annotations: none found (YOLO bounding-box format only).

### 2.3 IP102 source and related locations (located, not modified)

- Raw IP102 Detection source: `dataset_expansion/raw/Detection-20261105T141418Z-1-001/` (+ `.zip`, ~793 MB)
- Raw Paddy Rice Insects: `dataset_expansion/raw/Paddy Rice Insects.v1i.yolov8/` (+ `.zip`, ~22 MB)
- Raw Pest_V2: `dataset_expansion/raw/Pest_V2/` (+ `.zip`, ~11 MB)
- Raw Classification: `dataset_expansion/raw/Classification/`
- Converted staging (644 images, pre-cleanup): `dataset_expansion/converted/ip102_9class_yolo/`
- Quarantine Group 19 (3 images): `dataset_expansion/quarantine/ip102_9class_group19/`
- Existing prior reports: `dataset_expansion/reports/` (cleanup execution, duplicate plan, final review, YAML path fix, class stats CSV)

Class glossary / taxonomic references: located under `academic_deliverables/` (scientific_verification, dataset_review, expert_review_package). Live GBIF/CABI/IRRI lookups were unavailable (DNS/timeout); scientific names are recorded as conventional interpretations, not live-verified.


---

## 3. ANNOTATION FORMAT AND QUALITY AUDIT

**Format:** Both datasets use YOLOv8 bounding-box format (`class_id x_center y_center width height`, normalized to [0,1]). No segmentation or polygon annotations were found in either dataset. The current training pipeline (`ultralytics` YOLOv8 via `train.py`) supports bounding-box detection annotations; no polygon/segmentation support is needed because none exist.

**Pairing:** Every image has a corresponding label file in both datasets (100% pairing, 0 missing, 0 unmatched).

**Quality results (original dataset):** empty labels 17; malformed rows 0; invalid class IDs 0; coordinates outside [0,1] 0; zero/negative box width/height 4 (excluded from valid count); corrupt/unreadable images 0 in 60-image sample (full decode NOT VERIFIED).

**Quality results (IP102 cleaned dataset):** empty labels 0; malformed 0; invalid class IDs 0; bad coordinates 0; zero-dimension boxes 0; corrupt images 0 in 60-image sample (full decode NOT VERIFIED).

**Multi-object images:** original 1,373; IP102 19. **Multi-class images:** 0 in both.

No annotation files were converted, cleaned, or modified. Problems (17 empty labels, 4 zero-boxes) are reported only, not fixed.


---

## 4. DATASET BALANCE AUDIT

**Original dataset:** Moderate imbalance. Dominant classes: Brown Planthopper (28.3%) and Whorl Maggot (24.4%). Smaller classes: Green Leafhopper (10.0%) and Stem Borer (10.5%). All classes have hundreds of training examples (827–2,274), so no class is critically underrepresented, but Green Leafhopper and Stem Borer are ~2–3x underrepresented relative to the dominant classes.

**IP102 cleaned dataset:** Severe imbalance. Dominant classes: Rice Water Weevil (23.1%) and Rice Leaf Caterpillar (20.8%). Severely underrepresented: Grain Spreader Thrips (3.3%, 20 total images, 4 test), Rice Stemfly (3.7%, 23 total, 4 test), Paddy Stem Maggot (3.9%, 24 total, 6 test). These three classes have very few training examples (10–14) and very few test examples (4–6), so per-class metrics will have high variance. Image counts alone would suggest balance is "acceptable"; annotation counts reveal the severe imbalance.

**Combined (if merged):** Would inherit both imbalances; the nine IP102 classes would be tiny minorities relative to the 6,040-image original dataset, risking the IP102 classes being drowned out during training unless reweighted/resampled.

No class is removed or merged based on imbalance. Recommendations for additional data collection are in `TRAINING_PREPARATION_RECOMMENDATIONS.md`.

---

## 5. DUPLICATE AND DATA LEAKAGE AUDIT

**Exact duplicates (SHA-256):** No exact SHA-256 overlap was detected between the original six-class dataset and the cleaned IP102 dataset in the preceding audit (per `AGRIASSIST_TAXONOMIC_REVIEW.md`). No exact duplicates within either dataset's splits were found in the cleaned IP102 audit.

**Cross-dataset exact duplicates:** None detected (per prior audit). Cross-dataset near-duplicate review is INCOMPLETE: approximately 153–154 cross-dataset perceptual candidates were reported in earlier screening, but no candidate-pair file containing all pairs was found in the repository, and complete manual review was NOT performed. Therefore cross-dataset near-duplicate status is `NOT VERIFIED` / unresolved.

**Within IP102:** The converted staging dataset (644 images) had 34 cross-split near-duplicate perceptual groups. The cleaned dataset (594 images) reduced the 33 approved groups to one representative each and excluded Group 19 in full (quarantined). The cleanup report states 0 known remaining within-IP102 candidate groups. Group 19 (3 images: `IP008000626`, `IP009000032`, `IP009000449`) remains quarantined pending label resolution and must not be reintroduced.

**Train/validation/test overlap:** Within each dataset, splits are disjoint by file. Cross-split near duplicates were previously found within IP102 staging (now cleaned). Cross-dataset split overlap is NOT VERIFIED due to incomplete candidate-pair review.

No suspected duplicates were deleted, moved, or quarantined by this audit. A report-only candidate manifest is recommended (see `TRAINING_PREPARATION_RECOMMENDATIONS.md`).

---

## 6. TAXONOMIC VERIFICATION

Scientific names are recorded only where supported by existing project references; live GBIF/CABI/IRRI confirmation was unavailable. Unresolved identities are marked `PENDING EXPERT VALIDATION`. No classes are merged.

**Existing original class (project-reference-supported):**
- Brown Planthopper — *Nilaparvata lugens* (Delphacidae); existing six-class AgriAssist class supported by existing project references.

**Five additional partially verified classes (conventional interpretations — not live-confirmed):**
- Small Brown Planthopper — *Laodelphax striatellus* (Delphacidae) (candidate)
- White-backed Planthopper — *Sogatella furcifera* (Delphacidae) (candidate)
- Yellow Rice Borer — *Scirpophaga incertulas* (candidate)
- Rice Gall Midge — *Orseolia oryzae* (candidate)
- Rice Water Weevil — *Lissorhoptrus oryzophilus* (candidate)

**UNRESOLVED (`PENDING EXPERT VALIDATION`):**
- Rice Leaf Caterpillar — not a unique species name; multiple rice-feeding caterpillars fit.
- Paddy Stem Maggot — common-name category; no binomial established; may or may not overlap Whorl Maggot / Rice Stemfly.
- Rice Stemfly — common-name category; species identity not established.
- Grain Spreader Thrips — "Thrips" suggests order Thysanoptera only; species/family unverified.

**Specific comparisons flagged:**
- Brown Planthopper vs Small Brown Planthopper: different species (*N. lugens* vs *L. striatellus*), same family. KEEP SEPARATE.
- Brown Planthopper vs White-backed Planthopper: different species (*N. lugens* vs *S. furcifera*). KEEP SEPARATE.
- Stem Borer (broad: *Scirpophaga*/*Chilo*) vs Yellow Rice Borer (*S. incertulas*): possible overlap; merge would change granularity. EXPERT APPROVAL REQUIRED. KEEP SEPARATE pending approval.
- Whorl Maggot (*Hydrellia* spp.) vs Paddy Stem Maggot: UNRESOLVED; do not merge.

No scientific names are invented and no expert approval is claimed. Existing taxonomic verification reports (`AGRIASSIST_NINE_CLASS_SCIENTIFIC_VERIFICATION.md`, `AGRIASSIST_UNRESOLVED_SPECIES.md`, `AGRIASSIST_TAXONOMIC_REVIEW.md`) were followed.

---

## 7. COMBINED 15-CLASS DATASET FEASIBILITY

**Compatibility evaluation:**

| Factor | Finding |
|---|---|
| Image formats | Compatible — both are `.jpg` |
| Annotation formats | Compatible — both YOLOv8 bounding-box, normalized [0,1] |
| Coordinate conventions | Compatible — normalized [0,1] xywh |
| Class ID conflicts | YES — both use IDs 0–(n-1) independently; original uses 0–5, IP102 uses 0–8. Direct concatenation would collide. |
| Split compatibility | Both have train/valid/test; compatible structure |
| Annotation quality | Original: 17 empty labels, 4 zero-boxes. IP102: clean. |
| Taxonomic uncertainty | HIGH — 4 classes unresolved, 5 partially verified, several keep-separate flags |
| Dataset size / balance | Original 6,040 images vs IP102 594 images; severe combined imbalance |
| Data leakage | Cross-dataset near-duplicates NOT VERIFIED (incomplete review) |
| Training script support | `train.py` accepts `--data` to any YAML; no hardcoded class count |

**Conclusion:** A combined 15-class dataset is NOT currently safe to produce. Blockers: class-ID collisions (both 0-based), unresolved taxonomy, unverified cross-dataset near duplicates, severe imbalance, and no combined YAML exists. No combined dataset, YAML, or class-ID assignment was created by this audit.

**DRAFT proposed class mapping table — DRAFT — PENDING APPROVAL** (no IDs assigned, no remapping performed):

| Original ID | Original class | IP102 ID | IP102 class | Suggested relationship | Status |
|---|---|---|---|---|---|
| 0 | Brown Planthopper | — | — | distinct | KEEP SEPARATE |
| — | — | 6 | Small Brown Planthopper | distinct species | KEEP SEPARATE |
| — | — | 5 | White-backed Planthopper | distinct species | KEEP SEPARATE |
| 4 | Stem Borer | 2 | Yellow Rice Borer | possible overlap | EXPERT APPROVAL REQUIRED |
| 5 | Whorl Maggot | 1 | Paddy Stem Maggot | UNRESOLVED | PENDING EXPERT VALIDATION |
| 1 | Green Leafhopper | — | — | — | — |
| 2 | Leaf Folder | — | — | — | — |
| 3 | Rice Bug | — | — | — | — |
| — | — | 0 | Rice Leaf Caterpillar | UNRESOLVED | PENDING EXPERT VALIDATION |
| — | — | 3 | Rice Gall Midge | candidate *Orseolia oryzae* | PARTIALLY VERIFIED |
| — | — | 4 | Rice Stemfly | UNRESOLVED | PENDING EXPERT VALIDATION |
| — | — | 7 | Rice Water Weevil | candidate *Lissorhoptrus oryzophilus* | PARTIALLY VERIFIED |
| — | — | 8 | Grain Spreader Thrips | UNRESOLVED | PENDING EXPERT VALIDATION |


---

## 8. YOLOv8 TRAINING SCRIPT AND MODEL READINESS

**`backend/ml/train.py`** (read-only inspection):
- Accepts `--data` (any YAML path) → CAN accept a separate 15-class dataset YAML.
- No hardcoded class count anywhere.
- `--project` (default `runs/agriassist`) and `--name` (default `rice_pest_cnn`) → supports independent output directories.
- `--device` default `0` (GPU); `cpu` supported but environment is CPU-only.
- Copies `best.pt` from `project/name/weights/best.pt` to `backend/ml/weights/best.pt` on completion → **DEFAULT BEHAVIOR OVERWRITES the existing six-class `best.pt`**. To avoid overwriting, a future run must use a non-default output path and must not copy over the active weights.

**`backend/ml/predictor.py`** (read-only inspection):
- `CLASS_INFO` hardcodes exactly six classes (brown-planthopper, green-leafhopper, leaf-folder, rice-bug, stem-borer, whorl-maggot).
- Model class names are loaded dynamically from weights via `result.names`, but the display mapping is the six-class `CLASS_INFO` lookup → a 15-class model's extra class IDs would have no display label unless `CLASS_INFO` is extended.
- `MODEL_PATH` defaults to `backend/ml/weights/best.pt`, overridable via `AGRIASSIST_MODEL` env var → CAN distinguish six-class and 15-class weights if pointed at different files.

**Answers:**
1. Can the current training script accept a separate 15-class dataset YAML? **YES** (via `--data`).
2. Does it assume exactly six classes anywhere? **NO** (no hardcoded class count).
3. Does the predictor hardcode six-class names? **YES** (`CLASS_INFO` has exactly 6 entries).
4. Are model class names loaded dynamically or hardcoded? **Dynamically from weights; display-mapped through the 6-class `CLASS_INFO`.**
5. Can a future model be trained without overwriting the current six-class model? **YES, but only if output directory is changed and the weights-copy step is not allowed to overwrite `backend/ml/weights/best.pt`** (default overwrites).
6. Does the training script support independent output directories? **YES** (`--project`/`--name`).
7. Can model loading and inference distinguish six-class and future 15-class weights? **YES via `MODEL_PATH`/`AGRIASSIST_MODEL`, but predictor display logic needs extension for 15 classes.**

**Files/locations requiring future updates:** `backend/ml/predictor.py` (CLASS_INFO, label mapping), `backend/ml/train.py` (weights-copy safeguard), Flutter `frontend/lib/data/pest_catalog.dart` (catalog entries), `backend/database.sql` (pest records), active `best.pt`/weights management.


---

## 9. HARDWARE AND TRAINING RESOURCE AUDIT

**Verified:**
- Python: 3.13.7
- Ultralytics: 8.3.199
- PyTorch: 2.12.0+cpu
- CUDA available: **False** (CPU-only build)
- GPU: none available → CPU training only
- System RAM: 8 GB (verified: 8,589,934,592 bytes)

**NOT VERIFIED (output could not be cleanly captured):** available disk space, CPU model/core count.

**Training feasibility (conservative):** CPU-only training on 8 GB RAM with a combined 6,634-image dataset is feasible but slow; expect substantially longer training times than GPU. No specific duration or accuracy is promised. A 15-class model on CPU is the most resource-demanding scenario. The small IP102 classes (10–24 images) risk overfitting without augmentation/reweighting.

---

## 10. ACTIVE AGRIASSIST APPLICATION SAFETY CHECK

**Verified — the existing application remains six-class:**
- Active model `backend/ml/weights/best.pt`: six classes (6,246,378 bytes).
- `backend/ml/predictor.py`: `CLASS_INFO` has exactly six classes.
- Database `backend/database.sql`: exactly six pest records (the original six classes); no IP102 additional classes inserted.
- Flutter `frontend/lib/data/pest_catalog.dart`: 6 entries with `activeModelSupported: true` / status `'Active AI Class'`; 9 entries with `activeModelSupported: false` / status `'Additional Dataset Class — Under Expert Validation'` / category `'Additional Dataset Classes'`.
- The nine additional IP102 classes are treated as staging / under-validation only, NOT as active AI prediction classes.
- No IP102 class is incorrectly treated as an active AI class.

**Conclusion:** The active six-class identification workflow is intact. The additional classes remain staging. No change to active configuration was made or is required by this audit.


---

## 11. FINAL READINESS DECISIONS

Statuses used: READY / CONDITIONALLY READY / NOT READY / NEEDS EXPERT VALIDATION / NOT VERIFIED.

| # | Decision | Status | Basis |
|---|---|---|---|
| A | Original six-class dataset | **READY** | Structure sound; 6,040 images all paired; valid YOLO format; 10,302 annotation rows; moderate but not critical imbalance. |
| B | Additional nine-class IP102 dataset | **CONDITIONALLY READY** | Structurally valid; 594 images all paired; 614 boxes; but severe class imbalance (3 classes ≤24 images), 4 unresolved taxa, Group 19 quarantined, prior near-duplicate history. |
| C | Combined 15-class dataset | **NOT READY** | Class-ID collisions (both 0-based); unresolved taxonomy; cross-dataset near-duplicates NOT VERIFIED; severe combined imbalance; no combined YAML; no class-ID assignment made. |
| D | YOLOv8 training preparation | **CONDITIONALLY READY** | `train.py` accepts separate YAML and independent output dirs; but CPU-only, 8 GB RAM, predictor hardcodes 6 classes, default `train.py` overwrites `best.pt`. |
| E | Active AgriAssist application integration | **NOT READY** | App is six-class; predictor, catalog, DB, and weights all six-class; integrating 15 classes requires predictor/catalog/DB/model updates not yet done. |

**Combined dataset is NOT labeled READY** because taxonomy, annotation, leakage, and class-mapping issues remain unresolved.

---

## 12. RECOMMENDED NEXT STEPS (read-only planning; no changes made)

1. Resolve taxonomic uncertainty: obtain the official IP102 class glossary and expert confirmation for the 4 unresolved and 5 partially verified additional IP102 classes (do not merge any class).
2. Complete the cross-dataset near-duplicate candidate-pair review (~153–154 pairs); produce a report-only manifest; do not delete/move files.
3. Address IP102 class imbalance: collect more images for Grain Spreader Thrips, Rice Stemfly, Paddy Stem Maggot before combined training.
4. Decide class-ID scheme for 15 classes (resolve 0–5 vs 0–8 collision) and create a new combined `data.yaml` (do not modify existing YAMLs).
5. Update `predictor.py` `CLASS_INFO` and Flutter catalog for 15 classes only after expert approval; keep active six-class workflow intact.
6. Configure `train.py` to write to an independent output directory (`--project`/`--name`) and avoid overwriting `backend/ml/weights/best.pt`.
7. Verify disk space and run a dataset-load / Ultralytics `check_det_dataset` dry-run on a proposed 15-class YAML (no training).
8. Re-run this audit after any approved dataset or configuration change.

**Were any existing project files or datasets modified? NO.** This audit was strictly read-only. Only the three new report files inside `reports/training_readiness_audit/` were created.

