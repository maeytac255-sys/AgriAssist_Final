# AgriAssist Six-Class-Only Cleanup Report

**Date:** 2026-11-17

## Summary

AgriAssist's active identification and pest-library surfaces now expose only
the six original rice-pest classes:

1. `brown-planthopper`
2. `green-leafhopper`
3. `leaf-folder`
4. `rice-bug`
5. `stem-borer`
6. `whorl-maggot`

The nine-class cleaned dataset was removed. The original dataset, model,
database schema, and database records were not modified.

## Removed

- `dataset_expansion/cleaned/ip102_9class_yolo/`
  - Verified as a separate YOLO dataset with `nc: 9`.
  - Contained 594 images, 594 labels, and one YAML file (1,189 files total;
    22,342,479 bytes).
  - Its split counts were 377 train, 97 validation, and 120 test image/label
    pairs.

## Modified

- `frontend/lib/data/pest_catalog.dart` — removed the nine expansion-only
  catalog entries; the catalog now contains only the six active classes.
- `frontend/lib/screens/feature_screens.dart` — removed expansion-only library
  entries and restricts database-backed library results to the six catalog
  classes.
- `backend/ml/predictor.py` — only emits detections whose model label is in the
  six-class mapping; unsupported labels are omitted.
- `backend/api/main.py` — `/api/pests` now queries only the six supported slugs.
- `frontend/test/pest_catalog_test.dart` — added a test for the exact six-class
  catalog.
- `backend/tests/test_predictor.py` — added tests that reject unsupported
  model labels.
- `reports/cleanup/6_CLASS_ONLY_CLEANUP_REPORT.md` — this report.

## Preserved

- Original six-class dataset, including `dataset/rice-pests-detection-repaired/`,
  its images, labels, and YAML.
- `backend/ml/weights/best.pt` (not deleted, replaced, or modified).
- Existing database schema and records; no migrations or record cleanup were
  performed.
- Existing six-class pest images/assets and all other frontend assets.
- Existing training-readiness and six-class audit reports.
- Expansion research/history and source artifacts, including
  `dataset_expansion/converted/ip102_9class_yolo/`, quarantine/raw material,
  scripts, reports, and academic review documents. These are retained as
  historical/staging artifacts and are not used by active application code.
- Existing identification history and reports/documentation.

## Integrity and Configuration

- `dataset/rice-pests-detection-repaired/` remained at 12,081 files and
  244,777,320 bytes. Its before/after manifest SHA-256 matched:
  `2EE9A05DC570E38A9BA125AAADE506F682D80CB5CB6A7230EB58919E488B62AA`.
- The original dataset YAMLs still specify six classes with the original
  class names and IDs.
- `backend/ml/weights/best.pt` remained 6,246,378 bytes. Its before/after
  SHA-256 matched:
  `1887D9F5D87A4C04AC4C20241AD08D83374F92AC12A084FB18FFBC876201EE2A`.
- Loading the preserved model reported exactly six names, matching the
  supported class list above.
- All six catalog image references exist. The sample-image selector uses the
  active six-class catalog.
- `/api/pests` is constrained to the six supported slugs, and the predictor
  returns “No supported rice pest detected” if every model output is outside
  the whitelist.

## Validation Results

- `flutter analyze` — passed with no issues.
- `flutter test` — passed (4 tests). The existing register widget test emits
  off-screen tap warnings; the test suite still passes.
- `flutter build web` — passed.
- Backend predictor tests — passed (2 tests).
- Python syntax compilation for the API, predictor, and predictor tests —
  passed.
- FastAPI started successfully; `/openapi.json` returned HTTP 200 and included
  `/api/identify` and `/api/pests`.
- A real inference using the preserved `best.pt` completed successfully and
  returned a supported six-class label.
- Database query construction for `/api/pests` was checked with a mock; it
  supplies exactly the six supported slugs. No database records were altered.

## Remaining References and Issues

- The active backend/frontend implementation contains no IP102 or nine-class
  expansion references. The backend test file contains two expansion labels
  only as negative test fixtures to verify that unsupported model outputs are
  rejected.
- IP102/class-name references remain in existing academic reviews, training
  readiness reports, expansion scripts, and conversion/quarantine artifacts.
  They document prior dataset research and were intentionally preserved.
- `dataset_expansion/converted/ip102_9class_yolo/` remains as a historical
  converted copy; it is not used by the active app. Nine-class image assets
  also remain on disk but are no longer cataloged or selectable as samples.
- No active-system issue was found. The authenticated, database-backed
  identification HTTP request was not exercised end-to-end; the API startup,
  route registration, six-class database filter, and real model inference were
  validated separately.
