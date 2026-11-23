# Six-Class Model Integration and Prediction Verification

**Date:** 2026-11-19  
**Status: PARTIALLY VERIFIED**

## Scope

Read-only inspection and verification of the existing model, predictor, API
contract, and Flutter result mapping. No application source, dataset, database,
or model files were changed. No training was run.

## Model Loading and Class Mapping

- Active checkpoint loaded from
  `backend/ml/weights/best.pt` using the project's backend virtual environment
  (Ultralytics 8.4.190).
- The loaded checkpoint exposes exactly:

  | ID | Model class |
  |---:|---|
  | 0 | `brown-planthopper` |
  | 1 | `green-leafhopper` |
  | 2 | `leaf-folder` |
  | 3 | `rice-bug` |
  | 4 | `stem-borer` |
  | 5 | `whorl-maggot` |

- `backend/ml/predictor.py` has the same six-entry `CLASS_INFO` order and
  derives `SUPPORTED_PEST_SLUGS` from it. The API's pest-library query uses
  that supported-slug list.
- Checkpoint SHA-256 before and after verification:
  `1887D9F5D87A4C04AC4C20241AD08D83374F92AC12A084FB18FFBC876201EE2A`.
- No nine-class model names or mappings are present in active backend or
  frontend source. Predictor tests contain unsupported experimental labels
  only as negative fixtures.

## Prediction Implementation and Response Mapping

`predict_image` loads the active checkpoint, runs YOLO prediction at confidence
threshold 0.25, normalizes model class names, and discards any result not
present in the six-class `CLASS_INFO` mapping. For supported boxes it returns:

- `slug` and display `label` from the class mapping;
- `confidence` as a percentage rounded to two decimal places;
- `box` as four rounded pixel coordinates `[x1, y1, x2, y2]`;
- a detection list sorted by descending confidence; and
- top-level detection fields corresponding to the highest-confidence item.

If no supported detections remain, it returns `detected: false`, an empty
detection list, a null slug, zero confidence, and the generic
“No supported rice pest detected” label.

The `POST /api/identify` route wraps this prediction under `prediction` and
also returns pest information, a persisted identification record, and an
image URL. It saves the uploaded image and inserts a database history row.
The Flutter `IdentifyResult.fromJson` parser reads the nested prediction,
label, slug, confidence, and detection list. The result screen displays the
label, confidence percentage, and each detection's four coordinates as text;
it does not draw bounding-box overlays on the image.

## Existing Test-Image Inference

Direct model inference was run on the existing six-class test image:

`dataset/rice-pests-detection-repaired/test/images/69506_jpg.rf.74c97acc84c2f664b184088259e10e4f.jpg`

Recorded output:

- Detected: `true`
- Class ID/name: `1` / `green-leafhopper`
- Display label: `Green Leafhopper`
- Confidence: `71.89%`
- Bounding box: `[125.99, 57.45, 511.02, 509.61]`

The returned slug was in the supported set, the display label matched the
class mapping, confidence was within 0–100, and the box had four ordered
coordinates within the 640-by-640 source image. This is one inference example
only; it is not an accuracy or performance evaluation.

## Validation Results

- Backend unit tests: passed (2 predictor whitelist tests).
- Backend Python syntax compilation: passed.
- Flutter analysis: passed with no issues.
- Flutter tests: passed (4 tests). The existing registration test emitted
  off-screen tap warnings; no test failed.
- Model load and exact six-class ID/name check: passed.
- Predictor output shape and unsupported-class guards on the test-image
  inference: passed.
- Active source search for IP102/nine-class labels: no matches in runtime
  backend or frontend code. Negative test fixtures are intentionally retained.
- Active model hash remained unchanged.

## Limitations

The HTTP identification route was not invoked because it writes an uploaded
file and a database identification-history record. Therefore the live
database lookup/persistence path and a full authenticated HTTP-to-Flutter
round-trip were not exercised. The route and response shape were verified by
source inspection, and no database records were read or modified.

## Final Status

**PARTIALLY VERIFIED.** The active checkpoint, class mapping, predictor
filtering, one real test-image inference, and frontend response handling were
verified. Full HTTP/database integration remains untested to preserve the
read-only requirement.
