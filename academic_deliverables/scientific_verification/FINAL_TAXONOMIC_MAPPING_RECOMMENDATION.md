# Final Taxonomic Mapping Recommendation

## Decision

**NEEDS TAXONOMIC REVIEW — DO NOT MERGE OR INTEGRATE**

The official IP102 label-to-glossary mapping is verified. No new integrated IDs are assigned. The following recommendations apply only to future expert review and must not be used to rewrite current annotations.

## Recommendations

| IP102 ID | Class | Scientific interpretation | Recommendation |
|---:|---|---|---|
| 0 | Rice Leaf Caterpillar | Candidate *Naranga aenescens*, not proven | SCIENTIFIC IDENTITY UNRESOLVED |
| 1 | Paddy Stem Maggot | Candidate *Chlorops oryzae*, not proven | SCIENTIFIC IDENTITY UNRESOLVED |
| 2 | Yellow Rice Borer | *Scirpophaga incertulas* conventionally supported | POSSIBLE RELATIONSHIP — EXPERT APPROVAL REQUIRED with Stem Borer |
| 3 | Rice Gall Midge | *Orseolia oryzae* conventionally supported | KEEP AS A SEPARATE CLASS |
| 4 | Rice Stemfly | Candidate *Atherigona oryzae*, not proven | SCIENTIFIC IDENTITY UNRESOLVED |
| 5 | White-backed Planthopper | *Sogatella furcifera* strongly supported | KEEP AS A SEPARATE CLASS |
| 6 | Small Brown Planthopper | *Laodelphax striatellus* conventionally supported | KEEP AS A SEPARATE CLASS |
| 7 | Rice Water Weevil | *Lissorhoptrus oryzophilus* strongly supported | KEEP AS A SEPARATE CLASS |
| 8 | Grain Spreader Thrips | Candidate *Stenchaetothrips biformis*, not proven | SCIENTIFIC IDENTITY UNRESOLVED |

## Key mapping issues

### Yellow Rice Borer and Stem Borer

Yellow Rice Borer is conventionally a specific species, *Scirpophaga incertulas*. The existing AgriAssist Stem Borer category is broader in its database description and includes *Scirpophaga* spp. / *Chilo* spp. A future mapping decision must choose one taxonomy:

1. Species-level classes, with the six-class Stem Borer images re-annotated or verified; or
2. Broad stem-borer group classes, with Yellow Rice Borer explicitly grouped under that policy.

Neither policy should be applied without reviewing the original six-class imagery and annotation intent.

### Paddy Stem Maggot, Rice Stemfly, and Whorl Maggot

These labels cannot be treated as synonyms. The IP102 glossary supplies common labels only. The project’s Whorl Maggot scientific entry (*Hydrellia* spp.) does not establish the identities of the two IP102 labels. Keep them separate until an authoritative source or entomologist resolves them.

### Three planthoppers

Brown Planthopper, White-backed Planthopper, and Small Brown Planthopper are distinct Delphacidae species under their conventional interpretations. They should remain separate detection classes.

## Existing matrix preservation

The original file remains unchanged:

- `academic_deliverables/scientific_verification/AGRIASSIST_TAXONOMIC_REFERENCE_MATRIX.csv`

A separate corrected copy was created:

- `academic_deliverables/scientific_verification/AGRIASSIST_TAXONOMIC_REFERENCE_MATRIX_CORRECTED.csv`

The corrected copy changes only the Grain Spreader Thrips row from an incorrectly implied `Thysanoptera` order to `UNRESOLVED`, while recording *Stenchaetothrips biformis* as an explicitly unproven candidate in the scientific-name field and notes.

## Required expert approval evidence

Before any integration:

1. Obtain the official IP102 source glossary or annotation documentation linking ambiguous labels to species.
2. Have an entomologist review representative images for IDs 0, 1, 4, and 8.
3. Define the existing AgriAssist Stem Borer taxonomy.
4. Resolve whether Paddy Stem Maggot and Rice Stemfly are distinct from Whorl Maggot.
5. Review cross-dataset near-duplicate candidates.
6. Only then approve a mapping and separately train/evaluate a model.

## Safety confirmation

- Existing application modified: No.
- Existing datasets or annotations modified: No.
- YAML/configuration modified: No.
- Model weights changed: No.
- Training performed: No.
- Backend, frontend, or PostgreSQL changed: No.
- Existing reference matrix overwritten: No.
- New reports created: the three requested reports plus a corrected matrix copy only.
