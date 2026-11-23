# AgriAssist Nine-Class Reference Cleanup Report

**Date:** 2026-11-19  
**Status: COMPLETED AND VERIFIED** (active application reference cleanup)

## Summary

The active model, predictor, API whitelist, pest catalog, and database seed
data use the six original classes only. The only active nine-class-related
reference found was Flutter's directory-wide pest asset declaration, which
bundled nine unused experimental pest images. `frontend/pubspec.yaml` now
lists only the six images in the active pest catalog. The nine image files
remain on disk; no dataset or image files were deleted.

The `dataset_expansion/` path was already absent at the start of this task.
No physical dataset deletion was performed as part of this cleanup, and this
report makes no claim that an IP102 dataset elsewhere has been deleted.

## Files Audited

- Active frontend: `frontend/lib/data/pest_catalog.dart`,
  `frontend/lib/screens/feature_screens.dart`,
  `frontend/lib/screens/identify_screen.dart`,
  `frontend/lib/screens/public_home_screen.dart`,
  `frontend/pubspec.yaml`, and frontend tests.
- Active backend: `backend/ml/predictor.py`, `backend/api/main.py`, and
  `backend/tests/test_predictor.py`.
- Database seed/schema files: `backend/database.sql`,
  `database/database.sql`, `database/migrations/database.sql`, and migration
  files under `database/migrations/`.
- Dataset configurations: `dataset/rice-pests/data.yaml`,
  `dataset/rice-pests/data_backup.yaml`, and
  `dataset/rice-pests-detection-repaired/data.yaml`.
- Project reports, academic deliverables, READMEs, and documentation.
- Pest image assets under `frontend/assets/images/pests/`.

## Reference Classification

### A. Active application reference

- `frontend/pubspec.yaml` previously declared the whole
  `assets/images/pests/` directory. This caused nine unused experimental
  images to be included in the Flutter asset bundle. The declaration was
  replaced with individual references to the six active pest images.
- No experimental class names were found in active Flutter library,
  identification, or home-screen code; backend predictor/API code; or database
  seed SQL.

### B. Experimental dataset/training reference

- No `dataset_expansion/` directory was present at audit start. It was not
  created, moved, or deleted by this task.
- Current dataset YAMLs under `dataset/` contain only the six supported
  classes. Historical reports still refer to the former expansion path.
- No nine-class dataset path or class mapping is used by active training or
  prediction code.

### C. Documentation/report only

IP102/nine-class mentions remain as historical research, audit, or cleanup
records in:

- `academic_deliverables/dataset_review/AGRIASSIST_CLASS_MAPPING_RECOMMENDATION.csv`
- `academic_deliverables/dataset_review/AGRIASSIST_REVIEW_SUMMARY.md`
- `academic_deliverables/dataset_review/AGRIASSIST_TAXONOMIC_REVIEW.md`
- `academic_deliverables/expert_review_package/AGRIASSIST_NINE_CLASS_EXPERT_TAXONOMIC_REVIEW_PACKAGE.md`
- `academic_deliverables/final/AgriAssist_Documentation_Accuracy_Report.md`
- `academic_deliverables/scientific_verification/AGRIASSIST_NINE_CLASS_SCIENTIFIC_VERIFICATION.md`
- `academic_deliverables/scientific_verification/AGRIASSIST_TAXONOMIC_REFERENCE_MATRIX.csv`
- `academic_deliverables/scientific_verification/AGRIASSIST_TAXONOMIC_REFERENCE_MATRIX_CORRECTED.csv`
- `academic_deliverables/scientific_verification/AGRIASSIST_UNRESOLVED_SPECIES.md`
- `academic_deliverables/scientific_verification/FINAL_TAXONOMIC_MAPPING_RECOMMENDATION.md`
- `academic_deliverables/scientific_verification/IP102_OFFICIAL_CLASS_GLOSSARY_REVIEW.md`
- `academic_deliverables/scientific_verification/NINE_CLASS_AUTHORITATIVE_SOURCE_VERIFICATION.md`
- `reports/cleanup/6_CLASS_ONLY_CLEANUP_REPORT.md`
- `reports/cleanup/FINAL_DATASET_EXPANSION_REMOVAL_REPORT.md`
- `reports/training_readiness_audit/CLASS_MAPPING_AND_DATASET_STATISTICS.md`
- `reports/training_readiness_audit/TRAINING_PREPARATION_RECOMMENDATIONS.md`
- `reports/training_readiness_audit/TRAINING_READINESS_REPORT.md`

These were preserved as project history and were not changed.

### D. Unused assets

The following nine expansion-specific image files remain in
`frontend/assets/images/pests/`, but are absent from the active catalog and
are no longer included in the Flutter bundle:

- `grain_spreader_thrips.jpg`
- `paddy_stem_maggot.jpg`
- `rice_gall_midge.jpg`
- `rice_leaf_caterpillar.jpg`
- `rice_stemfly.jpg`
- `rice_water_weevil.jpg`
- `small_brown_planthopper.jpg`
- `white_backed_planthopper.jpg`
- `yellow_rice_borer.jpg`

The six catalogued pest images remain present, and the web build contains
exactly those six pest assets.

### E. Test-only references

`backend/tests/test_predictor.py` contains `rice_leaf_caterpillar` and
`grain_spreader_thrips` only as unsupported-label fixtures. They verify that
the predictor rejects model outputs outside the six-class whitelist. These
are not runtime class mappings and were retained as regression tests.

## Changes and Backup

- Modified `frontend/pubspec.yaml`: replaced the broad
  `assets/images/pests/` asset-directory entry with explicit paths for the six
  catalogued pest images.
- No other application code, dataset YAML, database file, or model was
  modified.
- Timestamped pre-edit backup:
  `reports/cleanup/backups/20261119_181820_frontend_pubspec.yaml.bak`
- Backup SHA-256:
  `2A41E5E02B70585201FD91FF536D7D34BD8CCBC39158BD81E3E523C0DB05440F`

## Protected Files and Integrity

- Active model `backend/ml/weights/best.pt` SHA-256 before and after:
  `1887D9F5D87A4C04AC4C20241AD08D83374F92AC12A084FB18FFBC876201EE2A`.
- Full `dataset/` manifest remains 24,170 files / 491,913,048 bytes with
  SHA-256 `BBB715FF2AA8A8B7D703CA723224C00A05B1225B3F59C47B5A00EF9B9CA04263`,
  matching the previously recorded manifest.
- `dataset/rice-pests-detection-repaired/` remains 12,081 files /
  244,777,320 bytes with SHA-256
  `2EE9A05DC570E38A9BA125AAADE506F682D80CB5CB6A7230EB58919E488B62AA`,
  matching its previously recorded manifest.
- Six-class dataset YAMLs and pest catalog remain unchanged. The backend
  model/predictor/API supported slug order is exactly:
  `brown-planthopper`, `green-leafhopper`, `leaf-folder`, `rice-bug`,
  `stem-borer`, `whorl-maggot`.
- The UI catalog contains the same six entries in presentation order and does
  not assign model class IDs.
- Database seed SQL files contain the six supported pests only. No database
  connection, migration, or write was performed; existing live database rows
  were not queried or changed.

## Validation Results

- Backend unit tests: passed (2 predictor whitelist tests).
- Backend Python syntax check: passed.
- Flutter analyze: passed with no issues.
- Flutter tests: passed (4 tests). The existing registration test emitted
  off-screen tap warnings; no test failed.
- Flutter web build: passed.
- Generated web bundle pest assets: exactly six expected active images; no
  nine-class identifiers found in generated JavaScript/JSON/HTML/CSS.
- Backend model and predictor metadata: verified exact six-class order with
  the project's Ultralytics 8.4.190 environment.
- Post-cleanup search of active backend, frontend library, Flutter asset
  declarations, and database SQL: no nine-class/IP102 identifiers found.
- Dataset manifests and model hash matched the stored before-task values.

One initial model-order validation command was run from the project root and
failed to import the backend's `ml` package. It was rerun from `backend/` with
the project's virtual environment and passed.

## Remaining Items

- Historical report references and the two negative test fixtures remain for
  documentation and regression coverage.
- Nine unused image files remain physically present but are not bundled or
  referenced by active UI code.
- The `dataset_expansion/` directory was absent before this task; no dataset
  deletion was performed in this task.
- No live database records were queried. No schema or record operation was
  performed.
