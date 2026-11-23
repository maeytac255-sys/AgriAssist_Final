# AgriAssist Unresolved Species and Reference Gaps

## Purpose

This file records unresolved scientific identities instead of converting ambiguous IP102 common names into unsupported species labels.

## Unresolved or only partially supported classes

### Rice Leaf Caterpillar

The label is not a unique species name. Multiple rice-feeding caterpillars can be described this way. No authoritative IP102 glossary or specimen-level evidence was available locally. Do not map it automatically to Leaf Folder.

### Paddy Stem Maggot

The label does not identify a binomial, family, or order. It cannot be treated as a synonym of Whorl Maggot or Rice Stemfly without an authoritative source or expert review.

### Rice Stemfly

The label is also a common-name category. It may overlap with a rice stem maggot/fly concept, but the available annotation does not establish synonymy or species identity.

### Grain Spreader Thrips

The exact organism represented by this label could not be verified from the local IP102 source, YAML, XML annotations, or available authoritative lookups. “Thrips” suggests Thysanoptera as an order-level clue, not a verified species or family assignment.

## Conditional identities requiring confirmation

The following conventional interpretations are plausible and commonly used in agricultural contexts, but this review did not achieve live authoritative database confirmation:

- Yellow Rice Borer — commonly *Scirpophaga incertulas*.
- Rice Gall Midge — commonly *Orseolia oryzae*.
- White-backed Planthopper — commonly *Sogatella furcifera*.
- Small Brown Planthopper — commonly *Laodelphax striatellus*.
- Rice Water Weevil — commonly *Lissorhoptrus oryzophilus*.

These are marked PARTIALLY VERIFIED in the matrix, not VERIFIED, because the dataset labels do not prove specimen identity and the live GBIF/CABI/IRRI lookups were unavailable in this environment.

## Required evidence before approval

1. Obtain the official IP102 class glossary or original source documentation linking each class label to a scientific name.
2. Resolve ambiguous common names with an entomologist or official rice-pest taxonomy source.
3. Confirm accepted names and family/order in GBIF, Catalogue of Life, ITIS, or an equivalent authoritative taxonomic database.
4. Review representative images and original annotations for each class.
5. Document whether the existing AgriAssist Stem Borer and Whorl Maggot categories are broad groups, species labels, or project-specific visual classes.
6. Do not merge or relabel any class until those steps are complete.

## Reference access note

The following exact lookup endpoints were recorded for later verification:

- IP102 paper: https://openaccess.thecvf.com/content_CVPR_2019/html/Wu_IP102_A_Large-Scale_Benchmark_Dataset_for_Insect_Pest_Recognition_CVPR_2019_paper.html
- GBIF *Scirpophaga incertulas*: https://api.gbif.org/v1/species/match?name=Scirpophaga%20incertulas
- GBIF *Orseolia oryzae*: https://api.gbif.org/v1/species/match?name=Orseolia%20oryzae
- GBIF *Sogatella furcifera*: https://api.gbif.org/v1/species/match?name=Sogatella%20furcifera
- GBIF *Laodelphax striatellus*: https://api.gbif.org/v1/species/match?name=Laodelphax%20striatellus
- GBIF *Lissorhoptrus oryzophilus*: https://api.gbif.org/v1/species/match?name=Lissorhoptrus%20oryzophilus

GBIF requests could not be resolved from the current environment during this audit. No claim of live database confirmation is made.

## Final status

**NEEDS TAXONOMIC REVIEW**

The nine-class dataset is structurally usable, but its class labels are not sufficient by themselves to approve a scientifically consistent integrated taxonomy.
