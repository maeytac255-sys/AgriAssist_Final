# AgriAssist Taxonomic and Nine-Class Mapping Review

## Scope and status

This is a read-only review of the original AgriAssist six-class YOLO dataset and the cleaned IP102 nine-class YOLO dataset. No dataset, annotation, configuration, model, source code, or database file was changed.

**Overall conclusion: NEEDS TAXONOMIC REVIEW**

The file-level mappings and counts are verified. Several IP102 common names are broader or ambiguous labels, and the available annotations contain class names and boxes but not authoritative species determinations. Therefore, no classes are approved for merging based on names alone.

## Files inspected

- `dataset/rice-pests/data.yaml`
- `dataset/train/images`, `dataset/train/labels`
- `dataset/valid/images`, `dataset/valid/labels`
- `dataset/test/images`, `dataset/test/labels`
- `dataset_expansion/cleaned/ip102_9class_yolo/data.yaml`
- Cleaned IP102 train, valid, and test image/label folders
- `dataset_expansion/raw/Detection-20261105T141418Z-1-001/Detection/VOC2007/JPEGImages`
- IP102 VOC annotations and split lists
- `dataset_expansion/reports/ip102_9class_cleanup_execution_report.md`
- `dataset_expansion/reports/ip102_9class_final_review.md`
- `dataset_expansion/reports/ip102_9class_duplicate_cleanup_plan.md`
- `backend/ml/predictor.py`, `backend/ml/weights/best.pt`, `backend/ml/train.py`
- `frontend/lib/data/pest_catalog.dart`
- `database/database.sql`

## Dataset verification

### Original AgriAssist dataset

Configuration: `dataset/rice-pests/data.yaml`; its `path: ../` resolves to the project `dataset/` root.

| Split | Images | Labels | Boxes |
|---|---:|---:|---:|
| Train | 4,830 | 4,830 | 8,183 |
| Validation | 602 | 602 | 1,091 |
| Test | 608 | 608 | 1,028 |
| **Total** | **6,040** | **6,040** | **10,302** |

IDs are:

0 Brown Planthopper; 1 Green Leafhopper; 2 Leaf Folder; 3 Rice Bug; 4 Stem Borer; 5 Whorl Maggot.

### Cleaned IP102 dataset

Configuration: `dataset_expansion/cleaned/ip102_9class_yolo/data.yaml`.

| Split | Images | Labels | Boxes |
|---|---:|---:|---:|
| Train | 377 | 377 | 388 |
| Validation | 97 | 97 | 102 |
| Test | 120 | 120 | 124 |
| **Total** | **594** | **594** | **614** |

All image-label pairs match. All class IDs are 0–8 and the nine classes occur in all three splits.

## Taxonomic pair review

### Brown Planthopper vs Small Brown Planthopper

- Brown Planthopper is conventionally *Nilaparvata lugens* (family Delphacidae).
- Small Brown Planthopper is conventionally *Laodelphax striatellus* (family Delphacidae).
- These are different species in the same family, not a broad class and its spelling variant.
- **Recommendation: KEEP SEPARATE.**
- Merging would erase species-level identity and could create conflicting labels for visually similar planthoppers.
- The annotations contain only the IP102 class label and bounding box; they do not provide specimen-level taxonomic confirmation. Exact species identity is therefore **UNVERIFIED FROM THE IMAGES/ANNOTATIONS ALONE**.

### Brown Planthopper vs White-backed Planthopper

- Brown Planthopper is conventionally *Nilaparvata lugens*.
- White-backed Planthopper is conventionally *Sogatella furcifera*.
- These are different Delphacidae species and established rice-pest categories.
- **Recommendation: KEEP SEPARATE.**
- Merging would collapse distinct species with different identification and management implications.
- Annotation evidence verifies the dataset label, not the biological identity of each specimen; expert confirmation remains appropriate for an integrated taxonomy.

### Stem Borer vs Yellow Rice Borer

- “Stem Borer” in the AgriAssist dataset is a broad/common-name category. Its database description explicitly spans *Scirpophaga* spp. / *Chilo* spp.
- Yellow Rice Borer is conventionally *Scirpophaga incertulas*.
- Yellow Rice Borer is therefore potentially within the broad biological scope of “Stem Borer,” but it is also a more specific named category. The existing six-class labels do not establish which stem-borer species each image represents.
- **Recommendation: POSSIBLE MERGE — REQUIRES EXPERT APPROVAL**, and only after reviewing the six-class annotations and defining whether “Stem Borer” is intended as a genus/species group or a visual category.
- Premature merging risks duplicate conceptual labels, inconsistent granularity, and contradictory training targets.

### Whorl Maggot vs Paddy Stem Maggot

- Whorl Maggot is associated in the project database with *Hydrellia* spp.; the exact species is not established by the dataset.
- “Paddy Stem Maggot” is an ambiguous common name. It may refer to a rice stem-fly/maggot pest, but the available IP102 label does not provide a scientific name.
- The names indicate different damage locations, but common names alone do not prove different species or a synonym relationship.
- **Recommendation: REQUIRES TAXONOMIC VERIFICATION.**
- Do not merge until an entomologist or authoritative source identifies the organism represented by the IP102 class and confirms whether it is distinct from the AgriAssist Whorl Maggot category.

## Nine-class taxonomic review

Counts are bounding boxes recalculated from the cleaned labels.

| ID | IP102 class | Train | Valid | Test | Total | Scientific name / family status | Existing-class relationship | Recommendation |
|---:|---|---:|---:|---:|---:|---|---|---|
| 0 | Rice Leaf Caterpillar | 79 | 23 | 26 | 128 | Exact species and family not established by the label; common name is ambiguous | No direct equivalent established | REQUIRES FURTHER VERIFICATION |
| 1 | Paddy Stem Maggot | 14 | 4 | 6 | 24 | Exact species and family not established | Potentially related to Whorl Maggot, but not proven | REQUIRES FURTHER VERIFICATION |
| 2 | Yellow Rice Borer | 56 | 7 | 16 | 79 | Commonly *Scirpophaga incertulas*, Crambidae; image-level identity unverified | Potentially narrower than Stem Borer | POSSIBLE MERGE REQUIRING APPROVAL |
| 3 | Rice Gall Midge | 52 | 12 | 13 | 77 | Commonly *Orseolia oryzae*, Cecidomyiidae; image-level identity unverified | No direct equivalent | KEEP SEPARATE |
| 4 | Rice Stemfly | 14 | 5 | 4 | 23 | Exact species not established; common name is ambiguous | Possibly related to Paddy Stem Maggot | REQUIRES FURTHER VERIFICATION |
| 5 | White-backed Planthopper | 45 | 13 | 15 | 73 | Commonly *Sogatella furcifera*, Delphacidae; image-level identity unverified | Related to Brown Planthopper but different species | KEEP SEPARATE |
| 6 | Small Brown Planthopper | 31 | 6 | 11 | 48 | Commonly *Laodelphax striatellus*, Delphacidae; image-level identity unverified | Related to Brown Planthopper but different species | KEEP SEPARATE |
| 7 | Rice Water Weevil | 87 | 26 | 29 | 142 | Commonly *Lissorhoptrus oryzophilus*, Curculionidae; image-level identity unverified | No direct equivalent | KEEP SEPARATE |
| 8 | Grain Spreader Thrips | 10 | 6 | 4 | 20 | Exact species and family not established by the label | No direct equivalent | REQUIRES FURTHER VERIFICATION |

Low-count classes require particular caution: Grain Spreader Thrips (20 images), Rice Stemfly (23), and Paddy Stem Maggot (24). Valid boxes do not establish that these classes have sufficient diversity for reliable detection or evaluation.

## Near-duplicate review status

The prior IP102 reports document 34 perceptual candidate groups within the converted IP102 dataset. The cleanup report states that the 33 approved groups were reduced to one representative and Group 19 was excluded. The current cleaned dataset has 594 images and no known remaining within-IP102 candidate groups according to that report.

The earlier broad cross-dataset screen reported approximately 153–154 perceptual candidates between the six-class dataset and cleaned IP102 images. No candidate-pair file containing all pairs was found in the repository. The available reports do not provide enough evidence to classify every pair as identical, near-duplicate, similar-but-distinct, or uncertain. Therefore:

- Exact SHA-256 overlap between the two datasets: **none detected in the preceding audit**.
- Complete manual review of the 153–154 cross-dataset candidates: **NOT COMPLETED**.
- New deletion, quarantine, or reassignment: **not performed**.

## Integration and combination risks

The active model remains six-class at `backend/ml/weights/best.pt`. The backend predictor, Flutter pest catalog, and PostgreSQL seed records contain the six-class implementation only. The cleaned IP102 YAML is a separate staging configuration and is not referenced by the active predictor.

Combining the datasets now would risk:

1. Confusing different class granularities, especially broad Stem Borer versus specific Yellow Rice Borer.
2. Collapsing distinct planthopper species.
3. Assigning an IP102 class to an existing class without verified specimen identity.
4. Introducing unresolved cross-dataset near duplicates.
5. Producing a dataset whose class IDs, model names, pest catalog, and database records disagree.

## References and evidence

1. Wu, X., Zhan, C., Lai, Y.-K., Cheng, M.-M., & Yang, J. (2019). *IP102: A large-scale benchmark dataset for insect pest recognition*. Proceedings of the IEEE/CVF Conference on Computer Vision and Pattern Recognition. https://openaccess.thecvf.com/content_CVPR_2019/html/Wu_IP102_A_Large-Scale_Benchmark_Dataset_for_Insect_Pest_Recognition_CVPR_2019_paper.html  
   Used for the IP102 dataset identity and benchmark context.
2. International Rice Research Institute (IRRI). *Rice Knowledge Bank: Rice pests and diseases*. https://knowledgebank.irri.org/  
   Authoritative agricultural reference portal for rice-pest common names and management context. Exact page-level taxonomic confirmation should be performed before publication.
3. Integrated Taxonomic Information System (ITIS). *Integrated Taxonomic Information System*. https://www.itis.gov/  
   Recommended authority for validating accepted scientific names and family placement.
4. CABI. *Crop Protection Compendium*. https://www.cabi.org/cpc/  
   Recommended agricultural reference for species identity, host range, and pest terminology.

The local annotations and project database support the class strings and some broad names, but they do not themselves prove the scientific identity of every image. Scientific names marked “commonly” above must be confirmed against the cited authorities before formal taxonomy approval.

## Final conclusion

**NEEDS TAXONOMIC REVIEW**

The file mappings and counts are verified, but expert confirmation is still required for ambiguous common names, broad-versus-specific categories, and the unresolved cross-dataset perceptual candidates. No combined class mapping or new integrated IDs should be approved yet.
