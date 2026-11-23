# Phase 11 Controlled Conversion Report
## 1. Source and destination paths
- Source dataset root: `C:\xampp_new\htdocs\AgriAssist_Final\dataset`
- Destination dataset root: `C:\xampp_new\htdocs\AgriAssist_Final\dataset\rice-pests-detection-repaired`
- Report path: `C:\xampp_new\htdocs\AgriAssist_Final\reports\phase_11\PHASE_11_CONTROLLED_CONVERSION_REPORT.md`

## 2. Ultralytics and Python versions
- Python: `3.13.7 (tags/v3.13.7:bcee1c3, Aug 14 2025, 14:15:11) [MSC v.1944 64 bit (AMD64)]`
- Ultralytics: `8.4.190`
- Loader validation: `{'train': 'C:\\xampp_new\\htdocs\\AgriAssist_Final\\dataset\\rice-pests-detection-repaired\\train\\images', 'val': 'C:\\xampp_new\\htdocs\\AgriAssist_Final\\dataset\\rice-pests-detection-repaired\\valid\\images', 'test': 'C:\\xampp_new\\htdocs\\AgriAssist_Final\\dataset\\rice-pests-detection-repaired\\test\\images', 'nc': 6, 'names': {0: 'brown-planthopper', 1: 'green-leafhopper', 2: 'leaf-folder', 3: 'rice-bug', 4: 'stem-borer', 5: 'whorl-maggot'}, 'yaml_file': 'C:\\xampp_new\\htdocs\\AgriAssist_Final\\dataset\\rice-pests-detection-repaired\\data.yaml', 'channels': 3, 'path': WindowsPath('C:/xampp_new/htdocs/AgriAssist_Final/dataset/rice-pests-detection-repaired')}`

## 3. Original dataset counts
- Train images: 4830
- Valid images: 602
- Test images: 608
- Total images: 6040
- Total labels: 6040
- Detection-only files: 5301
- Polygon-only files: 661
- Mixed-format files: 61
- Empty files: 17
- Detection rows: 9367
- Polygon rows: 935
- Polygon rows inside mixed-format files: 81

## 4. Derived dataset copy and conversion
- Copied images: 6040
- Copied labels: 6040
- Mixed-format files normalized: 61
- Polygon rows converted from mixed-format files: 81
- Polygon-only files retained unchanged: 661
- Empty files retained: 17

## 5. Validation
- Detection rows in repaired copy: 9448
- Polygon rows retained in repaired copy: 854
- Train images: 4830
- Val images: 602
- Test images: 608
- Train labels: 4830
- Val labels: 602
- Test labels: 608

## 6. Source integrity and hash verification
- Original source files unchanged: True

## 7. Errors, warnings, and notes
- No validation errors were encountered.

## 8. Final readiness status
- READY FOR SIX-CLASS TRAINING
