# Official IP102 Class Glossary Review

## Result

**VERIFIED:** The nine staging labels are the official IP102 class labels at glossary positions 2, 3, 5–11, and 13, using the official 1-based `classes.txt` numbering.

**NOT VERIFIED:** The official glossary does not map those common labels to scientific names. It is not safe to treat the glossary alone as species-level evidence.

## Official source

- Repository: **IP102**, `xpwu95/IP102`
  - https://github.com/xpwu95/IP102
- README:
  - https://github.com/xpwu95/IP102/blob/master/README.md
- Official glossary:
  - https://github.com/xpwu95/IP102/blob/master/classes.txt
  - Raw file: https://raw.githubusercontent.com/xpwu95/IP102/master/classes.txt
- Dataset paper:
  - Wu, X., Zhan, C., Lai, Y.-K., Cheng, M.-M., & Yang, J. (2019). *IP102: A Large-Scale Benchmark Dataset for Insect Pest Recognition*. CVPR, 8787–8796.
  - https://openaccess.thecvf.com/content_CVPR_2019/html/Wu_IP102_A_Large-Scale_Benchmark_Dataset_for_Insect_Pest_Recognition_CVPR_2019_paper.html

The README states that IP102 contains more than 75,000 images in 102 categories and that approximately 19,000 images have detection bounding boxes. It identifies `classes.txt` as the index and name list for classification subclasses.

## Exact glossary correspondence

| Cleaned ID | Cleaned data.yaml label | Official glossary position | Official glossary text | Glossary result |
|---:|---|---:|---|---|
| 0 | Rice Leaf Caterpillar | 2 | `rice leaf caterpillar` | Exact label concept; common name only |
| 1 | Paddy Stem Maggot | 3 | `paddy stem maggot` | Exact label concept; common name only |
| 2 | Yellow Rice Borer | 5 | `yellow rice borer` | Exact label concept; common name only |
| 3 | Rice Gall Midge | 6 | `rice gall midge` | Exact label concept; common name only |
| 4 | Rice Stemfly | 7 | `Rice Stemfly` | Exact label concept; common name only |
| 5 | White-backed Planthopper | 9 | `white backed plant hopper` | Spacing/hyphen normalization only |
| 6 | Small Brown Planthopper | 10 | `small brown plant hopper` | Spacing/hyphen normalization only |
| 7 | Rice Water Weevil | 11 | `rice water weevil` | Exact label concept; common name only |
| 8 | Grain Spreader Thrips | 13 | `grain spreader thrips` | Exact label concept; common name only |

The glossary also lists `rice leaf roller` at position 1, `Asiatic rice borer` at position 4, and `rice leafhopper` at position 12. Those are not among the nine cleaned classes.

## What the official source does and does not establish

The glossary establishes:

1. The authoritative IP102 common-label spelling and ordering.
2. The 1-based glossary position corresponding to each label.
3. That these are benchmark categories, not necessarily scientific taxon names.

The glossary does **not** establish:

1. An accepted binomial for every label.
2. That every image was independently confirmed by an entomologist.
3. That similarly named labels are synonyms.
4. That a broad common label has one species across all images.

## Ambiguous labels

- **Rice Leaf Caterpillar:** GBIF has an accepted species *Naranga aenescens* and Catalogue of Life vernacular data includes “Rice green caterpillar,” but this is not an exact proof that IP102’s label means that species.
- **Paddy Stem Maggot:** *Chlorops oryzae* is a plausible rice stem-maggot interpretation, but the official glossary does not state that mapping.
- **Rice Stemfly:** *Atherigona oryzae* is a plausible interpretation, but the glossary does not establish it.
- **Grain Spreader Thrips:** *Stenchaetothrips biformis* is a plausible rice-thrips interpretation, but no authoritative source reviewed here equates that exact species with the IP102 label.

These remain **UNRESOLVED at dataset-species level**.

## Conclusion

The cleaned nine-class mapping to the official IP102 glossary is **VERIFIED**. The mapping from four common labels to exact species is **UNRESOLVED**, and the other conventional species mappings are supported as taxonomic interpretations but not proven for every image.
