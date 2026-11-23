class PestAsset {
  const PestAsset({
    required this.slug,
    required this.name,
    required this.scientific,
    required this.asset,
    this.category = 'Insects',
    this.activeModelSupported = true,
    this.status = 'Active AI Class',
  });

  final String slug;
  final String name;
  final String scientific;
  final String asset;
  final String category;
  final bool activeModelSupported;
  final String status;
}

const pestCatalog = <PestAsset>[
  PestAsset(
    slug: 'brown-planthopper',
    name: 'Brown Planthopper',
    scientific: 'Nilaparvata lugens',
    asset: 'assets/images/pests/brown-planthopper.jpg',
  ),
  PestAsset(
    slug: 'green-leafhopper',
    name: 'Green Leafhopper',
    scientific: 'Nephotettix virescens',
    asset: 'assets/images/pests/green-leafhopper.jpg',
  ),
  PestAsset(
    slug: 'leaf-folder',
    name: 'Leaf Folder',
    scientific: 'Cnaphalocrocis medinalis',
    asset: 'assets/images/pests/leaf-folder.jpg',
  ),
  PestAsset(
    slug: 'rice-bug',
    name: 'Rice Bug',
    scientific: 'Leptocorisa oratorius',
    asset: 'assets/images/pests/rice-bug.jpg',
  ),
  PestAsset(
    slug: 'stem-borer',
    name: 'Stem Borer',
    scientific: 'Scirpophaga incertulas',
    asset: 'assets/images/pests/stem-borer.jpg',
  ),
  PestAsset(
    slug: 'whorl-maggot',
    name: 'Whorl Maggot',
    scientific: 'Hydrellia philippina',
    asset: 'assets/images/pests/whorl-maggot.jpg',
  ),
];

List<PestAsset> get activePestCatalog => pestCatalog
    .where((pest) => pest.activeModelSupported)
    .toList(growable: false);

PestAsset? pestAssetFor(String? slugOrName) {
  if (slugOrName == null || slugOrName.isEmpty) return null;
  final needle = slugOrName
      .toLowerCase()
      .replaceAll('_', '-')
      .replaceAll(' ', '-');
  for (final item in pestCatalog) {
    if (item.slug == needle ||
        item.name.toLowerCase().replaceAll(' ', '-') == needle) {
      return item;
    }
    if (slugOrName.toLowerCase().contains(item.name.toLowerCase()) ||
        item.name.toLowerCase().contains(slugOrName.toLowerCase())) {
      return item;
    }
  }
  return null;
}

String tipImageFor(String title) {
  final t = title.toLowerCase();
  if (t.contains('seedling')) return 'assets/images/tips/proper_seedling.png';
  if (t.contains('integrated') || t.contains('pest')) {
    return 'assets/images/tips/integrated_pest_management.png';
  }
  if (t.contains('water')) return 'assets/images/tips/water_management.png';
  if (t.contains('organic') || t.contains('nitrogen')) {
    return 'assets/images/tips/organic_farming.png';
  }
  return 'assets/images/rice_field_background.png';
}

String tipCategoryFor(String title, String? stored) {
  if (stored != null && stored.trim().isNotEmpty) return stored;
  final t = title.toLowerCase();
  if (t.contains('seedling')) return 'Planting';
  if (t.contains('water')) return 'Water Management';
  if (t.contains('nitrogen')) return 'Fertilizer';
  if (t.contains('pest') || t.contains('integrated')) return 'Pest Control';
  return 'Pest Control';
}
