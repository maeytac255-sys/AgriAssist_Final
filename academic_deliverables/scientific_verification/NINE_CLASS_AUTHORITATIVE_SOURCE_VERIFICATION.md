# Nine-Class Authoritative Source Verification

## Scope

This report verifies accepted taxonomic records and agricultural interpretations for the nine official IP102 labels. It distinguishes:

- **Accepted-name verification:** a taxonomic service recognizes the scientific name.
- **Label interpretation:** a scientific name is a plausible interpretation of a common label.
- **Dataset specimen identity:** whether every IP102 image is proven to contain that species.

The third item is not established by the IP102 glossary or the local XML/YOLO annotations.

## Source results

### ID 0 — Rice Leaf Caterpillar

- Official label: IP102 `classes.txt` position 2.
- Candidate: *Naranga aenescens*.
- GBIF accepted record: https://api.gbif.org/v1/species/match?name=Naranga%20aenescens
- GBIF result: accepted species, Noctuidae, Lepidoptera.
- Catalogue of Life vernacular endpoint: https://api.gbif.org/v1/species/1772271/vernacularNames
- Verification: **UNRESOLVED**. The candidate is not an exact synonym for “Rice Leaf Caterpillar,” and the glossary supplies no species mapping.
- Rice relationship: rice-feeding caterpillar interpretation remains unconfirmed.

### ID 1 — Paddy Stem Maggot

- Official label: IP102 `classes.txt` position 3.
- Candidate: *Chlorops oryzae*.
- GBIF accepted record: https://api.gbif.org/v1/species/match?name=Chlorops%20oryzae
- GBIF result: accepted species, Chloropidae, Diptera.
- Verification: **UNRESOLVED**. The GBIF record confirms the candidate name, not that IP102’s common label denotes it.
- Relationship to Whorl Maggot/Rice Stemfly: not established.

### ID 2 — Yellow Rice Borer

- Official label: position 5.
- Accepted name: *Scirpophaga incertulas*.
- GBIF record: https://api.gbif.org/v1/species/match?name=Scirpophaga%20incertulas
- Result: accepted species, Crambidae, Lepidoptera.
- Verification: **PARTIALLY VERIFIED**. The common-name interpretation is strong, but the label alone does not prove each specimen.
- Rice relationship: rice stem borer associated with stem injury, deadhearts, and whiteheads.
- Existing Stem Borer relationship: potentially a specific species inside the broader project category, which also mentions *Chilo* spp.; expert taxonomy approval is required before merging.

### ID 3 — Rice Gall Midge

- Official label: position 6.
- Accepted name: *Orseolia oryzae*.
- GBIF record: https://api.gbif.org/v1/species/match?name=Orseolia%20oryzae
- Result: accepted species, Cecidomyiidae, Diptera.
- Verification: **PARTIALLY VERIFIED**. The conventional rice-pest interpretation is supported, but image-level identity is not proven.
- Rice relationship: gall-forming rice pest commonly associated with silver-shoot/gall symptoms.

### ID 4 — Rice Stemfly

- Official label: position 7.
- Candidate: *Atherigona oryzae*.
- GBIF accepted record: https://api.gbif.org/v1/species/match?name=Atherigona%20oryzae
- GBIF result: accepted species, Muscidae, Diptera.
- Verification: **UNRESOLVED**. The candidate is not established as the IP102 label’s intended species.
- Relationship to Paddy Stem Maggot: unresolved; do not merge.

### ID 5 — White-backed Planthopper

- Official label: position 9.
- Accepted name: *Sogatella furcifera*.
- GBIF record: https://api.gbif.org/v1/species/match?name=Sogatella%20furcifera
- GBIF result: accepted species, Delphacidae, Hemiptera.
- Catalogue of Life vernacular evidence through GBIF: https://api.gbif.org/v1/species/4777382/vernacularNames
- Result includes “White-backed Planthopper.”
- Verification: **PARTIALLY VERIFIED / STRONGLY SUPPORTED**. The common-name-to-species link is strong, but dataset specimen identity remains unproven.
- Relationship to Brown Planthopper: distinct species; keep separate.

### ID 6 — Small Brown Planthopper

- Official label: position 10.
- Accepted name: *Laodelphax striatellus*.
- GBIF record: https://api.gbif.org/v1/species/match?name=Laodelphax%20striatellus
- GBIF result: accepted species, Delphacidae, Hemiptera.
- Verification: **PARTIALLY VERIFIED**. The conventional interpretation is supported; the IP102 label does not prove every specimen.
- Relationship to Brown Planthopper: distinct Delphacidae species; keep separate.

### ID 7 — Rice Water Weevil

- Official label: position 11.
- Accepted name: *Lissorhoptrus oryzophilus*.
- GBIF record: https://api.gbif.org/v1/species/match?name=Lissorhoptrus%20oryzophilus
- GBIF result: accepted species, Brachyceridae, Coleoptera.
- Catalogue of Life vernacular evidence through GBIF: https://api.gbif.org/v1/species/4290694/vernacularNames
- Result includes “Rice water weevil.”
- Verification: **PARTIALLY VERIFIED / STRONGLY SUPPORTED**.
- Rice relationship: rice-associated weevil; larval root feeding is the principal crop concern in documented systems.

### ID 8 — Grain Spreader Thrips

- Official label: position 13.
- Candidate: *Stenchaetothrips biformis*.
- GBIF accepted record: https://api.gbif.org/v1/species/match?name=Stenchaetothrips%20biformis
- GBIF result: accepted species, Thripidae, Thysanoptera.
- Verification: **UNRESOLVED**. GBIF accepts the candidate species, but its vernacular data does not establish “Grain Spreader Thrips” as a synonym, and the IP102 glossary contains no binomial.
- Rice relationship: rice-thrips interpretation is plausible but not proven.

## Paddy Stem Maggot, Rice Stemfly, and Whorl Maggot

The official IP102 glossary provides three common labels/concepts relevant to this issue but does not provide binomials. The project database identifies Whorl Maggot with *Hydrellia* spp. and the local GBIF match accepts *Hydrellia philippina* (Ephydridae, Diptera):

https://api.gbif.org/v1/species/match?name=Hydrellia%20philippina

That does not establish that IP102 Paddy Stem Maggot or Rice Stemfly is *Hydrellia*, *Chlorops*, or *Atherigona*. The three categories must remain distinct pending source-level or expert confirmation.

## Reference access record

- IP102 repository and glossary were accessible through GitHub raw content.
- GBIF Species Match records were accessible and returned accepted-name JSON for the candidate binomials.
- CABI, IRRI, ITIS, and Catalogue of Life direct pages were not all accessible in this environment. Catalogue of Life vernacular evidence was available through GBIF’s taxon vernacular endpoint for White-backed Planthopper and Rice Water Weevil.
- No unavailable source was treated as evidence.

## Final status

Accepted names for several conventional interpretations are supported. Exact dataset-level species identity is not established for all nine classes. Overall status: **PARTIALLY VERIFIED**.
