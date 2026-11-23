# AgriAssist Class Mapping and Dataset Statistics

**Audit type:** READ-ONLY inspection and reporting. No merging, remapping, or class-ID assignment was performed.

**Audit date and time:** 2026-11-07 (system date 11/7/2026)

**Verified project root:** `C:\xampp_new\htdocs\AgriAssist_Final`

**Verified dataset paths:**
- Original AgriAssist dataset YAML: `C:\xampp_new\htdocs\AgriAssist_Final\dataset\rice-pests\data.yaml`
- IP102 cleaned dataset YAML: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\data.yaml`

**Source of statistics:** recalculated by parsing actual label files (read-only). No dataset files were modified.

---

## 1. CLASS INVENTORY FROM YAML CONFIGURATIONS

### Original six AgriAssist classes (`dataset/rice-pests/data.yaml`, nc=6)

| Original class ID | Original class name (YAML slug) | Display name |
|---|---|---|
| 0 | brown-planthopper | Brown Planthopper |
| 1 | green-leafhopper | Green Leafhopper |
| 2 | leaf-folder | Leaf Folder |
| 3 | rice-bug | Rice Bug |
| 4 | stem-borer | Stem Borer |
| 5 | whorl-maggot | Whorl Maggot |

### Additional nine IP102 classes (`dataset_expansion/cleaned/ip102_9class_yolo/data.yaml`, nc=9)

| IP102 class ID | Additional class name (YAML) | Display name |
|---|---|---|
| 0 | Rice Leaf Caterpillar | Rice Leaf Caterpillar |
| 1 | Paddy Stem Maggot | Paddy Stem Maggot |
| 2 | Yellow Rice Borer | Yellow Rice Borer |
| 3 | Rice Gall Midge | Rice Gall Midge |
| 4 | Rice Stemfly | Rice Stemfly |
| 5 | White-backed Planthopper | White-backed Planthopper |
| 6 | Small Brown Planthopper | Small Brown Planthopper |
| 7 | Rice Water Weevil | Rice Water Weevil |
| 8 | Grain Spreader Thrips | Grain Spreader Thrips |

**Class ID conflict:** Both datasets use 0-based contiguous IDs. The original uses 0–5; IP102 uses 0–8. Direct combination would collide on IDs 0–5. No remapping was performed; final 15-class IDs are NOT assigned by this audit.

---

## 2. CLASS COMPARISON TABLE (15 classes)

Scientific names are recorded only where supported by existing project references. Live GBIF/CABI/IRRI confirmation was unavailable. Names marked "(candidate)" are conventional interpretations, NOT verified. Unresolved identities use `PENDING EXPERT VALIDATION`. No classes are merged. No expert approval is claimed.

| Original class ID | Original class name | IP102 class ID | IP102 class name | Scientific name (if verified) | Possible taxonomic relationship | Mapping status | Expert approval status | Recommendation |
|---|---|---|---|---|---|---|---|---|
| 0 | Brown Planthopper | — | — | *Nilaparvata lugens* (Delphacidae) | — | Distinct class | Not applicable (existing active class) | Keep separate |
| — | — | 6 | Small Brown Planthopper | *Laodelphax striatellus* (candidate, Delphacidae) | Same family as Brown Planthopper, different species | Distinct class | Not approved | Keep separate |
| — | — | 5 | White-backed Planthopper | *Sogatella furcifera* (candidate, Delphacidae) | Same family as Brown Planthopper, different species | Distinct class | Not approved | Keep separate |
| — | — | 0 | Rice Leaf Caterpillar | UNRESOLVED | May overlap Leaf Folder conceptually | PENDING EXPERT VALIDATION | Not approved | Do not auto-map to Leaf Folder |
| — | — | 1 | Paddy Stem Maggot | UNRESOLVED | May overlap Whorl Maggot / Rice Stemfly | PENDING EXPERT VALIDATION | Not approved | Do not merge |
| — | — | 2 | Yellow Rice Borer | *Scirpophaga incertulas* (candidate) | Possible overlap with broad Stem Borer | PARTIALLY VERIFIED | Expert approval required | Keep separate pending approval |
| — | — | 3 | Rice Gall Midge | *Orseolia oryzae* (candidate) | — | Distinct class | Not approved | Keep separate |
| — | — | 4 | Rice Stemfly | UNRESOLVED | May overlap Paddy Stem Maggot | PENDING EXPERT VALIDATION | Not approved | Do not merge |
| — | — | 7 | Rice Water Weevil | *Lissorhoptrus oryzophilus* (candidate) | — | Distinct class | Not approved | Keep separate |
| — | — | 8 | Grain Spreader Thrips | UNRESOLVED (Thysanoptera order only) | — | PENDING EXPERT VALIDATION | Not approved | Obtain expert ID |
| 1 | Green Leafhopper | — | — | *Nephotettix* spp. / *N. virescens* (project refs) | — | Distinct class | Not applicable | Keep separate |
| 2 | Leaf Folder | — | — | *Cnaphalocrocis* spp. / *C. medinalis* (project refs) | — | Distinct class | Not applicable | Keep separate |
| 3 | Rice Bug | — | — | *Leptocorisa* spp. / *L. oratorius* (project refs) | — | Distinct class | Not applicable | Keep separate |
| 4 | Stem Borer | — | — | *Scirpophaga* spp. / *Chilo* spp. (project refs, broad) | Possible overlap with Yellow Rice Borer | Distinct class | Not applicable | Keep separate pending Yellow Rice Borer review |
| 5 | Whorl Maggot | — | — | *Hydrellia* spp. / *H. philippina* (project refs) | Possible overlap with Paddy Stem Maggot | Distinct class | Not applicable | Keep separate pending Paddy Stem Maggot review |

**Flagged comparisons (do not merge without expert approval):**
1. Brown Planthopper vs Small Brown Planthopper — distinct species (*N. lugens* vs *L. striatellus*), same family. KEEP SEPARATE.
2. Brown Planthopper vs White-backed Planthopper — distinct species (*N. lugens* vs *S. furcifera*). KEEP SEPARATE.
3. Stem Borer vs Yellow Rice Borer — possible overlap (*Scirpophaga*/*Chilo* broad vs *S. incertulas* specific). EXPERT APPROVAL REQUIRED. KEEP SEPARATE pending approval.
4. Whorl Maggot vs Paddy Stem Maggot — UNRESOLVED; do not merge.
5. Rice Stemfly vs Paddy Stem Maggot — both common-name categories; may be distinct or alternative names. UNRESOLVED; do not merge.

**Statuses:**
- `PENDING EXPERT VALIDATION` used when scientific identity is unresolved: Rice Leaf Caterpillar, Paddy Stem Maggot, Rice Stemfly, Grain Spreader Thrips (four additional classes).
- PARTIALLY VERIFIED (conventional, not live-confirmed; additional IP102 classes only): Small Brown Planthopper, White-backed Planthopper, Yellow Rice Borer, Rice Gall Midge, Rice Water Weevil (five additional classes).
- Brown Planthopper is an existing six-class AgriAssist class supported by existing project references (*Nilaparvata lugens*); it is counted separately, not among the five partially verified additional classes.
- No scientific names invented; no expert approval claimed.


---

## 3. DATASET STATISTICS — ORIGINAL SIX-CLASS DATASET

**Image counts (verified from files):**

| Split | Images | Labels | Pairing |
|---|---:|---:|---|
| Train | 4,830 | 4,830 | PASS |
| Validation | 602 | 602 | PASS |
| Test | 608 | 608 | PASS |
| **Total** | **6,040** | **6,040** | **PASS** |

**Bounding-box counts (verified by parsing labels):**

| Split | Annotation rows | Valid boxes | Zero-dimension boxes |
|---|---:|---:|---:|
| Train | 8,183 | 8,180 | 3 |
| Validation | 1,091 | 1,090 | 1 |
| Test | 1,028 | 1,028 | 0 |
| **Total** | **10,302** | **10,298** | **4** |

The 4 zero-dimension boxes (width <= 0 or height <= 0) are excluded from valid boxes: Train = 3 (2 Brown Planthopper, 1 Stem Borer), Validation = 1 (Stem Borer), Test = 0. Per-class valid-box totals below sum to 10,298, and percentages use 10,298 as the denominator.

**Per-class statistics (original):**

| ID | Class | Train images | Train boxes | Valid images | Valid boxes | Test images | Test boxes | Total images | Total boxes | % of boxes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 | Brown Planthopper | — | 2,274 | — | 388 | — | 256 | — | 2,918 | 28.3% |
| 1 | Green Leafhopper | — | 827 | — | 103 | — | 104 | — | 1,034 | 10.0% |
| 2 | Leaf Folder | — | 1,169 | — | 138 | — | 152 | — | 1,459 | 14.2% |
| 3 | Rice Bug | — | 1,026 | — | 131 | — | 137 | — | 1,294 | 12.6% |
| 4 | Stem Borer | — | 859 | — | 109 | — | 110 | — | 1,078 | 10.5% |
| 5 | Whorl Maggot | — | 2,025 | — | 221 | — | 269 | — | 2,515 | 24.4% |

Note: per-class image counts are not directly available from label parsing without an additional image-level pass; the table reports verified per-class box counts. All classes appear in train/valid/test splits (each image is single-class).

**Annotation quality (original):**
- Empty labels: 17
- Malformed rows: 0
- Invalid class IDs: 0
- Coordinates outside [0,1]: 0
- Zero/negative box width/height: 4
- Multi-object images: 1,373
- Multi-class images: 0

**Image format:** all `.jpg`, 6,040 files, 0 zero-byte, 0 corrupt in 60-image sample (full decode NOT VERIFIED).


---

## 4. DATASET STATISTICS — IP102 NINE-CLASS CLEANED DATASET

**Image counts (verified from files):**

| Split | Images | Labels | Pairing |
|---|---:|---:|---|
| Train | 377 | 377 | PASS |
| Validation | 97 | 97 | PASS |
| Test | 120 | 120 | PASS |
| **Total** | **594** | **594** | **PASS** |

**Bounding-box counts (verified by parsing labels):**

| Split | Valid boxes |
|---|---:|
| Train | 388 |
| Validation | 102 |
| Test | 124 |
| **Total** | **614** |

**Per-class statistics (IP102 cleaned):**

| ID | Class | Train images | Train boxes | Valid images | Valid boxes | Test images | Test boxes | Total images | Total boxes | % of boxes |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 | Rice Leaf Caterpillar | — | 79 | — | 23 | — | 26 | — | 128 | 20.8% |
| 1 | Paddy Stem Maggot | — | 14 | — | 4 | — | 6 | — | 24 | 3.9% |
| 2 | Yellow Rice Borer | — | 56 | — | 7 | — | 16 | — | 79 | 12.9% |
| 3 | Rice Gall Midge | — | 52 | — | 12 | — | 13 | — | 77 | 12.5% |
| 4 | Rice Stemfly | — | 14 | — | 5 | — | 4 | — | 23 | 3.7% |
| 5 | White-backed Planthopper | — | 45 | — | 13 | — | 15 | — | 73 | 11.9% |
| 6 | Small Brown Planthopper | — | 31 | — | 6 | — | 11 | — | 48 | 7.8% |
| 7 | Rice Water Weevil | — | 87 | — | 26 | — | 29 | — | 142 | 23.1% |
| 8 | Grain Spreader Thrips | — | 10 | — | 6 | — | 4 | — | 20 | 3.3% |

Note: per-class image counts are available in the prior cleanup/validation reports (train/valid/test image counts per class); this report emphasizes verified box counts. All nine classes appear in all three splits.

**Annotation quality (IP102 cleaned):**
- Empty labels: 0
- Malformed rows: 0
- Invalid class IDs: 0
- Coordinates outside [0,1]: 0
- Zero/negative box width/height: 0
- Multi-object images: 19
- Multi-class images: 0

**Image format:** all `.jpg`, 594 files, 0 zero-byte, 0 corrupt in 60-image sample (full decode NOT VERIFIED).


---

## 5. UNDERREPRESENTED AND IMBALANCED CLASSES

**Original dataset (moderate imbalance):**
- Most dominant: Brown Planthopper (28.3%), Whorl Maggot (24.4%).
- Least represented: Green Leafhopper (10.0%), Stem Borer (10.5%).
- All classes have ≥827 training boxes; no class is critically data-poor.

**IP102 cleaned dataset (severe imbalance):**
- Most dominant: Rice Water Weevil (23.1%, 142 boxes), Rice Leaf Caterpillar (20.8%, 128 boxes).
- Severely underrepresented: Grain Spreader Thrips (3.3%, 20 boxes, 4 test images), Rice Stemfly (3.7%, 23 boxes, 4 test images), Paddy Stem Maggot (3.9%, 24 boxes, 6 test images).
- These three classes have ≤14 training boxes and ≤6 test images; per-class metrics will have high variance.

**Combined (if merged, not created):** IP102's 594 images would be a small minority vs original's 6,040; IP102 classes would risk being drowned out unless reweighted/resampled.

**Data collection recommendations:** see `TRAINING_PREPARATION_RECOMMENDATIONS.md`.

---

## 6. COMBINED 15-CLASS STATISTICS (PROJECTION ONLY — NOT CREATED)

If both datasets were combined without any remapping or filtering:

- Total images: 6,040 + 594 = 6,634
- Total labels: 6,040 + 594 = 6,634 (all paired within each dataset)
- Total boxes: 10,302 + 614 = 10,916 (annotation rows; 10,912 valid after excluding original's 4 zero-boxes)
- Class ID conflict: IDs 0–5 exist in both datasets → must be remapped before any combined training. No remapping performed.

This projection is for planning only. No combined dataset, YAML, or split was generated.

---

## 7. VERIFICATION NOTES AND LIMITS

- Statistics were recalculated from actual files; they match previously reported figures (6,040 images / 10,302 rows original; 594 images / 614 boxes IP102) except that 4 original zero-dimension boxes were excluded from the valid-box count (10,298 valid).
- Per-class image counts by split were not independently recomputed via an image-level pass; they are taken from prior validated reports where noted and cross-checked against box counts.
- Full-image decode/corruption was sampled (60 images per dataset) only; full decode is NOT VERIFIED due to runtime constraints.
- Scientific names and expert approval statuses come from existing project taxonomic reports; live authoritative lookups were unavailable.
- No class was merged, remapped, or assigned a final 15-class ID.

