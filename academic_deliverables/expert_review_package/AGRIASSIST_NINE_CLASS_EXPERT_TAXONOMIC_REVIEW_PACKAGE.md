# AgriAssist Nine-Class Expert Taxonomic Review Package
## Purpose

This package requests expert validation before any model training, dataset merging, or application integration. It is based on the isolated cleaned IP102 staging dataset and does not change the active six-class AgriAssist system.
## Dataset statistics

| Dataset | Images | Labels | Boxes | Train | Validation | Test | Status |
|---|---:|---:|---:|---:|---:|---:|---|
| Original AgriAssist | 6,040 | 6,040 | 10,302 | 4,830 | 602 | 608 | Active six-class system |
| Cleaned IP102 staging | 594 | 594 | 614 | 377 | 97 | 120 | Separate; not integrated |
## Nine-class evidence and expert questions

The table uses exact IDs from `dataset_expansion/cleaned/ip102_9class_yolo/data.yaml`. Candidate names are not treated as proven specimen identities.

| ID | IP102 class | Candidate scientific name | Status | Boxes (train/valid/test/total) | Expert question |
|---:|---|---|---|---:|---|
| 0 | Rice Leaf Caterpillar | *Naranga aenescens* | UNRESOLVED | 1 / 1 / 1 / 3 | Does the label correspond to Naranga aenescens or another rice-feeding caterpillar? |
| 1 | Paddy Stem Maggot | *Chlorops oryzae* | UNRESOLVED | 1 / 1 / 1 / 3 | Does the label correspond to Chlorops oryzae, and is it distinct from Rice Stemfly and Whorl Maggot? |
| 2 | Yellow Rice Borer | *Scirpophaga incertulas* | PARTIALLY VERIFIED | 1 / 1 / 1 / 3 | Confirm Scirpophaga incertulas and decide whether it remains species-level or maps to broad Stem Borer. |
| 3 | Rice Gall Midge | *Orseolia oryzae* | PARTIALLY VERIFIED | 1 / 1 / 1 / 3 | Confirm Orseolia oryzae and the characteristic rice gall-midge injury. |
| 4 | Rice Stemfly | *Atherigona oryzae* | UNRESOLVED | 1 / 1 / 1 / 3 | Does the label correspond to Atherigona oryzae, and is it distinct from Paddy Stem Maggot? |
| 5 | White-backed Planthopper | *Sogatella furcifera* | STRONGLY SUPPORTED | 1 / 1 / 1 / 3 | Confirm Sogatella furcifera and maintain separation from other planthoppers. |
| 6 | Small Brown Planthopper | *Laodelphax striatellus* | PARTIALLY VERIFIED | 1 / 1 / 1 / 3 | Confirm Laodelphax striatellus and maintain separation from Brown and White-backed Planthoppers. |
| 7 | Rice Water Weevil | *Lissorhoptrus oryzophilus* | STRONGLY SUPPORTED | 1 / 1 / 1 / 3 | Confirm Lissorhoptrus oryzophilus and the rice-water-weevil relationship. |
| 8 | Grain Spreader Thrips | *Stenchaetothrips biformis* | UNRESOLVED | 1 / 1 / 1 / 3 | Identify the organism represented by Grain Spreader Thrips; assess whether Stenchaetothrips biformis is valid. |

## Representative image evidence

Each class below has one representative image selected from each available split. Red rectangles in the DOCX evidence panels show the corresponding YOLO boxes. The source images and labels remain untouched.
### ID 0 ? Rice Leaf Caterpillar
- **train**: `IP001000012.jpg`; label file `IP001000012.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\train\IP001000012.jpg`
- **valid**: `IP001000005.jpg`; label file `IP001000005.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\valid\IP001000005.jpg`
- **test**: `IP001000015.jpg`; label file `IP001000015.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\test\IP001000015.jpg`
### ID 1 ? Paddy Stem Maggot
- **train**: `IP002000015.jpg`; label file `IP002000015.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\train\IP002000015.jpg`
- **valid**: `IP002000013.jpg`; label file `IP002000013.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\valid\IP002000013.jpg`
- **test**: `IP002000003.jpg`; label file `IP002000003.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\test\IP002000003.jpg`
### ID 2 ? Yellow Rice Borer
- **train**: `IP004000039.jpg`; label file `IP004000039.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\train\IP004000039.jpg`
- **valid**: `IP004000117.jpg`; label file `IP004000117.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\valid\IP004000117.jpg`
- **test**: `IP004000001.jpg`; label file `IP004000001.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\test\IP004000001.jpg`
### ID 3 ? Rice Gall Midge
- **train**: `IP005000007.jpg`; label file `IP005000007.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\train\IP005000007.jpg`
- **valid**: `IP005000055.jpg`; label file `IP005000055.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\valid\IP005000055.jpg`
- **test**: `IP005000006.jpg`; label file `IP005000006.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\test\IP005000006.jpg`
### ID 4 ? Rice Stemfly
- **train**: `IP006000035.jpg`; label file `IP006000035.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\train\IP006000035.jpg`
- **valid**: `IP006000009.jpg`; label file `IP006000009.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\valid\IP006000009.jpg`
- **test**: `IP006000192.jpg`; label file `IP006000192.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\test\IP006000192.jpg`
### ID 5 ? White-backed Planthopper
- **train**: `IP008000033.jpg`; label file `IP008000033.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\train\IP008000033.jpg`
- **valid**: `IP008000047.jpg`; label file `IP008000047.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\valid\IP008000047.jpg`
- **test**: `IP008000023.jpg`; label file `IP008000023.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\test\IP008000023.jpg`
### ID 6 ? Small Brown Planthopper
- **train**: `IP009000000.jpg`; label file `IP009000000.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\train\IP009000000.jpg`
- **valid**: `IP009000033.jpg`; label file `IP009000033.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\valid\IP009000033.jpg`
- **test**: `IP009000009.jpg`; label file `IP009000009.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\test\IP009000009.jpg`
### ID 7 ? Rice Water Weevil
- **train**: `IP010000027.jpg`; label file `IP010000027.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\train\IP010000027.jpg`
- **valid**: `IP010000017.jpg`; label file `IP010000017.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\valid\IP010000017.jpg`
- **test**: `IP010000031.jpg`; label file `IP010000031.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\test\IP010000031.jpg`
### ID 8 ? Grain Spreader Thrips
- **train**: `IP012000008.jpg`; label file `IP012000008.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\train\IP012000008.jpg`
- **valid**: `IP012000006.jpg`; label file `IP012000006.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\valid\IP012000006.jpg`
- **test**: `IP012000010.jpg`; label file `IP012000010.txt`; 1 box(es). Source: `C:\xampp_new\htdocs\AgriAssist_Final\dataset_expansion\cleaned\ip102_9class_yolo\images\test\IP012000010.jpg`

## Expert validation checklist

- [ ] Verify the scientific identity of each class.
- [ ] Confirm accepted name, family, and order where possible.
- [ ] Review each representative image and YOLO box.
- [ ] Determine whether the image actually shows the claimed pest.
- [ ] Resolve Rice Leaf Caterpillar, Paddy Stem Maggot, Rice Stemfly, and Grain Spreader Thrips.
- [ ] Decide whether Yellow Rice Borer is a separate class or part of broad Stem Borer.
- [ ] Confirm that Brown, White-backed, and Small Brown Planthoppers remain separate.
- [ ] Identify any annotation corrections required.
- [ ] Cite authoritative agricultural or taxonomic sources.
## References

1. Wu, X., Zhan, C., Lai, Y.-K., Cheng, M.-M., & Yang, J. (2019). *IP102: A Large-Scale Benchmark Dataset for Insect Pest Recognition*. CVPR. https://openaccess.thecvf.com/content_CVPR_2019/html/Wu_IP102_A_Large-Scale_Benchmark_Dataset_for_Insect_Pest_Recognition_CVPR_2019_paper.html
2. IP102 official repository and glossary: https://github.com/xpwu95/IP102 and https://raw.githubusercontent.com/xpwu95/IP102/master/classes.txt
3. GBIF Species Match API records for candidate names: https://api.gbif.org/v1/species/match
4. Catalogue of Life vernacular records accessed through GBIF for White-backed Planthopper and Rice Water Weevil.
## Expert decision record

**Expert name:** ______________________________

**Position / specialization:** ______________________________

**Institution:** ______________________________

**Date:** ______________________________

**Overall recommendation:**

- [ ] Approved as currently mapped
- [ ] Approved with corrections
- [ ] Additional taxonomic verification required
- [ ] Not recommended for integration

**Required corrections/comments:**

__________________________________________________________________

__________________________________________________________________

**Expert signature:** ______________________________
## Protection statement

No existing system files, datasets, annotations, YAML files, model weights, training scripts, backend, frontend, PostgreSQL files, or application configurations were modified. No training or integration was performed.
