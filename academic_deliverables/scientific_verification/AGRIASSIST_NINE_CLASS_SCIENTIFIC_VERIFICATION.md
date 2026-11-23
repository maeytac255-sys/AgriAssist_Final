# AgriAssist Nine-Class Scientific Verification

## Scope and conclusion

This report reviews the exact nine class labels in `dataset_expansion/cleaned/ip102_9class_yolo/data.yaml` and the available IP102 annotation evidence. It does not modify any project file or claim that image-level species identity has been independently proven.

**Final recommendation: NOT READY FOR EXPERT CLASS-MAPPING APPROVAL**

The IP102 benchmark label names are verified as dataset labels. Several labels have a conventional scientific interpretation, but the local XML/YOLO annotations contain only class strings and bounding boxes. They do not prove the species in each image. Four classes remain especially ambiguous: Rice Leaf Caterpillar, Paddy Stem Maggot, Rice Stemfly, and Grain Spreader Thrips.

## Files inspected

- `dataset_expansion/cleaned/ip102_9class_yolo/data.yaml`
- Cleaned IP102 train, validation, and test image/label folders
- `dataset_expansion/raw/Detection-20261105T141418Z-1-001/Detection/VOC2007/Annotations`
- `dataset_expansion/reports/ip102_9class_cleanup_execution_report.md`
- `dataset_expansion/reports/IP102_YAML_PATH_FIX_AND_VALIDATION_REPORT.md`
- `frontend/lib/data/pest_catalog.dart`
- `database/database.sql`
- `academic_deliverables/dataset_review/AGRIASSIST_TAXONOMIC_REVIEW.md`

## Evidence limitations

The original dataset is identified as IP102 through its official 102-class structure and source materials. The relevant benchmark paper is:

- Wu, X., Zhan, C., Lai, Y.-K., Cheng, M.-M., & Yang, J. (2019). *IP102: A large-scale benchmark dataset for insect pest recognition*. CVPR. https://openaccess.thecvf.com/content_CVPR_2019/html/Wu_IP102_A_Large-Scale_Benchmark_Dataset_for_Insect_Pest_Recognition_CVPR_2019_paper.html

During this review, live requests to GBIF, CABI, and IRRI endpoints were unavailable because of DNS, timeout, or access failures. The report therefore records taxonomic names as **conventional interpretations** where the common name is well established, not as independently live-verified determinations. The exact GBIF query endpoints are included in the matrix so they can be rechecked by an expert.

**Important distinction:** a taxonomic database can support an accepted name for a pest concept; it cannot establish that every IP102 image is correctly labelled or that every specimen is that species.

## Class-by-class verification

### ID 0 — Rice Leaf Caterpillar

- **Scientific identity:** UNRESOLVED. This common name can describe more than one rice-feeding lepidopteran larva and is not sufficient to select one species.
- **Family/order:** UNRESOLVED from the class label.
- **Rice relationship:** The label indicates a caterpillar associated with rice leaves, but the organism and damage syndrome require source documentation or expert review.
- **IP102 label sufficiency:** Insufficient for species-level identification.
- **Dataset count:** 79 train boxes, 23 validation boxes, 26 test boxes; 128 total.
- **Classification:** **UNVERIFIED**.
- **Recommendation:** SCIENTIFIC IDENTITY UNRESOLVED; do not map to Leaf Folder solely by visual similarity.

### ID 1 — Paddy Stem Maggot

- **Scientific identity:** UNRESOLVED. “Paddy stem maggot” is a common-name category, not an unambiguous binomial.
- **Family/order:** UNRESOLVED.
- **Rice relationship:** The name suggests a maggot/fly damaging rice stems, but it does not identify whether it is the same organism called Whorl Maggot or Rice Stemfly.
- **IP102 label sufficiency:** Insufficient for species-level identification.
- **Dataset count:** 14 train, 4 validation, 6 test; 24 total boxes.
- **Classification:** **UNVERIFIED**.
- **Recommendation:** SCIENTIFIC IDENTITY UNRESOLVED; expert specimen or source-label review required.

### ID 2 — Yellow Rice Borer

- **Conventional scientific interpretation:** *Scirpophaga incertulas* (family Crambidae; order Lepidoptera) is the conventional interpretation of Yellow Rice Borer.
- **Rice relationship:** A rice stem-boring larva associated with deadhearts and whiteheads.
- **IP102 label sufficiency:** Supports the dataset concept but does not independently prove specimen identity.
- **Relationship to AgriAssist:** Potentially within the broad existing Stem Borer category. The AgriAssist database describes Stem Borer as *Scirpophaga* spp. / *Chilo* spp., so granularity is inconsistent.
- **Dataset count:** 56 train, 7 validation, 16 test; 79 total boxes.
- **Classification:** **PARTIALLY VERIFIED**.
- **Recommendation:** POSSIBLE RELATIONSHIP — EXPERT APPROVAL REQUIRED. Do not merge until the existing six-class Stem Borer labels are defined taxonomically.

### ID 3 — Rice Gall Midge

- **Conventional scientific interpretation:** *Orseolia oryzae* (family Cecidomyiidae; order Diptera) is the conventional interpretation of rice gall midge.
- **Rice relationship:** A rice-associated gall-forming midge whose injury can produce characteristic silver-shoot/gall symptoms.
- **IP102 label sufficiency:** Supports the benchmark label but does not prove image-level species identity.
- **Relationship to AgriAssist:** No verified direct equivalent among the six existing classes.
- **Dataset count:** 52 train, 12 validation, 13 test; 77 total boxes.
- **Classification:** **PARTIALLY VERIFIED**.
- **Recommendation:** KEEP AS A SEPARATE CLASS.

### ID 4 — Rice Stemfly

- **Scientific identity:** UNRESOLVED. “Rice stemfly” is not sufficiently specific to select one accepted species from the label alone.
- **Family/order:** UNRESOLVED.
- **Rice relationship:** The label indicates a fly associated with rice stems, but it does not establish whether it is a species also called Paddy Stem Maggot.
- **IP102 label sufficiency:** Insufficient for species-level identification.
- **Dataset count:** 14 train, 5 validation, 4 test; 23 total boxes.
- **Classification:** **UNVERIFIED**.
- **Recommendation:** SCIENTIFIC IDENTITY UNRESOLVED; do not merge with Paddy Stem Maggot or Whorl Maggot.

### ID 5 — White-backed Planthopper

- **Conventional scientific interpretation:** *Sogatella furcifera* (family Delphacidae; order Hemiptera).
- **Rice relationship:** A delphacid planthopper pest of rice that feeds on phloem and may contribute to hopper injury.
- **IP102 label sufficiency:** Supports the dataset concept but does not independently prove each specimen.
- **Relationship to AgriAssist:** Related to Brown Planthopper by family and crop, but not the same species.
- **Dataset count:** 45 train, 13 validation, 15 test; 73 total boxes.
- **Classification:** **PARTIALLY VERIFIED**.
- **Recommendation:** KEEP AS A SEPARATE CLASS.

### ID 6 — Small Brown Planthopper

- **Conventional scientific interpretation:** *Laodelphax striatellus* (family Delphacidae; order Hemiptera).
- **Rice relationship:** A delphacid planthopper that can feed on grasses and cereals, including rice in relevant production systems.
- **IP102 label sufficiency:** Supports the dataset concept but does not independently prove each specimen.
- **Relationship to AgriAssist:** Related to Brown Planthopper by family and feeding guild, but not the same species.
- **Dataset count:** 31 train, 6 validation, 11 test; 48 total boxes.
- **Classification:** **PARTIALLY VERIFIED**.
- **Recommendation:** KEEP AS A SEPARATE CLASS.

### ID 7 — Rice Water Weevil

- **Conventional scientific interpretation:** *Lissorhoptrus oryzophilus* (family Curculionidae; order Coleoptera).
- **Rice relationship:** A rice-associated weevil; larval feeding on roots is the principal crop-damage concern in documented production systems.
- **IP102 label sufficiency:** Supports the dataset concept but does not independently prove each specimen.
- **Relationship to AgriAssist:** No verified direct equivalent.
- **Dataset count:** 87 train, 26 validation, 29 test; 142 total boxes.
- **Classification:** **PARTIALLY VERIFIED**.
- **Recommendation:** KEEP AS A SEPARATE CLASS.

### ID 8 — Grain Spreader Thrips

- **Scientific identity:** UNVERIFIED. The common name is not sufficient to identify one accepted species, and no authoritative species mapping was available in the local IP102 materials.
- **Family/order:** Thripidae and Thysanoptera are possible interpretations from the word “thrips,” but they are not accepted here as a verified identification of the dataset class.
- **Rice relationship:** The label indicates a thrips associated with grain/rice, but the specific organism and damage relationship remain unresolved.
- **IP102 label sufficiency:** Insufficient for species-level identification.
- **Dataset count:** 10 train, 6 validation, 4 test; 20 total boxes.
- **Classification:** **UNVERIFIED**.
- **Recommendation:** SCIENTIFIC IDENTITY UNRESOLVED; obtain the official IP102 class glossary or expert identification.

## Special comparisons

### Paddy Stem Maggot vs Whorl Maggot

The names cannot be treated as synonyms. The project database uses *Hydrellia* spp. for Whorl Maggot, while Paddy Stem Maggot has no scientific name in the IP102 materials reviewed. The labels may represent different fly/maggot pests, but the evidence is insufficient to determine whether they overlap. **UNRESOLVED.**

### Rice Stemfly vs Paddy Stem Maggot

Both names suggest a rice-associated fly, but neither label identifies a species. They may be distinct dataset categories or alternative common-name descriptions. **UNRESOLVED; do not merge.**

### Yellow Rice Borer vs Stem Borer

Yellow Rice Borer is conventionally treated as *Scirpophaga incertulas*, while the existing Stem Borer class is broader in the project database and includes *Scirpophaga* spp. / *Chilo* spp. A merge would change the taxonomy from a specific class to a broad group or vice versa. **Expert approval is required.**

### Brown, Small Brown, and White-backed Planthoppers

The conventional interpretations are *Nilaparvata lugens*, *Laodelphax striatellus*, and *Sogatella furcifera*, respectively. They are distinct planthopper species in Delphacidae. **Keep separate.**

## Source register

| Source | Information intended to support | URL | Status |
|---|---|---|---|
| Wu et al. (2019), CVPR | IP102 dataset identity and benchmark context | https://openaccess.thecvf.com/content_CVPR_2019/html/Wu_IP102_A_Large-Scale_Benchmark_Dataset_for_Insect_Pest_Recognition_CVPR_2019_paper.html | Bibliographic/source identity retained from project audit; live fetch unavailable |
| GBIF Species Match API | Accepted-name and higher-taxonomy checks for *Nilaparvata lugens* | https://api.gbif.org/v1/species/match?name=Nilaparvata%20lugens | URL recorded; live DNS unavailable during review |
| GBIF Species Match API | Accepted-name and higher-taxonomy checks for *Sogatella furcifera* | https://api.gbif.org/v1/species/match?name=Sogatella%20furcifera | URL recorded; live DNS unavailable during review |
| GBIF Species Match API | Accepted-name and higher-taxonomy checks for *Laodelphax striatellus* | https://api.gbif.org/v1/species/match?name=Laodelphax%20striatellus | URL recorded; live DNS unavailable during review |
| GBIF Species Match API | Accepted-name and higher-taxonomy checks for *Scirpophaga incertulas* | https://api.gbif.org/v1/species/match?name=Scirpophaga%20incertulas | URL recorded; live DNS unavailable during review |
| GBIF Species Match API | Accepted-name and higher-taxonomy checks for *Orseolia oryzae* | https://api.gbif.org/v1/species/match?name=Orseolia%20oryzae | URL recorded; live DNS unavailable during review |
| GBIF Species Match API | Accepted-name and higher-taxonomy checks for *Lissorhoptrus oryzophilus* | https://api.gbif.org/v1/species/match?name=Lissorhoptrus%20oryzophilus | URL recorded; live DNS unavailable during review |

## Safety verification

- Existing system files modified: No.
- Dataset images, labels, YAML, or VOC annotations modified: No.
- Model weights changed: No.
- Training performed: No.
- Backend, frontend, and database changed: No.
- New files created: the three files in `academic_deliverables/scientific_verification/`.
