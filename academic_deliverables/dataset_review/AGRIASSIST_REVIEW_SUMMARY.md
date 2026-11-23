# AgriAssist Taxonomic Review Summary

## Final status

**NEEDS TAXONOMIC REVIEW**

## Verified findings

- Original dataset: `dataset/`; 6,040 images, 6,040 labels, and 10,302 bounding boxes.
- Original split counts: 4,830 train, 602 validation, 608 test.
- Original classes: six IDs 0–5, matching `dataset/rice-pests/data.yaml`.
- Cleaned IP102 dataset: `dataset_expansion/cleaned/ip102_9class_yolo/`.
- Cleaned IP102 split counts: 377 train, 97 validation, 120 test.
- Cleaned IP102 totals: 594 images, 594 labels, 614 bounding boxes.
- All nine IP102 classes occur in all three splits and all image-label pairs match.
- The cleaned images were previously verified as an IP102-derived subset by filename and SHA-256 comparison.
- No exact SHA-256 overlap was previously found between the six-class and cleaned IP102 datasets.
- Active model `backend/ml/weights/best.pt` has six classes.
- Backend, Flutter catalog, and PostgreSQL seed data support six classes only.
- The nine-class dataset is not integrated.

## Taxonomic decisions

| Pair or issue | Current recommendation |
|---|---|
| Brown Planthopper vs Small Brown Planthopper | Keep separate |
| Brown Planthopper vs White-backed Planthopper | Keep separate |
| Stem Borer vs Yellow Rice Borer | Possible merge only with expert approval |
| Whorl Maggot vs Paddy Stem Maggot | Requires taxonomic verification |
| Rice Leaf Caterpillar, Rice Stemfly, Grain Spreader Thrips | Exact species identity requires verification |

The local XML/YOLO annotations provide class strings and boxes, not authoritative species determinations. Similar common names must not be treated as synonyms.

## Class-count summary

| ID | Class | Train boxes | Valid boxes | Test boxes | Total |
|---:|---|---:|---:|---:|---:|
| 0 | Rice Leaf Caterpillar | 79 | 23 | 26 | 128 |
| 1 | Paddy Stem Maggot | 14 | 4 | 6 | 24 |
| 2 | Yellow Rice Borer | 56 | 7 | 16 | 79 |
| 3 | Rice Gall Midge | 52 | 12 | 13 | 77 |
| 4 | Rice Stemfly | 14 | 5 | 4 | 23 |
| 5 | White-backed Planthopper | 45 | 13 | 15 | 73 |
| 6 | Small Brown Planthopper | 31 | 6 | 11 | 48 |
| 7 | Rice Water Weevil | 87 | 26 | 29 | 142 |
| 8 | Grain Spreader Thrips | 10 | 6 | 4 | 20 |

Low-count classes: Grain Spreader Thrips, Rice Stemfly, and Paddy Stem Maggot.

## Near-duplicate review

The repository contains the prior report for 34 within-IP102 candidate groups and the subsequent cleanup report. It does not contain a complete file listing the approximately 153–154 cross-dataset candidate pairs. Consequently, complete manual review of those cross-dataset candidates was not performed and no visual classifications are claimed.

The prior cleanup report states that the cleaned IP102 dataset has no known remaining within-IP102 candidate groups. The broader cross-dataset screen remains **NEEDS DATASET REVIEW**.

## Risks before combining

- Broad existing “Stem Borer” versus specific “Yellow Rice Borer” may create inconsistent label granularity.
- Brown, Small Brown, and White-backed Planthoppers are related but distinct species categories.
- Paddy Stem Maggot, Rice Stemfly, and Whorl Maggot may overlap in common-name usage; exact species mapping is unresolved.
- Cross-dataset perceptual candidates have not been manually resolved.
- Low-count classes may produce unstable future evaluation.

## Recommended next steps

1. Obtain expert taxonomic confirmation for ambiguous IP102 class names.
2. Define whether the existing Stem Borer class is a broad group or a specific species category.
3. Recover or generate a complete cross-dataset candidate-pair manifest for manual visual review without altering data.
4. Approve a taxonomy and mapping policy before creating any combined dataset.
5. Keep the active six-class application and model unchanged until a separately trained and evaluated model is approved.

## Safety verification

- Original dataset files modified: **No**
- Images or annotations deleted/moved: **No**
- Model weights changed: **No**
- Training performed: **No**
- Backend/frontend changed: **No**
- Database changed: **No**
- Existing configurations changed: **No**
- New audit reports created: these three files only
