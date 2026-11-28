import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/pest_catalog.dart';
import '../models/models.dart';
import '../models/selected_image.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/brand_logo.dart';

class _LibraryPest {
  const _LibraryPest(this.info, this.category);

  final PestInfo info;
  final String category;

  static String _assetKey(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  String get searchableText => [
    info.commonName,
    info.scientificName ?? '',
    info.description,
    info.symptoms,
    info.damage,
    info.management,
  ].join(' ').toLowerCase();

  String? get imageAsset {
    for (final pest in activePestCatalog) {
      if (_assetKey(pest.slug) == _assetKey(info.slug) ||
          _assetKey(pest.name) == _assetKey(info.commonName)) {
        return pest.asset;
      }
    }
    return null;
  }
}

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  static const _savedStoragePrefix = 'agriassist_saved_pests';

  final _searchController = TextEditingController();
  List<_LibraryPest> _pests = const [];
  Set<String> _savedSlugs = {};
  String _filter = 'All';
  String _sort = 'A–Z';
  bool _gridView = false;
  bool _loading = true;
  bool _savingLoaded = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSaved();
    _loadPests();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _savedKey {
    final userId = context.read<AuthService>().user?.id;
    return '$_savedStoragePrefix.${userId ?? 'guest'}';
  }

  Future<void> _loadSaved() async {
    try {
      final key = _savedKey;
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() => _savedSlugs = prefs.getStringList(key)?.toSet() ?? {});
    } on Exception catch (error) {
      if (mounted) {
        _showMessage('Could not load saved pests: $error');
      }
    } finally {
      if (mounted) setState(() => _savingLoaded = true);
    }
  }

  Future<void> _loadPests() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pests = await context.read<AuthService>().api.pests();
      final entries = pests
          .map((pest) {
            final pestKey = _LibraryPest._assetKey(pest.slug);
            final nameKey = _LibraryPest._assetKey(pest.commonName);
            final isSupported = activePestCatalog.any(
              (catalogPest) =>
                  _LibraryPest._assetKey(catalogPest.slug) == pestKey ||
                  _LibraryPest._assetKey(catalogPest.name) == nameKey,
            );
            if (!isSupported) return null;
            return _LibraryPest(pest, 'Active AI Classes');
          })
          .whereType<_LibraryPest>()
          .toList();
      if (mounted) setState(() => _pests = entries);
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleSaved(_LibraryPest pest) async {
    if (!_savingLoaded) return;
    final previous = Set<String>.from(_savedSlugs);
    final next = Set<String>.from(_savedSlugs);
    if (!next.add(pest.info.slug)) next.remove(pest.info.slug);
    setState(() => _savedSlugs = next);
    try {
      final key = _savedKey;
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setStringList(key, next.toList()..sort());
      if (!saved) throw StateError('Storage did not confirm the update.');
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _savedSlugs = previous);
        _showMessage('Could not update saved pests: $error');
      }
    }
  }

  List<_LibraryPest> _filteredPests() {
    final query = _searchController.text.trim().toLowerCase();
    final items = _pests.where((pest) {
      final matchesFilter = switch (_filter) {
        'Saved' => _savedSlugs.contains(pest.info.slug),
        'All' => true,
        _ => pest.category.toLowerCase() == _filter.toLowerCase(),
      };
      return matchesFilter &&
          (query.isEmpty || pest.searchableText.contains(query));
    }).toList();

    switch (_sort) {
      case 'Z–A':
        items.sort(
          (a, b) => b.info.commonName.toLowerCase().compareTo(
            a.info.commonName.toLowerCase(),
          ),
        );
      case 'Scientific name':
        items.sort(
          (a, b) => (a.info.scientificName ?? '').toLowerCase().compareTo(
            (b.info.scientificName ?? '').toLowerCase(),
          ),
        );
      default:
        items.sort(
          (a, b) => a.info.commonName.toLowerCase().compareTo(
            b.info.commonName.toLowerCase(),
          ),
        );
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Pest Library',
      icon: Icons.menu_book_outlined,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 760;
          final categories = {for (final pest in _pests) pest.category}.toList()
            ..sort();
          final visiblePests = _filteredPests();
          final managementGuides = _pests
              .where((pest) => pest.info.management.trim().isNotEmpty)
              .length;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _LibraryHero(),
                const SizedBox(height: 12),
                if (narrow)
                  Column(
                    children: [
                      _LibrarySearch(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 9),
                      _LibraryStats(
                        species: _pests.length,
                        categories: categories.length,
                        guides: managementGuides,
                        compact: true,
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: _LibrarySearch(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 12),
                      _LibraryStats(
                        species: _pests.length,
                        categories: categories.length,
                        guides: managementGuides,
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                _LibraryToolbar(
                  activeFilter: _filter,
                  sort: _sort,
                  gridView: _gridView,
                  categories: categories,
                  onFilterChanged: (value) => setState(() => _filter = value),
                  onSortChanged: (value) {
                    if (value != null) setState(() => _sort = value);
                  },
                  onViewChanged: (value) => setState(() => _gridView = value),
                  narrow: narrow,
                ),
                const SizedBox(height: 10),
                if (_loading)
                  const SizedBox(
                    height: 180,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  SizedBox(
                    height: 220,
                    child: _LibraryError(message: _error!, onRetry: _loadPests),
                  )
                else if (visiblePests.isEmpty)
                  SizedBox(
                    height: 180,
                    child: _LibraryEmpty(
                      hasQuery: _searchController.text.trim().isNotEmpty,
                      savedFilter: _filter == 'Saved',
                    ),
                  )
                else if (_gridView)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 6),
                    itemCount: visiblePests.length,
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 380,
                      mainAxisExtent: 330,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemBuilder: (context, index) => _PestGridCard(
                      pest: visiblePests[index],
                      saved: _savedSlugs.contains(
                        visiblePests[index].info.slug,
                      ),
                      onSave: () => _toggleSaved(visiblePests[index]),
                      onDetails: () => _showPestDetails(visiblePests[index]),
                    ),
                  )
                else
                  for (var index = 0; index < visiblePests.length; index++)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: index == visiblePests.length - 1 ? 6 : 9,
                      ),
                      child: _PestListCard(
                        pest: visiblePests[index],
                        saved: _savedSlugs.contains(
                          visiblePests[index].info.slug,
                        ),
                        onSave: () => _toggleSaved(visiblePests[index]),
                        onDetails: () => _showPestDetails(visiblePests[index]),
                        compact: narrow,
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showPestDetails(_LibraryPest pest) {
    return showDialog<void>(
      context: context,
      builder: (context) => _PestDetailsDialog(pest: pest),
    );
  }
}

class _LibraryHero extends StatelessWidget {
  const _LibraryHero();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 430;
        return ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: SizedBox(
            height: compact ? 180 : 118,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const SafeAssetImage('assets/images/rice_field_background.png'),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xF20E4B31),
                        Color(0xA60E4B31),
                        Color(0x15304A16),
                      ],
                      stops: [0, 0.48, 1],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 16 : 25,
                    vertical: 14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Rice Pest Library',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 23 : 27,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Learn about common rice pests, their damage, and how to manage them effectively.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 62,
                        height: 3,
                        color: const Color(0xFFE2C72D),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LibrarySearch extends StatelessWidget {
  const _LibrarySearch({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: 'Search pests, symptoms, or management...',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
                icon: const Icon(Icons.close),
              ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFDCE8E1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFDCE8E1)),
        ),
      ),
    );
  }
}

class _LibraryStats extends StatelessWidget {
  const _LibraryStats({
    required this.species,
    required this.categories,
    required this.guides,
    this.compact = false,
  });

  final int species;
  final int categories;
  final int guides;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.bug_report_outlined, species.toString(), 'Pest Species'),
      (Icons.eco_outlined, categories.toString(), 'Categories'),
      (Icons.menu_book_outlined, 'Management Guides', '$guides available'),
    ];
    if (compact) {
      return Row(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            if (index > 0) const SizedBox(width: 7),
            Expanded(
              child: _LibraryStatCard(item: items[index], compact: true),
            ),
          ],
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < items.length; index++) ...[
          if (index > 0) const SizedBox(width: 8),
          _LibraryStatCard(item: items[index]),
        ],
      ],
    );
  }
}

class _LibraryStatCard extends StatelessWidget {
  const _LibraryStatCard({required this.item, this.compact = false});

  final (IconData, String, String) item;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final guideCard = item.$2 == 'Management Guides';
    return Container(
      height: 50,
      width: compact ? null : (guideCard ? 165 : 128),
      padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE0F3E7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(item.$1, size: compact ? 19 : 23, color: AppColors.primary),
          const SizedBox(width: 7),
          Flexible(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!guideCard) ...[
                  Text(
                    item.$2,
                    style: const TextStyle(
                      color: AppColors.forest,
                      fontSize: 15,
                      height: 1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    item.$3,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.forest,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ] else ...[
                  Text(
                    item.$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.forest,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    item.$3,
                    style: const TextStyle(
                      color: AppColors.forest,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LibraryToolbar extends StatelessWidget {
  const _LibraryToolbar({
    required this.activeFilter,
    required this.sort,
    required this.gridView,
    required this.categories,
    required this.onFilterChanged,
    required this.onSortChanged,
    required this.onViewChanged,
    required this.narrow,
  });

  final String activeFilter;
  final String sort;
  final bool gridView;
  final List<String> categories;
  final ValueChanged<String> onFilterChanged;
  final ValueChanged<String?> onSortChanged;
  final ValueChanged<bool> onViewChanged;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    final filters = [
      'All',
      'Insects',
      'Diseases',
      'Weeds',
      ...categories.where(
        (category) => !{'Insects', 'Diseases', 'Weeds'}.contains(category),
      ),
      'Saved',
    ];
    final chips = SizedBox(
      height: 43,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final filter = filters[index];
          return _LibraryFilterChip(
            label: filter,
            selected: activeFilter == filter,
            onTap: () => onFilterChanged(filter),
          );
        },
      ),
    );
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: narrow ? 190 : null,
          height: 42,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFDCE8E1)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: sort,
                isDense: true,
                isExpanded: narrow,
                borderRadius: BorderRadius.circular(12),
                items: const [
                  DropdownMenuItem(
                    value: 'A–Z',
                    child: Text(
                      'Sort by:  A–Z',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Z–A',
                    child: Text(
                      'Sort by:  Z–A',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'Scientific name',
                    child: Text(
                      'Scientific name',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: onSortChanged,
              ),
            ),
          ),
        ),
        const SizedBox(width: 7),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: true,
              icon: Icon(Icons.grid_view_rounded, size: 19),
            ),
            ButtonSegment(
              value: false,
              icon: Icon(Icons.view_list_rounded, size: 19),
            ),
          ],
          selected: {gridView},
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            backgroundColor: Colors.white,
            selectedBackgroundColor: AppColors.primary,
            selectedForegroundColor: Colors.white,
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 11),
          ),
          onSelectionChanged: (selection) => onViewChanged(selection.first),
        ),
      ],
    );
    if (narrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          chips,
          const SizedBox(height: 7),
          Align(alignment: Alignment.centerRight, child: controls),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: chips),
        const SizedBox(width: 8),
        controls,
      ],
    );
  }
}

class _LibraryFilterChip extends StatelessWidget {
  const _LibraryFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = switch (label) {
      'Insects' => Icons.bug_report_outlined,
      'Diseases' => Icons.spa_outlined,
      'Weeds' => Icons.grass_outlined,
      'Saved' => Icons.bookmark_border,
      _ => null,
    };
    return Material(
      color: selected ? AppColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 17,
                  color: selected ? Colors.white : AppColors.primary,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.forest,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PestListCard extends StatelessWidget {
  const _PestListCard({
    required this.pest,
    required this.saved,
    required this.onSave,
    required this.onDetails,
    required this.compact,
  });

  final _LibraryPest pest;
  final bool saved;
  final VoidCallback onSave;
  final VoidCallback onDetails;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final asset = pest.imageAsset;
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: const [
          BoxShadow(
            color: Color(0x110B3220),
            blurRadius: 9,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _PestThumbnail(asset: asset, size: 82),
                    const SizedBox(width: 10),
                    Expanded(child: _PestSummary(pest: pest)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: onDetails,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text('View Details'),
                      ),
                    ),
                    const SizedBox(width: 7),
                    _BookmarkButton(saved: saved, onPressed: onSave),
                  ],
                ),
              ],
            )
          : SizedBox(
              height: 80,
              child: Row(
                children: [
                  _PestThumbnail(asset: asset, size: 112),
                  const SizedBox(width: 14),
                  Expanded(child: _PestSummary(pest: pest)),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: onDetails,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 17),
                    ),
                    child: const Text('View Details'),
                  ),
                  const SizedBox(width: 8),
                  _BookmarkButton(saved: saved, onPressed: onSave),
                ],
              ),
            ),
    );
  }
}

class _PestGridCard extends StatelessWidget {
  const _PestGridCard({
    required this.pest,
    required this.saved,
    required this.onSave,
    required this.onDetails,
  });

  final _LibraryPest pest;
  final bool saved;
  final VoidCallback onSave;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: const [
          BoxShadow(
            color: Color(0x110B3220),
            blurRadius: 9,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 160,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _PestThumbnail(
                asset: pest.imageAsset,
                size: double.infinity,
                fill: true,
              ),
            ),
          ),
          const SizedBox(height: 9),
          _PestSummary(pest: pest, maxDescriptionLines: 2),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onDetails,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('View Details'),
                ),
              ),
              const SizedBox(width: 7),
              _BookmarkButton(saved: saved, onPressed: onSave),
            ],
          ),
        ],
      ),
    );
  }
}

class _PestSummary extends StatelessWidget {
  const _PestSummary({required this.pest, this.maxDescriptionLines = 1});

  final _LibraryPest pest;
  final int maxDescriptionLines;

  @override
  Widget build(BuildContext context) {
    final info = pest.info;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                info.commonName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.forestDeep,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 9),
            _CategoryBadge(category: pest.category),
          ],
        ),
        if (info.scientificName?.isNotEmpty == true) ...[
          const SizedBox(height: 2),
          Text(
            info.scientificName!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.muted,
              fontStyle: FontStyle.italic,
              fontSize: 12,
            ),
          ),
        ],
        if (info.description.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            info.description,
            maxLines: maxDescriptionLines,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 12,
              height: 1.3,
            ),
          ),
        ],
      ],
    );
  }
}

class _PestThumbnail extends StatelessWidget {
  const _PestThumbnail({
    required this.asset,
    required this.size,
    this.fill = false,
  });

  final String? asset;
  final double size;
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final image = asset == null
        ? const _PestImageFallback()
        : Image.asset(
            asset!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const _PestImageFallback(),
          );
    return SizedBox(
      width: fill ? double.infinity : size,
      height: fill ? double.infinity : size * .72,
      child: ClipRRect(borderRadius: BorderRadius.circular(11), child: image),
    );
  }
}

class _PestImageFallback extends StatelessWidget {
  const _PestImageFallback();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/rice_leaf_closeup.png',
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const ColoredBox(
        color: AppColors.mint,
        child: Center(
          child: Icon(
            Icons.image_not_supported_outlined,
            color: AppColors.muted,
          ),
        ),
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE0F3E7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        category,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _BookmarkButton extends StatelessWidget {
  const _BookmarkButton({required this.saved, required this.onPressed});

  final bool saved;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: saved ? 'Remove from saved pests' : 'Save pest',
      onPressed: onPressed,
      style: IconButton.styleFrom(
        foregroundColor: AppColors.primary,
        backgroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFFDCE8E1)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
      icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
    );
  }
}

class _PestDetailsDialog extends StatelessWidget {
  const _PestDetailsDialog({required this.pest});

  final _LibraryPest pest;

  @override
  Widget build(BuildContext context) {
    final info = pest.info;
    final asset = pest.imageAsset;
    return Dialog(
      insetPadding: const EdgeInsets.all(18),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 650, maxHeight: 760),
        child: Column(
          children: [
            SizedBox(
              height: 190,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (asset != null)
                    SafeAssetImage(asset)
                  else
                    const ColoredBox(color: AppColors.mint),
                  Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: IconButton.filledTonal(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          info.commonName,
                          style: const TextStyle(
                            color: AppColors.forest,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      _CategoryBadge(category: pest.category),
                    ],
                  ),
                  if (info.scientificName?.isNotEmpty == true) ...[
                    const SizedBox(height: 3),
                    Text(
                      info.scientificName!,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                  if (info.description.isNotEmpty)
                    _PestDetailSection(
                      title: 'Description',
                      icon: Icons.info_outline,
                      content: info.description,
                    ),
                  if (info.symptoms.isNotEmpty)
                    _PestDetailSection(
                      title: 'Symptoms',
                      icon: Icons.visibility_outlined,
                      content: info.symptoms,
                    ),
                  if (info.damage.isNotEmpty)
                    _PestDetailSection(
                      title: 'Damage',
                      icon: Icons.warning_amber_outlined,
                      content: info.damage,
                    ),
                  if (info.management.isNotEmpty)
                    _PestDetailSection(
                      title: 'Management and Prevention',
                      icon: Icons.eco_outlined,
                      content: info.management,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PestDetailSection extends StatelessWidget {
  const _PestDetailSection({
    required this.title,
    required this.icon,
    required this.content,
  });

  final String title;
  final IconData icon;
  final String content;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: AppColors.primary),
              const SizedBox(width: 7),
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.forest,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(content, style: const TextStyle(height: 1.45)),
        ],
      ),
    );
  }
}

class _LibraryEmpty extends StatelessWidget {
  const _LibraryEmpty({required this.hasQuery, required this.savedFilter});

  final bool hasQuery;
  final bool savedFilter;

  @override
  Widget build(BuildContext context) {
    final message = savedFilter
        ? 'No saved pests yet. Bookmark a pest to find it here.'
        : hasQuery
        ? 'No pests match your search. Try another name, symptom, or management term.'
        : 'No pest records are available in this category.';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_off_outlined,
              size: 42,
              color: AppColors.muted,
            ),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _LibraryError extends StatelessWidget {
  const _LibraryError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 42,
              color: AppColors.warning,
            ),
            const SizedBox(height: 10),
            const Text(
              'Pest library could not be loaded.',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 5),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}

class TipsScreen extends StatefulWidget {
  const TipsScreen({super.key});

  @override
  State<TipsScreen> createState() => _TipsScreenState();
}

class _TipsScreenState extends State<TipsScreen> {
  static const _categories = [
    'All',
    'Planting',
    'Pest Control',
    'Fertilizer',
    'Water Management',
    'Harvesting',
  ];
  static const _savedPrefix = 'agriassist_saved_tips';
  static const _sortOptions = ['Latest', 'Oldest', 'A–Z'];

  final _searchController = TextEditingController();
  List<TipInfo> _tips = const [];
  Set<int> _savedTipIds = {};
  String _selectedCategory = 'All';
  String _sort = 'Latest';
  bool _loading = true;
  bool _savedLoaded = false;
  bool _gridView = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    _loadSaved();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _savedKey {
    final userId = context.read<AuthService>().user?.id;
    return '$_savedPrefix.${userId ?? 'guest'}';
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthService>();
    try {
      final items = await auth.api.tips();
      if (mounted) setState(() => _tips = items);
    } on Exception catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ids = prefs
          .getStringList(_savedKey)
          ?.map(int.tryParse)
          .whereType<int>()
          .toSet();
      if (mounted) setState(() => _savedTipIds = ids ?? {});
    } on Exception catch (error) {
      if (mounted) _showMessage('Could not load saved tips: $error');
    } finally {
      if (mounted) setState(() => _savedLoaded = true);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleSaved(TipInfo tip) async {
    if (!_savedLoaded) return;
    final previous = Set<int>.from(_savedTipIds);
    final next = Set<int>.from(_savedTipIds);
    if (!next.add(tip.id)) next.remove(tip.id);
    setState(() => _savedTipIds = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setStringList(
        _savedKey,
        next.map((id) => id.toString()).toList()..sort(),
      );
      if (!saved) throw StateError('Storage did not confirm the update.');
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _savedTipIds = previous);
      _showMessage('Could not update saved tips: $error');
    }
  }

  List<TipInfo> get _filteredTips {
    final query = _searchController.text.trim().toLowerCase();
    final items = _tips.where((tip) {
      final category = tipCategoryFor(tip.title, tip.category);
      final categoryMatches =
          _selectedCategory == 'All' ||
          category.toLowerCase() == _selectedCategory.toLowerCase();
      if (!categoryMatches) return false;
      if (query.isEmpty) return true;
      return '${tip.title} ${tip.content} ${tip.category ?? ''}'
          .toLowerCase()
          .contains(query);
    }).toList();

    switch (_sort) {
      case 'Oldest':
        items.sort((a, b) {
          final aDate = a.createdAt;
          final bDate = b.createdAt;
          if (aDate == null) return bDate == null ? 0 : 1;
          if (bDate == null) return -1;
          return aDate.compareTo(bDate);
        });
      case 'A–Z':
        items.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      default:
        items.sort((a, b) {
          final aDate = a.createdAt;
          final bDate = b.createdAt;
          if (aDate == null) return bDate == null ? 0 : 1;
          if (bDate == null) return -1;
          return bDate.compareTo(aDate);
        });
    }
    return items;
  }

  void _showTipDetails(TipInfo tip) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620, maxHeight: 760),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: SizedBox(
                  height: 220,
                  child: SafeAssetImage(tipImageFor(tip.title)),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _TipCategoryTag(
                            label: tipCategoryFor(tip.title, tip.category),
                          ),
                          const Spacer(),
                          if (tip.createdAt != null)
                            Text(
                              DateFormat('MMM d, yyyy').format(tip.createdAt!),
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        tip.title,
                        style: const TextStyle(
                          color: AppColors.forest,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        tip.content,
                        style: const TextStyle(height: 1.6, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Agricultural Tips',
      icon: Icons.lightbulb_outline,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 1120;
          return SingleChildScrollView(
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildMainContent()),
                      const SizedBox(width: 18),
                      SizedBox(width: 280, child: _buildSidebar()),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildMainContent(),
                      const SizedBox(height: 16),
                      _buildSidebar(),
                    ],
                  ),
          );
        },
      ),
    );
  }

  Widget _buildMainContent() {
    final visibleTips = _filteredTips;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TipsBanner(),
        const SizedBox(height: 12),
        const _TipsFeatureBar(),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final controlsCanShareRow = constraints.maxWidth >= 650;
            final search = TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText:
                    'Search tips (e.g., planting, fertilizer, pest control)...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE6EEEA)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE6EEEA)),
                ),
              ),
            );
            final controls = Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _sort,
                    decoration: InputDecoration(
                      labelText: 'Sort by',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    items: [
                      for (final option in _sortOptions)
                        DropdownMenuItem(value: option, child: Text(option)),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _sort = value);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Grid view',
                  onPressed: () => setState(() => _gridView = true),
                  style: IconButton.styleFrom(
                    backgroundColor: _gridView
                        ? AppColors.primary
                        : Colors.white,
                    foregroundColor: _gridView
                        ? Colors.white
                        : AppColors.forest,
                  ),
                  icon: const Icon(Icons.grid_view_rounded),
                ),
                IconButton(
                  tooltip: 'List view',
                  onPressed: () => setState(() => _gridView = false),
                  style: IconButton.styleFrom(
                    backgroundColor: !_gridView
                        ? AppColors.primary
                        : Colors.white,
                    foregroundColor: !_gridView
                        ? Colors.white
                        : AppColors.forest,
                  ),
                  icon: const Icon(Icons.view_list_rounded),
                ),
              ],
            );

            if (controlsCanShareRow) {
              return Row(
                children: [
                  Expanded(flex: 5, child: search),
                  const SizedBox(width: 12),
                  Expanded(flex: 3, child: controls),
                ],
              );
            }
            return Column(
              children: [search, const SizedBox(height: 8), controls],
            );
          },
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in _categories)
              ChoiceChip(
                label: Text(category),
                selected: category == _selectedCategory,
                showCheckmark: false,
                onSelected: (_) => setState(() => _selectedCategory = category),
                selectedColor: AppColors.primary,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  color: category == _selectedCategory
                      ? Colors.white
                      : AppColors.forest,
                  fontWeight: FontWeight.w700,
                ),
                side: BorderSide(
                  color: category == _selectedCategory
                      ? AppColors.primary
                      : const Color(0xFFE2ECE8),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          _TipsLoadError(message: _error!, onRetry: _load)
        else if (visibleTips.isEmpty)
          _TipsEmpty(
            hasFilters:
                _searchController.text.isNotEmpty || _selectedCategory != 'All',
            onClear: () => setState(() {
              _searchController.clear();
              _selectedCategory = 'All';
            }),
          )
        else
          _buildTipCards(visibleTips),
        if (!_loading && _error == null && visibleTips.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '${visibleTips.length} ${visibleTips.length == 1 ? 'tip' : 'tips'}',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildTipCards(List<TipInfo> tips) {
    if (!_gridView) {
      return Column(
        children: [
          for (var index = 0; index < tips.length; index++) ...[
            _TipCard(
              tip: tips[index],
              grid: false,
              saved: _savedTipIds.contains(tips[index].id),
              onToggleSaved: () => _toggleSaved(tips[index]),
              onReadMore: () => _showTipDetails(tips[index]),
            ),
            if (index != tips.length - 1) const SizedBox(height: 12),
          ],
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final count = constraints.maxWidth >= 700 ? 2 : 1;
        final cardWidth = (constraints.maxWidth - (count - 1) * 12) / count;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final tip in tips)
              SizedBox(
                width: cardWidth,
                child: _TipCard(
                  tip: tip,
                  grid: true,
                  saved: _savedTipIds.contains(tip.id),
                  onToggleSaved: () => _toggleSaved(tip),
                  onReadMore: () => _showTipDetails(tip),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildSidebar() {
    final featuredTip = _tips.isEmpty ? null : _tips.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FeaturedTipCard(
          tip: featuredTip,
          onReadMore: featuredTip == null
              ? null
              : () => _showTipDetails(featuredTip),
        ),
        const SizedBox(height: 14),
        const _SeasonalRemindersCard(),
      ],
    );
  }
}

class _TipsBanner extends StatelessWidget {
  const _TipsBanner();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        return ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: compact ? 280 : 158,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const SafeAssetImage(
                  'assets/images/rice_field_background.png',
                  fit: BoxFit.cover,
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xE6003E21),
                        Color(0xB8004A27),
                        Color(0x14002B18),
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 16 : 24,
                    vertical: compact ? 14 : 20,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Practical Agricultural Tips for Healthier Rice and Higher Yields',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 20 : 23,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Expert tips, best practices, and timely advice to help you manage rice pests and improve crop productivity.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 12 : 14,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: 54,
                        height: 3,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD83D),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TipsFeatureBar extends StatelessWidget {
  const _TipsFeatureBar();

  static const _features = [
    (Icons.eco_outlined, 'Pest Management', 'Control and prevent rice pests'),
    (Icons.grass_outlined, 'Crop Care', 'Healthy and resilient rice plants'),
    (
      Icons.water_drop_outlined,
      'Resource Use',
      'Efficient water and fertilizer use',
    ),
    (
      Icons.trending_up_rounded,
      'Higher Yield',
      'Practical tips for better harvest',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE7EFEA)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 600;
          return Wrap(
            alignment: WrapAlignment.spaceAround,
            runSpacing: 12,
            children: [
              for (var i = 0; i < _features.length; i++)
                SizedBox(
                  width: compact
                      ? constraints.maxWidth / 2 - 12
                      : constraints.maxWidth / 4 - 10,
                  child: Row(
                    children: [
                      Icon(_features[i].$1, color: AppColors.primary, size: 25),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _features[i].$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.forest,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _features[i].$3,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({
    required this.tip,
    required this.grid,
    required this.saved,
    required this.onToggleSaved,
    required this.onReadMore,
  });

  final TipInfo tip;
  final bool grid;
  final bool saved;
  final VoidCallback onToggleSaved;
  final VoidCallback onReadMore;

  @override
  Widget build(BuildContext context) {
    return WhiteCard(
      radius: 16,
      padding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final imageWidth = grid
              ? (constraints.maxWidth * 0.39).clamp(96.0, 165.0).toDouble()
              : (constraints.maxWidth * 0.28).clamp(130.0, 220.0).toDouble();
          final imageHeight = grid ? 168.0 : 172.0;
          return SizedBox(
            height: imageHeight,
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: SizedBox(
                    width: imageWidth,
                    height: imageHeight,
                    child: SafeAssetImage(
                      tipImageFor(tip.title),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              tip.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: saved ? 'Remove saved tip' : 'Save tip',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(
                              width: 30,
                              height: 30,
                            ),
                            onPressed: onToggleSaved,
                            icon: Icon(
                              saved
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              color: saved
                                  ? AppColors.primary
                                  : AppColors.forest,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Text(
                          tip.content,
                          maxLines: grid ? 2 : 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _TipCategoryTag(
                            label: tipCategoryFor(tip.title, tip.category),
                          ),
                          if (tip.createdAt != null)
                            Text(
                              DateFormat('MMM d, yyyy').format(tip.createdAt!),
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 10,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: onReadMore,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor: AppColors.primary,
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                          ),
                          icon: const Icon(Icons.arrow_forward, size: 14),
                          label: const Text(
                            'Read More',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TipCategoryTag extends StatelessWidget {
  const _TipCategoryTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE7F6EC),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.forest,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FeaturedTipCard extends StatelessWidget {
  const _FeaturedTipCard({required this.tip, required this.onReadMore});

  final TipInfo? tip;
  final VoidCallback? onReadMore;

  @override
  Widget build(BuildContext context) {
    return WhiteCard(
      radius: 16,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _TipsPanelHeader(
            icon: Icons.star_border_rounded,
            title: 'Featured Tip',
          ),
          if (tip == null)
            const Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'A featured tip will appear when tip records are available.',
                style: TextStyle(color: AppColors.muted),
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 130,
                  child: SafeAssetImage(
                    tipImageFor(tip!.title),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tip!.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tip!.content,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: FilledButton.icon(
                      onPressed: onReadMore,
                      icon: const Icon(Icons.arrow_forward, size: 16),
                      label: const Text('Read More'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SeasonalRemindersCard extends StatelessWidget {
  const _SeasonalRemindersCard();

  static const _reminders = [
    'Inspect fields weekly for pests.',
    'Maintain proper water level.',
    'Apply fertilizer at the right stage.',
    'Keep field records updated.',
  ];

  @override
  Widget build(BuildContext context) {
    return WhiteCard(
      radius: 16,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _TipsPanelHeader(
            icon: Icons.calendar_month_outlined,
            title: 'Seasonal Reminders',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: Column(
              children: [
                for (final reminder in _reminders)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Color(0xFF3CAF42),
                          size: 19,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            reminder,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TipsPanelHeader extends StatelessWidget {
  const _TipsPanelHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.forest),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

class _TipsLoadError extends StatelessWidget {
  const _TipsLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return WhiteCard(
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, color: AppColors.warning),
          const SizedBox(height: 8),
          const Text(
            'Agricultural tips could not be loaded.',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}

class _TipsEmpty extends StatelessWidget {
  const _TipsEmpty({required this.hasFilters, required this.onClear});

  final bool hasFilters;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return WhiteCard(
      child: Column(
        children: [
          const Icon(Icons.search_off_outlined, color: AppColors.primary),
          const SizedBox(height: 8),
          Text(
            hasFilters
                ? 'No tips match your search or category.'
                : 'No agricultural tips are available yet.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
          if (hasFilters)
            TextButton(onPressed: onClear, child: const Text('Clear filters')),
        ],
      ),
    );
  }
}

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  static const List<String> _categories = [
    'All Posts',
    'Questions',
    'Experiences',
    'Success Stories',
    'Announcements',
  ];

  final TextEditingController _searchController = TextEditingController();
  List<CommunityPost> _posts = const [];
  bool _loading = true;
  String? _error;
  String _selectedCategory = 'All Posts';
  String? _selectedTopic;
  int? _memberCount;
  final Set<int> _deletingPostIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final auth = context.read<AuthService>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await auth.api.community();
      if (!mounted) return;
      setState(() => _posts = items);
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }

    try {
      final stats = await auth.api.publicStats();
      if (!mounted) return;
      final count = stats['registered_farmers'];
      setState(() => _memberCount = count is num ? count.toInt() : null);
    } on Exception {
      if (!mounted) return;
      setState(() => _memberCount = null);
    }
  }

  List<CommunityPost> get _filteredPosts {
    final query = _searchController.text.trim().toLowerCase();
    return _posts.where((post) {
      final categoryMatch =
          _selectedCategory == 'All Posts' ||
          post.category == _selectedCategory;
      if (!categoryMatch) return false;
      final postTopics = RegExp(r'#[A-Za-z0-9_]+')
          .allMatches('${post.title} ${post.content}')
          .map((match) => match.group(0)!.toLowerCase())
          .toSet();
      final topicMatch =
          _selectedTopic == null ||
          postTopics.contains(_selectedTopic!.toLowerCase());
      if (!topicMatch) return false;
      if (query.isEmpty) return true;
      final text =
          '${post.title} ${post.content} ${post.fullName ?? ''} '
                  '${post.userType ?? ''} ${post.category ?? ''}'
              .toLowerCase();
      return text.contains(query);
    }).toList();
  }

  Map<String, int> get _popularTopics {
    final counts = <String, int>{};
    final hashtagPattern = RegExp(r'#[A-Za-z0-9_]+');
    for (final post in _posts) {
      final postTopics = hashtagPattern
          .allMatches('${post.title} ${post.content}')
          .map((match) => match.group(0)!)
          .toSet();
      for (final topic in postTopics) {
        counts[topic] = (counts[topic] ?? 0) + 1;
      }
    }

    final sorted = counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    return {for (final entry in sorted.take(6)) entry.key: entry.value};
  }

  Future<void> _showCreatePost({
    String initialCategory = 'Questions',
    CommunityPost? editPost,
  }) async {
    final auth = context.read<AuthService>();
    if (!auth.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in first to create a community post.'),
        ),
      );
      context.go('/login');
      return;
    }

    var category =
        _categories.contains(editPost?.category ?? initialCategory) &&
            (editPost?.category ?? initialCategory) != 'All Posts'
        ? editPost?.category ?? initialCategory
        : 'Questions';
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => _CreateCommunityPostDialog(
        initialCategory: category,
        initialPost: editPost,
        onSubmit: editPost == null
            ? auth.api.createPost
            : (title, content, category, {image}) => auth.api.updatePost(
                editPost.id,
                title,
                content,
                category,
                image: image,
              ),
      ),
    );
    if (created == true && mounted) {
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              editPost == null
                  ? 'Post created successfully.'
                  : 'Post updated successfully.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _deletePost(CommunityPost post) async {
    if (_deletingPostIds.contains(post.id)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete community post?'),
        content: const Text(
          'This will permanently remove your post from the community.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deletingPostIds.add(post.id));
    try {
      await context.read<AuthService>().api.deletePost(post.id);
      if (!mounted) return;
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Post deleted successfully.')),
        );
      }
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete post: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _deletingPostIds.remove(post.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.mintSoft,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1050;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.groups_rounded,
                        color: AppColors.primary,
                        size: 30,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Community Support',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: AppColors.forest,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => _showCreatePost(),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Create Post'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildBanner(),
                  const SizedBox(height: 16),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildSearchAndCategories(),
                              const SizedBox(height: 14),
                              _buildFeed(),
                            ],
                          ),
                        ),
                        const SizedBox(width: 18),
                        SizedBox(
                          width: 320,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildStats(),
                              const SizedBox(height: 14),
                              _buildQuickActions(),
                              const SizedBox(height: 14),
                              _buildTrendingTopics(),
                            ],
                          ),
                        ),
                      ],
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSearchAndCategories(),
                        const SizedBox(height: 14),
                        _buildStats(),
                        const SizedBox(height: 14),
                        _buildQuickActions(),
                        const SizedBox(height: 14),
                        _buildTrendingTopics(),
                        const SizedBox(height: 14),
                        _buildFeed(),
                      ],
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBanner() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 116,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const SafeAssetImage(
              'assets/images/rice_field_background.png',
              fit: BoxFit.cover,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xE6003E21),
                    Color(0xB6004A27),
                    Color(0x18002B18),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Farmers' Community Hub",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Share questions, experiences, and solutions with fellow rice farmers.',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: 58,
                    height: 3,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD83D),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndCategories() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() => _selectedTopic = null),
          decoration: InputDecoration(
            hintText: 'Search posts, topics, or farmers...',
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE3ECE7)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE3ECE7)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in _categories)
              ChoiceChip(
                label: Text(category),
                selected: category == _selectedCategory,
                showCheckmark: false,
                onSelected: (_) => setState(() {
                  _selectedCategory = category;
                  _selectedTopic = null;
                }),
                selectedColor: AppColors.primary,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  color: category == _selectedCategory
                      ? Colors.white
                      : AppColors.forest,
                  fontWeight: FontWeight.w700,
                ),
                side: BorderSide(
                  color: category == _selectedCategory
                      ? AppColors.primary
                      : const Color(0xFFE2ECE8),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
          ],
        ),
        if (_selectedTopic != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: InputChip(
              avatar: const Icon(Icons.tag, size: 16),
              label: Text(_selectedTopic!),
              onDeleted: () => setState(() => _selectedTopic = null),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFeed() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return WhiteCard(
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: AppColors.muted,
              size: 34,
            ),
            const SizedBox(height: 8),
            const Text(
              'Could not load community posts.',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      );
    }
    final posts = _filteredPosts;
    if (posts.isEmpty) {
      return WhiteCard(
        child: Column(
          children: [
            const Icon(
              Icons.forum_outlined,
              size: 38,
              color: AppColors.primary,
            ),
            const SizedBox(height: 8),
            Text(
              _posts.isEmpty
                  ? 'There are no community posts yet.'
                  : 'No posts match your search or filters.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (_searchController.text.isNotEmpty ||
                _selectedCategory != 'All Posts' ||
                _selectedTopic != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => setState(() {
                  _searchController.clear();
                  _selectedCategory = 'All Posts';
                  _selectedTopic = null;
                }),
                child: const Text('Clear filters'),
              ),
            ],
          ],
        ),
      );
    }
    return Column(
      children: [
        for (var index = 0; index < posts.length; index++) ...[
          _CommunityCard(
            post: posts[index],
            timestamp: posts[index].createdAt == null
                ? 'Recently'
                : _formatRelativeTime(posts[index].createdAt!),
            onEdit: () => _showCreatePost(editPost: posts[index]),
            onDelete: () => _deletePost(posts[index]),
            onTopicTap: (topic) => setState(() {
              _searchController.clear();
              _selectedTopic = topic;
            }),
          ),
          if (index != posts.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildStats() {
    final discussionCount = _posts
        .where((post) => post.category == 'Questions')
        .length;
    return WhiteCard(
      padding: const EdgeInsets.all(14),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.bar_chart_rounded, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Text(
                'Community Stats',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _CommunityStat(
                  icon: Icons.groups_outlined,
                  value: _memberCount?.toString() ?? '—',
                  label: 'Members',
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _CommunityStat(
                  icon: Icons.article_outlined,
                  value: _error == null ? '${_posts.length}' : '—',
                  label: 'Posts',
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _CommunityStat(
                  icon: Icons.chat_bubble_outline,
                  value: _error == null ? '$discussionCount' : '—',
                  label: 'Discussions',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return WhiteCard(
      padding: EdgeInsets.zero,
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CommunityPanelHeader(
            icon: Icons.bolt_rounded,
            title: 'Quick Actions',
          ),
          _quickAction(
            icon: Icons.help_outline_rounded,
            title: 'Ask a Question',
            category: 'Questions',
          ),
          _quickAction(
            icon: Icons.eco_outlined,
            title: 'Share an Experience',
            category: 'Experiences',
          ),
          _quickAction(
            icon: Icons.emoji_events_outlined,
            title: 'Post a Success Story',
            category: 'Success Stories',
          ),
        ],
      ),
    );
  }

  Widget _quickAction({
    required IconData icon,
    required String title,
    required String category,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _showCreatePost(initialCategory: category),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE6EEEA)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 21),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrendingTopics() {
    final topics = _popularTopics.entries.toList();
    return WhiteCard(
      padding: EdgeInsets.zero,
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CommunityPanelHeader(
            icon: Icons.local_fire_department_outlined,
            title: 'Trending Topics',
          ),
          if (topics.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Hashtags will appear here when farmers add them to posts.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            )
          else
            for (final entry in topics)
              InkWell(
                onTap: () => setState(() {
                  _searchController.clear();
                  _selectedTopic = _selectedTopic == entry.key
                      ? null
                      : entry.key;
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: Color(0xFFEAF0ED))),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.key,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _selectedTopic == entry.key
                                ? AppColors.primary
                                : AppColors.text,
                          ),
                        ),
                      ),
                      Text(
                        '${entry.value} ${entry.value == 1 ? 'post' : 'posts'}',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  String _formatRelativeTime(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.isNegative) {
      return 'just now';
    }
    if (diff.inDays > 0) {
      return '${diff.inDays} day${diff.inDays == 1 ? '' : 's'} ago';
    }
    if (diff.inHours > 0) {
      return '${diff.inHours} hour${diff.inHours == 1 ? '' : 's'} ago';
    }
    if (diff.inMinutes > 0) {
      return '${diff.inMinutes} minute${diff.inMinutes == 1 ? '' : 's'} ago';
    }
    return 'just now';
  }
}

class _CreateCommunityPostDialog extends StatefulWidget {
  const _CreateCommunityPostDialog({
    required this.initialCategory,
    required this.onSubmit,
    this.initialPost,
  });

  final String initialCategory;
  final CommunityPost? initialPost;
  final Future<CommunityPost> Function(
    String title,
    String content,
    String category, {
    SelectedImage? image,
  })
  onSubmit;

  @override
  State<_CreateCommunityPostDialog> createState() =>
      _CreateCommunityPostDialogState();
}

class _CreateCommunityPostDialogState
    extends State<_CreateCommunityPostDialog> {
  static const _maxImageBytes = 5 * 1024 * 1024;
  static const _allowedImageExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  late String _category =
      widget.initialPost?.category ?? widget.initialCategory;
  SelectedImage? _imageFile;
  Uint8List? _imageBytes;
  bool _submitting = false;
  bool _pickingImage = false;
  String? _submitError;
  String? _imageError;

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.initialPost?.title ?? '';
    _contentController.text = widget.initialPost?.content ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_submitting || _pickingImage) return;
    setState(() {
      _pickingImage = true;
      _imageError = null;
    });
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      );
      if (!mounted || file == null) return;

      final extension = file.extension?.toLowerCase();
      if (extension == null || !_allowedImageExtensions.contains(extension)) {
        setState(() => _imageError = 'Choose a JPG, JPEG, PNG, or WEBP image.');
        return;
      }
      final fileLength = file.lengthSync() ?? await file.length();
      if (!mounted) return;
      if (fileLength == null) {
        setState(
          () => _imageError = 'The selected image is empty or unreadable.',
        );
        return;
      }
      if (fileLength > _maxImageBytes) {
        setState(() => _imageError = 'Images must be 5 MB or smaller.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        setState(
          () => _imageError = 'The selected image is empty or unreadable.',
        );
        return;
      }
      if (bytes.length > _maxImageBytes) {
        setState(() => _imageError = 'Images must be 5 MB or smaller.');
        return;
      }
      if (!_matchesImageFormat(extension, bytes)) {
        setState(
          () => _imageError =
              'The selected file contents do not match its image format.',
        );
        return;
      }
      setState(() {
        _imageFile = SelectedImage(name: file.name, bytes: bytes);
        _imageBytes = bytes;
        _imageError = null;
      });
    } on Exception catch (error) {
      if (mounted) {
        setState(
          () => _imageError =
              'Could not open the image picker. Please try again. ($error)',
        );
      }
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  bool _matchesImageFormat(String extension, Uint8List bytes) {
    if (extension == 'jpg' || extension == 'jpeg') {
      return bytes.length >= 3 &&
          bytes[0] == 0xFF &&
          bytes[1] == 0xD8 &&
          bytes[2] == 0xFF;
    }
    if (extension == 'png') {
      return bytes.length >= 8 &&
          bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4E &&
          bytes[3] == 0x47 &&
          bytes[4] == 0x0D &&
          bytes[5] == 0x0A &&
          bytes[6] == 0x1A &&
          bytes[7] == 0x0A;
    }
    return extension == 'webp' &&
        bytes.length >= 12 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP';
  }

  void _removeImage() {
    if (_submitting) return;
    setState(() {
      _imageFile = null;
      _imageBytes = null;
      _imageError = null;
    });
  }

  Future<void> _submit() async {
    if (_submitting ||
        _pickingImage ||
        _formKey.currentState?.validate() != true) {
      return;
    }
    setState(() {
      _submitting = true;
      _submitError = null;
    });

    try {
      await widget.onSubmit(
        _titleController.text.trim(),
        _contentController.text.trim(),
        _category,
        image: _imageFile,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = e.toString();
      });
    }
  }

  Widget _buildAttachment() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.mintSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDCEAE1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _submitting || _pickingImage ? null : _pickImage,
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 19),
                label: Text(
                  _imageFile == null ? 'Attach Image' : 'Replace Image',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: const StadiumBorder(),
                ),
              ),
              const Text(
                'JPG, PNG, or WEBP · max 5 MB',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],
          ),
          if (_pickingImage) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
            const SizedBox(height: 4),
            const Text(
              'Opening image picker…',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ],
          if (_imageBytes != null && _imageFile != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.memory(
                  _imageBytes!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const ColoredBox(
                        color: AppColors.mint,
                        child: Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.image_outlined,
                  size: 17,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _imageFile!.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.forest,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _submitting ? null : _removeImage,
                  icon: const Icon(Icons.delete_outline, size: 17),
                  label: const Text('Remove'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ],
          if (_imageError != null) ...[
            const SizedBox(height: 6),
            Text(
              _imageError!,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Expanded(
            child: Text(
              widget.initialPost == null
                  ? 'Create a community post'
                  : 'Edit community post',
            ),
          ),
          IconButton(
            tooltip: 'Close',
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  items: const [
                    DropdownMenuItem(
                      value: 'Questions',
                      child: Text('Questions'),
                    ),
                    DropdownMenuItem(
                      value: 'Experiences',
                      child: Text('Experiences'),
                    ),
                    DropdownMenuItem(
                      value: 'Success Stories',
                      child: Text('Success Stories'),
                    ),
                    DropdownMenuItem(
                      value: 'Announcements',
                      child: Text('Announcements'),
                    ),
                  ],
                  onChanged: _submitting
                      ? null
                      : (value) =>
                            setState(() => _category = value ?? 'Questions'),
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleController,
                  maxLength: 120,
                  enabled: !_submitting,
                  decoration: const InputDecoration(labelText: 'Post title'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a title.'
                      : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _contentController,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: 4000,
                  enabled: !_submitting,
                  decoration: const InputDecoration(
                    labelText: 'Share your question or experience',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter post content.'
                      : null,
                ),
                const SizedBox(height: 4),
                _buildAttachment(),
                if (_submitting) ...[
                  const SizedBox(height: 10),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 4),
                  Text(
                    _imageFile == null
                        ? widget.initialPost == null
                              ? 'Publishing post…'
                              : 'Saving changes…'
                        : widget.initialPost == null
                        ? 'Publishing post and uploading image…'
                        : 'Saving changes and uploading image…',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
                if (_submitError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _submitError!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting || _pickingImage ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.initialPost == null ? 'Publish' : 'Save Changes'),
        ),
      ],
    );
  }
}

class _CommunityStat extends StatelessWidget {
  const _CommunityStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F8F6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, size: 19, color: AppColors.primary),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _CommunityPanelHeader extends StatelessWidget {
  const _CommunityPanelHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
      decoration: const BoxDecoration(
        color: Color(0xFFE6F3EB),
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _CommunityCard extends StatelessWidget {
  const _CommunityCard({
    required this.post,
    required this.timestamp,
    required this.onEdit,
    required this.onDelete,
    required this.onTopicTap,
  });

  final CommunityPost post;
  final String timestamp;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<String> onTopicTap;

  @override
  Widget build(BuildContext context) {
    final name = (post.fullName ?? '').trim();
    final avatarLetter = name.isEmpty
        ? 'F'
        : String.fromCharCode(name.runes.first).toUpperCase();
    final tags = RegExp(r'#[A-Za-z0-9_]+')
        .allMatches('${post.title} ${post.content}')
        .map((match) => match.group(0)!)
        .toSet()
        .toList();

    return WhiteCard(
      radius: 16,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.mint,
                child: Text(
                  avatarLetter,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          name.isEmpty ? 'Community member' : name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.mint,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            post.userType ?? 'Farmer',
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      timestamp,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (post.category != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F7F3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    post.category!,
                    style: const TextStyle(
                      color: AppColors.forest,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (post.isOwner)
                PopupMenuButton<String>(
                  tooltip: 'Post options',
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'delete') onDelete();
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Edit post'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(Icons.delete_outline),
                        title: Text('Delete post'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            post.title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            post.content,
            style: const TextStyle(height: 1.5, color: AppColors.text),
          ),
          if (post.imageUrl != null && post.imageUrl!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            _CommunityPostImage(imageUrl: post.imageUrl!),
          ],
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final tag in tags)
                  ActionChip(
                    label: Text(tag),
                    labelStyle: const TextStyle(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    backgroundColor: AppColors.mintSoft,
                    side: BorderSide.none,
                    onPressed: () => onTopicTap(tag),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFE6EEEA)),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.forum_outlined,
                size: 17,
                color: AppColors.primary,
              ),
              const SizedBox(width: 7),
              Text(
                post.category ?? 'Community post',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CommunityPostImage extends StatelessWidget {
  const _CommunityPostImage({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = context.read<AuthService>().api.resolveUrl(imageUrl);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Material(
          color: AppColors.mint,
          child: InkWell(
            onTap: () => showDialog<void>(
              context: context,
              builder: (dialogContext) => Dialog(
                insetPadding: const EdgeInsets.all(20),
                child: Stack(
                  children: [
                    InteractiveViewer(
                      child: Image.network(
                        resolvedUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const _CommunityImageUnavailable(),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: IconButton.filledTonal(
                        tooltip: 'Close image preview',
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            child: Image.network(
              resolvedUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const _CommunityImageUnavailable(),
            ),
          ),
        ),
      ),
    );
  }
}

class _CommunityImageUnavailable extends StatelessWidget {
  const _CommunityImageUnavailable();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.mint,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.image_not_supported_outlined, color: AppColors.muted),
            SizedBox(height: 6),
            Text(
              'Image unavailable',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  static const _savedPrefix = 'agriassist_saved_alerts';
  static const _dateFilters = ['All Time', 'Today', 'This Week', 'This Month'];

  final _searchController = TextEditingController();
  List<AlertInfo> _alerts = const [];
  Set<int> _savedAlertIds = {};
  String _selectedSeverity = 'All Types';
  String _selectedDate = 'All Time';
  bool _loading = true;
  bool _savedLoaded = false;
  bool _gridView = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    _loadSaved();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _savedKey {
    final userId = context.read<AuthService>().user?.id;
    return '$_savedPrefix.${userId ?? 'guest'}';
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthService>();
    try {
      final items = await auth.api.alerts();
      if (mounted) {
        setState(() {
          _alerts = items;
          if (_selectedSeverity != 'All Types' &&
              !items.any(
                (alert) =>
                    alert.severity.toLowerCase() ==
                    _selectedSeverity.toLowerCase(),
              )) {
            _selectedSeverity = 'All Types';
          }
        });
      }
    } on Exception catch (e) {
      if (mounted) {
        setState(() {
          _alerts = const [];
          _error = e.toString();
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs
          .getStringList(_savedKey)
          ?.map(int.tryParse)
          .whereType<int>()
          .toSet();
      if (mounted) setState(() => _savedAlertIds = saved ?? {});
    } on Exception catch (error) {
      if (mounted) _showMessage('Could not load saved alerts: $error');
    } finally {
      if (mounted) setState(() => _savedLoaded = true);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleSaved(AlertInfo alert) async {
    if (!_savedLoaded) return;
    final previous = Set<int>.from(_savedAlertIds);
    final next = Set<int>.from(_savedAlertIds);
    if (!next.add(alert.id)) next.remove(alert.id);
    setState(() => _savedAlertIds = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setStringList(
        _savedKey,
        next.map((id) => id.toString()).toList()..sort(),
      );
      if (!saved) throw StateError('Storage did not confirm the update.');
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _savedAlertIds = previous);
      _showMessage('Could not update saved alerts: $error');
    }
  }

  List<String> get _availableSeverities {
    final values =
        _alerts
            .map((alert) => alert.severity.trim())
            .where((severity) => severity.isNotEmpty)
            .toSet()
            .toList()
          ..sort((a, b) => a.toUpperCase().compareTo(b.toUpperCase()));
    return ['All Types', ...values];
  }

  List<AlertInfo> get _filteredAlerts {
    final query = _searchController.text.trim().toLowerCase();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final monthStart = DateTime(now.year, now.month);

    final results =
        _alerts.where((alert) {
          final severityMatches =
              _selectedSeverity == 'All Types' ||
              alert.severity.toLowerCase() == _selectedSeverity.toLowerCase();
          if (!severityMatches) return false;

          final date = alert.createdAt?.toLocal();
          final dateMatches = switch (_selectedDate) {
            'Today' =>
              date != null &&
                  !date.isBefore(today) &&
                  date.isBefore(today.add(const Duration(days: 1))),
            'This Week' =>
              date != null && !date.isBefore(weekStart) && !date.isAfter(now),
            'This Month' =>
              date != null && !date.isBefore(monthStart) && !date.isAfter(now),
            _ => true,
          };
          if (!dateMatches) return false;

          if (query.isEmpty) return true;
          return '${alert.title} ${alert.content} ${alert.severity}'
              .toLowerCase()
              .contains(query);
        }).toList()..sort((a, b) {
          final aDate = a.createdAt;
          final bDate = b.createdAt;
          if (aDate == null) return bDate == null ? 0 : 1;
          if (bDate == null) return -1;
          return bDate.compareTo(aDate);
        });
    return results;
  }

  DateTime? get _latestDate {
    if (_alerts.isEmpty) return null;
    DateTime? latest;
    for (final alert in _alerts) {
      final date = alert.createdAt;
      if (date != null && (latest == null || date.isAfter(latest))) {
        latest = date;
      }
    }
    return latest;
  }

  Color _severityColor(String severity) {
    switch (severity.toUpperCase()) {
      case 'INFO':
        return AppColors.primary;
      case 'WARNING':
      case 'MEDIUM':
        return const Color(0xFFE58A00);
      case 'IMPORTANT':
      case 'HIGH':
        return const Color(0xFFD83A32);
      case 'CRITICAL':
        return const Color(0xFF8F1515);
      default:
        return AppColors.forest;
    }
  }

  String _imageForAlert(AlertInfo alert) {
    final text = '${alert.title} ${alert.content}'.toLowerCase();
    if (text.contains('planthopper') ||
        text.contains('leafhopper') ||
        text.contains('rice bug')) {
      return 'assets/images/rice_pest_hero.png';
    }
    return 'assets/images/rice_field_background.png';
  }

  void _showAlertDetails(AlertInfo alert) {
    final date = alert.createdAt?.toLocal();
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620, maxHeight: 760),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: SizedBox(
                  height: 220,
                  child: SafeAssetImage(_imageForAlert(alert)),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _AlertSeverityBadge(
                        severity: alert.severity,
                        color: _severityColor(alert.severity),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        alert.title,
                        style: const TextStyle(
                          color: AppColors.forest,
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        alert.content,
                        style: const TextStyle(height: 1.6, fontSize: 15),
                      ),
                      if (date != null) ...[
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 17,
                              color: AppColors.muted,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              DateFormat('MMM d, yyyy • h:mm a').format(date),
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Pest Alerts',
      icon: Icons.notifications_outlined,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _AlertBanner(),
                const SizedBox(height: 14),
                _buildStatistics(wide),
                const SizedBox(height: 14),
                _buildControls(),
                const SizedBox(height: 14),
                _buildAlertResults(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatistics(bool wide) {
    final latest = _latestDate;
    final highRiskCount = _alerts.where((alert) {
      final value = alert.severity.toUpperCase();
      return value == 'HIGH' || value == 'IMPORTANT' || value == 'CRITICAL';
    }).length;
    final stats = [
      _AlertStatData(
        icon: Icons.notifications_none_rounded,
        value: _error == null && !_loading ? '${_alerts.length}' : '—',
        label: 'Active Alerts',
      ),
      _AlertStatData(
        icon: Icons.warning_amber_rounded,
        value: '—',
        label: 'High Risk Areas',
        sublabel: _loading
            ? 'Loading alert data'
            : _error != null
            ? 'Alert data unavailable'
            : highRiskCount > 0
            ? '$highRiskCount high-severity alerts'
            : 'No high-severity alerts',
      ),
      const _AlertStatData(
        icon: Icons.location_on_outlined,
        value: '—',
        label: 'Affected Barangays',
        sublabel: 'Location data unavailable',
      ),
      _AlertStatData(
        icon: Icons.calendar_month_outlined,
        value: _loading || latest == null
            ? '—'
            : DateFormat('MMM d, yyyy').format(latest),
        label: 'Last Updated',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900 ? 4 : 2;
        final itemWidth = (constraints.maxWidth - (columns - 1) * 10) / columns;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final stat in stats)
              SizedBox(
                width: itemWidth,
                child: _AlertStatCard(data: stat, compact: !wide),
              ),
          ],
        );
      },
    );
  }

  Widget _buildControls() {
    final severities = _availableSeverities;
    final viewButtons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filled(
          tooltip: 'Grid view',
          onPressed: () => setState(() => _gridView = true),
          style: IconButton.styleFrom(
            backgroundColor: _gridView ? AppColors.primary : Colors.white,
            foregroundColor: _gridView ? Colors.white : AppColors.forest,
          ),
          icon: const Icon(Icons.grid_view_rounded),
        ),
        IconButton(
          tooltip: 'List view',
          onPressed: () => setState(() => _gridView = false),
          style: IconButton.styleFrom(
            backgroundColor: !_gridView ? AppColors.primary : Colors.white,
            foregroundColor: !_gridView ? Colors.white : AppColors.forest,
          ),
          icon: const Icon(Icons.view_list_rounded),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;
        final search = TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search alerts, e.g. planthopper, outbreak...',
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE3ECE7)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE3ECE7)),
            ),
          ),
        );
        final typeFilter = DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: severities.contains(_selectedSeverity)
              ? _selectedSeverity
              : 'All Types',
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.sell_outlined),
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
          items: [
            const DropdownMenuItem(
              value: 'All Types',
              child: Text('All Types'),
            ),
            for (final severity in severities.skip(1))
              DropdownMenuItem(value: severity, child: Text(severity)),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _selectedSeverity = value);
          },
        );
        final dateFilter = DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _selectedDate,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.calendar_today_outlined),
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
          items: [
            for (final date in _dateFilters)
              DropdownMenuItem(value: date, child: Text(date)),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _selectedDate = value);
          },
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              search,
              const SizedBox(height: 8),
              if (constraints.maxWidth >= 600)
                Row(
                  children: [
                    Expanded(child: typeFilter),
                    const SizedBox(width: 8),
                    Expanded(child: dateFilter),
                  ],
                )
              else ...[
                typeFilter,
                const SizedBox(height: 8),
                dateFilter,
              ],
              Align(alignment: Alignment.centerRight, child: viewButtons),
            ],
          );
        }

        return Row(
          children: [
            Expanded(flex: 5, child: search),
            const SizedBox(width: 10),
            SizedBox(width: 160, child: typeFilter),
            const SizedBox(width: 10),
            SizedBox(width: 160, child: dateFilter),
            const SizedBox(width: 8),
            viewButtons,
          ],
        );
      },
    );
  }

  Widget _buildAlertResults() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return WhiteCard(
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              color: AppColors.warning,
              size: 34,
            ),
            const SizedBox(height: 8),
            const Text(
              'Pest alerts could not be loaded.',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 5),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    final alerts = _filteredAlerts;
    if (alerts.isEmpty) {
      final hasFilters =
          _searchController.text.isNotEmpty ||
          _selectedSeverity != 'All Types' ||
          _selectedDate != 'All Time';
      return WhiteCard(
        child: Column(
          children: [
            const Icon(
              Icons.notifications_off_outlined,
              color: AppColors.primary,
              size: 38,
            ),
            const SizedBox(height: 8),
            Text(
              hasFilters
                  ? 'No alerts match your search or filters.'
                  : 'There are no active pest alerts.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (hasFilters)
              TextButton(
                onPressed: () => setState(() {
                  _searchController.clear();
                  _selectedSeverity = 'All Types';
                  _selectedDate = 'All Time';
                }),
                child: const Text('Clear filters'),
              ),
          ],
        ),
      );
    }

    if (!_gridView) {
      return Column(
        children: [
          for (var index = 0; index < alerts.length; index++) ...[
            _AlertCard(
              alert: alerts[index],
              grid: false,
              saved: _savedAlertIds.contains(alerts[index].id),
              color: _severityColor(alerts[index].severity),
              imagePath: _imageForAlert(alerts[index]),
              onBookmark: () => _toggleSaved(alerts[index]),
              onDetails: () => _showAlertDetails(alerts[index]),
            ),
            if (index != alerts.length - 1) const SizedBox(height: 12),
          ],
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050 ? 2 : 1;
        final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final alert in alerts)
              SizedBox(
                width: width,
                child: _AlertCard(
                  alert: alert,
                  grid: true,
                  saved: _savedAlertIds.contains(alert.id),
                  color: _severityColor(alert.severity),
                  imagePath: _imageForAlert(alert),
                  onBookmark: () => _toggleSaved(alert),
                  onDetails: () => _showAlertDetails(alert),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AlertStatData {
  const _AlertStatData({
    required this.icon,
    required this.value,
    required this.label,
    this.sublabel,
  });

  final IconData icon;
  final String value;
  final String label;
  final String? sublabel;
}

class _AlertStatCard extends StatelessWidget {
  const _AlertStatCard({required this.data, required this.compact});

  final _AlertStatData data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF4EF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: Color(0xFFD5EDE0),
              shape: BoxShape.circle,
            ),
            child: Icon(data.icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  data.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 17 : 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  data.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                if (data.sublabel != null)
                  Text(
                    data.sublabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.muted, fontSize: 9),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        return ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: compact ? 205 : 145,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const SafeAssetImage(
                  'assets/images/rice_pest_hero.png',
                  fit: BoxFit.cover,
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xEC003A20),
                        Color(0xC4004825),
                        Color(0x10002A17),
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 18 : 24,
                    vertical: 16,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rice Pest Alerts',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 23 : 27,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Stay updated on pest outbreaks, risks, and important advisories for your rice fields.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 12 : 14,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: 62,
                        height: 3,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD83D),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AlertSeverityBadge extends StatelessWidget {
  const _AlertSeverityBadge({required this.severity, required this.color});

  final String severity;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        severity.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.alert,
    required this.grid,
    required this.saved,
    required this.color,
    required this.imagePath,
    required this.onBookmark,
    required this.onDetails,
  });

  final AlertInfo alert;
  final bool grid;
  final bool saved;
  final Color color;
  final String imagePath;
  final VoidCallback onBookmark;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final date = alert.createdAt?.toLocal();
    return WhiteCard(
      radius: 16,
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 480;
          final imageWidth = grid
              ? (constraints.maxWidth * 0.34).clamp(115.0, 175.0).toDouble()
              : (constraints.maxWidth * 0.2).clamp(145.0, 200.0).toDouble();
          final imageHeight = grid ? 132.0 : 112.0;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: compact ? 88 : imageWidth,
                  height: compact ? 90 : imageHeight,
                  child: SafeAssetImage(imagePath, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          margin: const EdgeInsets.only(top: 5, right: 8),
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            alert.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: saved ? 'Remove saved alert' : 'Save alert',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 32,
                            height: 32,
                          ),
                          onPressed: onBookmark,
                          icon: Icon(
                            saved
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            color: saved ? AppColors.primary : AppColors.forest,
                            size: 21,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _AlertSeverityBadge(severity: alert.severity, color: color),
                    const SizedBox(height: 7),
                    Text(
                      alert.content,
                      maxLines: grid ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        height: 1.4,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (date != null)
                          _AlertMeta(
                            icon: Icons.calendar_today_outlined,
                            label: DateFormat('MMM d, yyyy').format(date),
                          ),
                        if (date != null)
                          _AlertMeta(
                            icon: Icons.access_time,
                            label: DateFormat('h:mm a').format(date),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: onDetails,
                        icon: const Icon(Icons.arrow_forward, size: 16),
                        label: const Text('View Details'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AlertMeta extends StatelessWidget {
  const _AlertMeta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.forest),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();
  List<IdentificationRecord> _items = const [];
  String _dateFilter = 'All Time';
  String _pestFilter = 'All Pests';
  bool _gridView = false;
  bool _loading = true;
  String? _error;
  final Set<int> _deletingIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool showLoading = true}) async {
    if (mounted) {
      setState(() {
        if (showLoading) _loading = true;
        _error = null;
      });
    }
    final auth = context.read<AuthService>();
    try {
      final items = await auth.api.history();
      if (mounted) setState(() => _items = items);
    } on ApiException catch (error) {
      if (error.status == 401) {
        await auth.logout();
        if (mounted) context.go('/login');
      }
      if (mounted) setState(() => _error = error.toString());
    } on Exception catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _pestName(IdentificationRecord item) =>
      item.commonName?.trim().isNotEmpty == true
      ? item.commonName!.trim()
      : item.predictedLabel;

  List<String> get _pestNames =>
      _items.map(_pestName).toSet().toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

  List<IdentificationRecord> get _filteredItems {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final query = _searchController.text.trim().toLowerCase();
    return _items.where((item) {
      final date = item.createdAt?.toLocal();
      final matchesDate = switch (_dateFilter) {
        'Today' => date != null && !date.isBefore(startOfToday),
        'This Week' =>
          date != null && !date.isBefore(now.subtract(const Duration(days: 7))),
        'This Month' =>
          date != null && date.year == now.year && date.month == now.month,
        _ => true,
      };
      final matchesPest =
          _pestFilter == 'All Pests' || _pestName(item) == _pestFilter;
      final matchesSearch =
          query.isEmpty ||
          _pestName(item).toLowerCase().contains(query) ||
          item.predictedLabel.toLowerCase().contains(query);
      return matchesDate && matchesPest && matchesSearch;
    }).toList();
  }

  int get _pestTypeCount => _items.map(_pestName).toSet().length;

  double? get _averageConfidence => _items.isEmpty
      ? null
      : _items.fold<double>(0, (total, item) => total + item.confidence) /
            _items.length;

  int get _thisMonthCount {
    final now = DateTime.now();
    return _items.where((item) {
      final date = item.createdAt?.toLocal();
      return date != null && date.year == now.year && date.month == now.month;
    }).length;
  }

  Future<void> _confirmDelete(IdentificationRecord item) async {
    if (_deletingIds.contains(item.id)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Identification History?'),
        content: const Text(
          'Are you sure you want to permanently delete this identification record? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _deletingIds.contains(item.id)) {
      return;
    }

    setState(() => _deletingIds.add(item.id));
    final auth = context.read<AuthService>();
    try {
      await auth.api.deleteHistory(item.id);
      if (!mounted) return;
      setState(() {
        _items = _items.where((record) => record.id != item.id).toList();
        _deletingIds.remove(item.id);
        if (_pestFilter != 'All Pests' &&
            !_items.any((record) => _pestName(record) == _pestFilter)) {
          _pestFilter = 'All Pests';
        }
      });
      await _load(showLoading: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Identification history deleted.')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _deletingIds.remove(item.id));
      if (error.status == 401) {
        await auth.logout();
        if (mounted) context.go('/login');
      }
      if (!mounted) return;
      final message = switch (error.status) {
        401 => 'Your session expired. Please sign in again.',
        403 => 'You are not allowed to delete this identification.',
        404 => 'This identification was not found. Refreshing your history.',
        _ => 'Could not delete identification: $error',
      };
      if (error.status == 404) await _load(showLoading: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _deletingIds.remove(item.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete identification: $error')),
      );
    }
  }

  void _showDetails(IdentificationRecord item) {
    final pest = pestAssetFor(
      item.slug ?? item.commonName ?? item.predictedLabel,
    );
    final date = item.createdAt?.toLocal();
    final auth = context.read<AuthService>();
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620, maxHeight: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(Icons.history, color: AppColors.primary),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Identification Details',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    height: 230,
                    width: double.infinity,
                    child: _historyImage(item, auth, pest),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _pestName(item),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forest,
                  ),
                ),
                if (pest != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    pest.scientific,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 15),
                _historyDetailRow(
                  Icons.track_changes,
                  'Confidence',
                  '${item.confidence.toStringAsFixed(1)}%',
                ),
                _historyDetailRow(
                  Icons.calendar_today_outlined,
                  'Identified',
                  date == null
                      ? 'Date unavailable'
                      : DateFormat('MMM d, yyyy • h:mm a').format(date),
                ),
                _historyDetailRow(
                  Icons.science_outlined,
                  'Prediction',
                  item.predictedLabel,
                ),
                if (item.management?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Management Information',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  Text(item.management!),
                ],
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Identification History',
      icon: Icons.history,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 720;
          final statsColumns = constraints.maxWidth < 820 ? 2 : 4;
          return Column(
            children: [
              _historyBanner(compact),
              const SizedBox(height: 14),
              _historyStatistics(statsColumns, compact),
              const SizedBox(height: 14),
              _historyControls(compact),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? _historyMessage(
                        icon: Icons.cloud_off_outlined,
                        message: _error!,
                        action: TextButton.icon(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try again'),
                        ),
                      )
                    : _items.isEmpty
                    ? _historyMessage(
                        icon: Icons.history,
                        message: 'No identification history yet.',
                        detail: 'Your completed pest identifications will appear here.',
                      )
                    : _filteredItems.isEmpty
                    ? _historyMessage(
                        icon: Icons.search_off,
                        message: 'No matching identifications found.',
                        detail: 'Try adjusting your search or filters.',
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: _gridView
                            ? _historyGrid(_filteredItems, constraints.maxWidth)
                            : _historyList(_filteredItems),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _historyBanner(bool compact) => Container(
    height: compact ? 128 : 120,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      image: const DecorationImage(
        image: AssetImage('assets/images/rice_field_background.png'),
        fit: BoxFit.cover,
        colorFilter: ColorFilter.mode(Color(0xB9004825), BlendMode.darken),
      ),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Identification History',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 18 : 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'View and manage your past pest identifications.',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.white, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Container(width: 62, height: 3, color: const Color(0xFFE2C744)),
        ],
      ),
    ),
  );

  Widget _historyStatistics(int columns, bool compact) {
    final stats = [
      (
        icon: Icons.layers_outlined,
        value: '${_items.length}',
        label: 'Total Identifications',
      ),
      (
        icon: Icons.bug_report_outlined,
        value: '$_pestTypeCount',
        label: 'Pest Types Detected',
      ),
      (
        icon: Icons.verified_user_outlined,
        value: _averageConfidence == null
            ? '—'
            : '${_averageConfidence!.toStringAsFixed(1)}%',
        label: 'Average Confidence',
      ),
      (
        icon: Icons.calendar_month_outlined,
        value: '$_thisMonthCount',
        label: 'This Month',
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) => GridView.count(
        crossAxisCount: columns,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: compact ? 2.5 : 2.65,
        children: [
          for (final stat in stats)
            Container(
              padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF5EE),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                children: [
                  Container(
                    width: compact ? 38 : 44,
                    height: compact ? 38 : 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8F1E2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(stat.icon, color: AppColors.primary, size: 23),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          stat.value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compact ? 17 : 20,
                            fontWeight: FontWeight.w800,
                            color: Colors.black87,
                          ),
                        ),
                        Text(
                          stat.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compact ? 10 : 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _historyControls(bool compact) {
    final pestItems = ['All Pests', ..._pestNames];
    final queryField = TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(
        hintText: 'Search history (e.g., pest name)...',
        prefixIcon: Icon(Icons.search),
        isDense: true,
      ),
    );
    final dateDropdown = _historyDropdown(
      value: _dateFilter,
      values: const ['All Time', 'Today', 'This Week', 'This Month'],
      icon: Icons.calendar_month_outlined,
      onChanged: (value) => setState(() => _dateFilter = value),
    );
    final pestDropdown = _historyDropdown(
      value: _pestFilter,
      values: pestItems,
      icon: Icons.sell_outlined,
      onChanged: (value) => setState(() => _pestFilter = value),
    );
    final viewButtons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _historyViewButton(Icons.grid_view_rounded, true),
        const SizedBox(width: 6),
        _historyViewButton(Icons.view_list_rounded, false),
      ],
    );
    if (compact) {
      return Column(
        children: [
          queryField,
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: dateDropdown),
              const SizedBox(width: 8),
              Expanded(child: pestDropdown),
            ],
          ),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerRight, child: viewButtons),
        ],
      );
    }
    return Row(
      children: [
        Expanded(flex: 5, child: queryField),
        const SizedBox(width: 10),
        SizedBox(width: 175, child: dateDropdown),
        const SizedBox(width: 10),
        SizedBox(width: 210, child: pestDropdown),
        const SizedBox(width: 10),
        viewButtons,
      ],
    );
  }

  Widget _historyDropdown({
    required String value,
    required List<String> values,
    required IconData icon,
    required ValueChanged<String> onChanged,
  }) => DropdownButtonFormField<String>(
    key: ValueKey('${values.join('|')}::$value'),
    initialValue: values.contains(value) ? value : values.first,
    isExpanded: true,
    decoration: InputDecoration(
      prefixIcon: Icon(icon, size: 19),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      isDense: true,
    ),
    items: values
        .map(
          (entry) => DropdownMenuItem(
            value: entry,
            child: Text(entry, overflow: TextOverflow.ellipsis),
          ),
        )
        .toList(),
    onChanged: (selection) {
      if (selection != null) onChanged(selection);
    },
  );

  Widget _historyViewButton(IconData icon, bool grid) => IconButton(
    tooltip: grid ? 'Grid View' : 'List View',
    onPressed: () => setState(() => _gridView = grid),
    style: IconButton.styleFrom(
      backgroundColor: _gridView == grid ? AppColors.primary : Colors.white,
      foregroundColor: _gridView == grid ? Colors.white : AppColors.forest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    icon: Icon(icon),
  );

  Widget _historyList(List<IdentificationRecord> items) => ListView.separated(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.only(bottom: 12),
    itemCount: items.length,
    separatorBuilder: (_, _) => const SizedBox(height: 8),
    itemBuilder: (context, index) => _historyRecordCard(items[index]),
  );

  Widget _historyGrid(List<IdentificationRecord> items, double width) {
    final columns = width >= 900 ? 2 : 1;
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 12),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 210,
      ),
      itemBuilder: (context, index) => _historyRecordCard(items[index]),
    );
  }

  Widget _historyRecordCard(IdentificationRecord item) {
    final pest = pestAssetFor(
      item.slug ?? item.commonName ?? item.predictedLabel,
    );
    final date = item.createdAt?.toLocal();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 560;
          final image = ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: narrow ? 78 : 120,
              height: narrow ? 72 : 72,
              child: _historyImage(item, context.read<AuthService>(), pest),
            ),
          );
          final detail = Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _pestName(item),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.black87,
                  ),
                ),
                if (pest != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    pest.scientific,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontStyle: FontStyle.italic,
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: 5),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 15,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        date == null
                            ? 'Date unavailable'
                            : DateFormat('yyyy-MM-dd HH:mm:ss').format(date),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
          final confidence = Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFFE1F4E9),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.track_changes,
                  color: AppColors.primary,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  '${item.confidence.toStringAsFixed(1)}% Confidence',
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          );
          final actions = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton.icon(
                onPressed: () => _showDetails(item),
                icon: const Icon(Icons.arrow_forward, size: 17),
                label: const Text('View Details'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Delete History',
                onPressed: _deletingIds.contains(item.id)
                    ? null
                    : () => _confirmDelete(item),
                icon: _deletingIds.contains(item.id)
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_outline),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.forest,
                  side: const BorderSide(color: Color(0xFFDCE6E0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          );
          if (narrow) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [image, const SizedBox(width: 11), detail]),
                const SizedBox(height: 8),
                confidence,
                const SizedBox(height: 8),
                Align(alignment: Alignment.centerRight, child: actions),
              ],
            );
          }
          return Row(
            children: [
              image,
              const SizedBox(width: 15),
              detail,
              const SizedBox(width: 12),
              confidence,
              const SizedBox(width: 12),
              actions,
            ],
          );
        },
      ),
    );
  }

  Widget _historyImage(
    IdentificationRecord item,
    AuthService auth,
    PestAsset? pest,
  ) {
    final filename = item.imageFilename;
    final fallback = pest?.asset ?? 'assets/images/rice_field_background.png';
    if (filename == null || filename.isEmpty) return SafeAssetImage(fallback);
    return Image.network(
      auth.api.resolveUrl(
        filename.startsWith('/') ? filename : '/uploads/$filename',
      ),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => SafeAssetImage(fallback),
    );
  }

  Widget _historyMessage({
    required IconData icon,
    required String message,
    String? detail,
    Widget? action,
  }) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 36, color: AppColors.primary),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          if (detail != null) ...[
            const SizedBox(height: 5),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 12), action],
        ],
      ),
    ),
  );
}

Widget _historyDetailRow(IconData icon, String label, String value) => Padding(
  padding: const EdgeInsets.only(top: 10),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: AppColors.primary),
      const SizedBox(width: 9),
      SizedBox(
        width: 94,
        child: Text(label, style: const TextStyle(color: AppColors.muted)),
      ),
      Expanded(
        child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    ],
  ),
);

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _savedTipsPrefix = 'agriassist_saved_tips';
  static const _preferenceDefaults = <String, bool>{
    'pest_alert_notifications': true,
    'agricultural_tips_updates': true,
    'community_activity': false,
  };

  Map<String, dynamic> _activity = const {};
  Map<String, bool> _preferences = Map.of(_preferenceDefaults);
  int _savedTips = 0;
  bool _loading = true;
  bool _photoUploading = false;
  String? _loadingError;
  String? _savingPreference;
  Uint8List? _photoPreview;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() {
      _loading = true;
      _loadingError = null;
    });
    final auth = context.read<AuthService>();
    try {
      final results = await Future.wait([
        auth.api.profileStats(),
        auth.api.notificationPreferences(),
      ]);
      final prefs = await SharedPreferences.getInstance();
      final savedTips =
          prefs
              .getStringList('$_savedTipsPrefix.${auth.user?.id ?? 'guest'}')
              ?.length ??
          0;
      if (!mounted) return;
      setState(() {
        _activity = results[0];
        final storedPreferences = results[1];
        _preferences = {
          for (final key in _preferenceDefaults.keys)
            key: storedPreferences[key] as bool? ?? _preferenceDefaults[key]!,
        };
        _savedTips = savedTips;
      });
    } on Exception catch (error) {
      if (mounted) setState(() => _loadingError = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String value, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        backgroundColor: error ? AppColors.danger : AppColors.primary,
      ),
    );
  }

  Future<AppUser> _saveUser({
    String? fullName,
    String? email,
    String? location,
  }) async {
    final current = context.read<AuthService>().user!;
    final updated = await context.read<AuthService>().api.updateProfile({
      'full_name': fullName ?? current.fullName,
      'username': current.username,
      'email': email ?? current.email,
      'location': location ?? current.location,
    });
    if (!mounted) throw StateError('Profile screen is no longer available.');
    context.read<AuthService>().replaceUser(updated);
    return updated;
  }

  Future<void> _editProfile() async {
    final user = context.read<AuthService>().user;
    if (user == null) return;
    final name = TextEditingController(text: user.fullName);
    final location = TextEditingController(text: user.location);
    final formKey = GlobalKey<FormState>();
    var saving = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Update Profile'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter your full name'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: location,
                  decoration: const InputDecoration(labelText: 'Location'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter your location'
                      : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        await _saveUser(
                          fullName: name.text.trim(),
                          location: location.text.trim(),
                        );
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                          _message('Profile updated.');
                        }
                      } on Exception catch (error) {
                        if (dialogContext.mounted) {
                          setDialogState(() => saving = false);
                          _message(
                            'Could not update profile: $error',
                            error: true,
                          );
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    location.dispose();
  }

  Future<void> _editEmail() async {
    final user = context.read<AuthService>().user;
    if (user == null) return;
    final email = TextEditingController(text: user.email);
    final formKey = GlobalKey<FormState>();
    var saving = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Update Email'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email Address'),
              validator: (value) {
                final candidate = value?.trim() ?? '';
                return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(candidate)
                    ? null
                    : 'Enter a valid email address';
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        await _saveUser(email: email.text.trim());
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                          _message(
                            'Email updated. Email verification is not supported by this service.',
                          );
                        }
                      } on Exception catch (error) {
                        if (dialogContext.mounted) {
                          setDialogState(() => saving = false);
                          _message(
                            'Could not update email: $error',
                            error: true,
                          );
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
    email.dispose();
  }

  Future<void> _editLocation() async {
    final user = context.read<AuthService>().user;
    if (user == null) return;
    final location = TextEditingController(text: user.location);
    final formKey = GlobalKey<FormState>();
    var saving = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Update Location'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: location,
              decoration: const InputDecoration(labelText: 'Location'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter your location'
                  : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        await _saveUser(location: location.text.trim());
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                          _message('Location updated.');
                        }
                      } on Exception catch (error) {
                        if (dialogContext.mounted) {
                          setDialogState(() => saving = false);
                          _message(
                            'Could not update location: $error',
                            error: true,
                          );
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
    location.dispose();
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final password = TextEditingController();
    final confirmation = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var saving = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Change Password'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: current,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current Password',
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Enter your current password'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New Password'),
                  validator: (value) => value == null || value.length < 8
                      ? 'Use at least 8 characters'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: confirmation,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm New Password',
                  ),
                  validator: (value) =>
                      value != password.text ? 'Passwords do not match' : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        await context.read<AuthService>().api.changePassword(
                          current.text,
                          password.text,
                        );
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                          _message('Password updated.');
                        }
                      } on Exception catch (error) {
                        if (dialogContext.mounted) {
                          setDialogState(() => saving = false);
                          _message(
                            'Could not change password: $error',
                            error: true,
                          );
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Update Password'),
            ),
          ],
        ),
      ),
    );
    current.dispose();
    password.dispose();
    confirmation.dispose();
  }

  Future<void> _selectProfilePhoto() async {
    final auth = context.read<AuthService>();
    try {
      final file = await FilePicker.pickFile(type: FileType.image);
      if (!mounted || file == null) return;
      final extension = file.extension?.toLowerCase();
      final fileLength = file.lengthSync() ?? await file.length();
      if (!mounted) return;
      if (fileLength == null ||
          fileLength > 5 * 1024 * 1024 ||
          !const {'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
        _message('Choose a JPG, PNG, or WEBP image up to 5 MB.', error: true);
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
        _message('Choose a JPG, PNG, or WEBP image up to 5 MB.', error: true);
        return;
      }
      setState(() {
        _photoPreview = bytes;
        _photoUploading = true;
      });
      final updated = await auth.api.uploadPhoto(
        SelectedImage(name: file.name, bytes: bytes),
      );
      if (!mounted) return;
      auth.replaceUser(updated);
      setState(() => _photoPreview = null);
      _message('Profile photo updated.');
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _photoPreview = null);
      _message('Could not update profile photo: $error', error: true);
    } finally {
      if (mounted) setState(() => _photoUploading = false);
    }
  }

  Future<void> _setPreference(String key, bool value) async {
    if (_savingPreference != null) return;
    setState(() => _savingPreference = key);
    try {
      final next = {..._preferences, key: value};
      final saved = await context
          .read<AuthService>()
          .api
          .updateNotificationPreferences(next);
      if (!mounted) return;
      setState(() {
        _preferences = {
          for (final entry in _preferenceDefaults.keys)
            entry: saved[entry] as bool? ?? _preferenceDefaults[entry]!,
        };
      });
    } on Exception catch (error) {
      if (mounted) _message('Could not save preference: $error', error: true);
    } finally {
      if (mounted) setState(() => _savingPreference = null);
    }
  }

  Future<void> _logout() async {
    await context.read<AuthService>().logout();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final user = auth.user;
    final memberSince = DateTime.tryParse(
      _activity['member_since']?.toString() ?? '',
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1000;
        final profile = _profileCard(user);
        final activity = _activityCard(memberSince);
        final account = _accountSettings();
        final preferences = _preferencesCard();
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_loadingError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Material(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(12),
                    child: ListTile(
                      leading: const Icon(Icons.error_outline),
                      title: Text(
                        'Some settings could not load: $_loadingError',
                      ),
                      trailing: IconButton(
                        tooltip: 'Retry',
                        onPressed: _loadSettings,
                        icon: const Icon(Icons.refresh),
                      ),
                    ),
                  ),
                ),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 12,
                      child: Column(
                        children: [
                          profile,
                          const SizedBox(height: 20),
                          activity,
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 10,
                      child: Column(
                        children: [
                          account,
                          const SizedBox(height: 20),
                          preferences,
                        ],
                      ),
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    profile,
                    const SizedBox(height: 20),
                    account,
                    const SizedBox(height: 20),
                    preferences,
                    const SizedBox(height: 20),
                    activity,
                  ],
                ),
              const SizedBox(height: 20),
              if (wide)
                Row(
                  children: [
                    Expanded(
                      child: _bottomButton(
                        'Update Profile',
                        Icons.edit_outlined,
                        _editProfile,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _bottomButton(
                        'Change Password',
                        Icons.password,
                        _changePassword,
                        light: true,
                      ),
                    ),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _bottomButton(
                      'Update Profile',
                      Icons.edit_outlined,
                      _editProfile,
                    ),
                    const SizedBox(height: 12),
                    _bottomButton(
                      'Change Password',
                      Icons.password,
                      _changePassword,
                      light: true,
                    ),
                  ],
                ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _profileCard(AppUser? user) {
    final avatar = _photoPreview != null
        ? Image.memory(_photoPreview!, fit: BoxFit.cover)
        : user?.avatarUrl != null
        ? Image.network(
            context.read<AuthService>().api.resolveUrl(user!.avatarUrl),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const SafeAssetImage('assets/images/farmer_profile.png'),
          )
        : const SafeAssetImage('assets/images/farmer_profile.png');
    return WhiteCard(
      padding: EdgeInsets.zero,
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: SizedBox(
                  height: 140,
                  width: double.infinity,
                  child: const SafeAssetImage(
                    'assets/images/rice_field_background.png',
                  ),
                ),
              ),
              Positioned(right: 16, bottom: 16, child: _photoButton()),
              Positioned(
                left: 24,
                bottom: -48,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: 56,
                    backgroundColor: AppColors.mint,
                    child: ClipOval(
                      child: SizedBox(width: 112, height: 112, child: avatar),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(156, 16, 20, 8),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  user?.fullName ?? 'Farmer',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forest,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.mint,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.spa, size: 16, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text(
                        user?.userType ?? 'Farmer',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
            child: Column(
              children: [
                _settingsInfoRow(
                  Icons.person,
                  'Full Name',
                  user?.fullName ?? '—',
                ),
                _settingsInfoRow(
                  Icons.alternate_email,
                  'Username',
                  user?.username ?? '—',
                ),
                _settingsInfoRow(
                  Icons.email,
                  'Email Address',
                  user?.email ?? '—',
                ),
                _settingsInfoRow(Icons.groups, 'Role', user?.userType ?? '—'),
                _settingsInfoRow(
                  Icons.location_on,
                  'Location',
                  user?.location ?? '—',
                  last: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _photoButton() => Stack(
    alignment: Alignment.center,
    children: [
      IconButton.filled(
        tooltip: 'Upload profile picture',
        onPressed: _photoUploading ? null : _selectProfilePhoto,
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.primary,
        ),
        icon: const Icon(Icons.camera_alt_outlined),
      ),
      if (_photoUploading)
        const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
    ],
  );

  Widget _settingsInfoRow(
    IconData icon,
    String label,
    String value, {
    bool last = false,
  }) => Container(
    padding: const EdgeInsets.symmetric(vertical: 8),
    decoration: BoxDecoration(
      border: last
          ? null
          : const Border(bottom: BorderSide(color: Color(0xFFE6ECE8))),
    ),
    child: Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 12),
        SizedBox(
          width: 126,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.forest,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  Widget _activityCard(DateTime? memberSince) {
    final items = [
      (
        icon: Icons.image_outlined,
        value: _activity['identifications']?.toString() ?? '—',
        label: 'Identifications',
      ),
      (
        icon: Icons.menu_book_outlined,
        value: '$_savedTips',
        label: 'Saved Tips',
      ),
      (
        icon: Icons.forum_outlined,
        value: _activity['community_posts']?.toString() ?? '—',
        label: 'Community Posts',
      ),
      (
        icon: Icons.calendar_month_outlined,
        value: memberSince == null
            ? '—'
            : DateFormat('MMM d, yyyy').format(memberSince.toLocal()),
        label: 'Member Since',
      ),
    ];
    return WhiteCard(
      padding: const EdgeInsets.all(20),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SettingsSectionTitle(
            icon: Icons.bar_chart,
            title: 'My Activity',
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth < 480 ? 2 : 4;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: columns == 2 ? 2.2 : 1.65,
                children: [
                  for (final item in items)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDF6F0),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(item.icon, color: AppColors.primary, size: 26),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.value,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                  ),
                                ),
                                Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _accountSettings() => WhiteCard(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
    radius: 20,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SettingsSectionTitle(
          icon: Icons.settings,
          title: 'Account Settings',
        ),
        const SizedBox(height: 12),
        _settingsAction(
          Icons.password,
          'Change Password',
          'Update your account password',
          _changePassword,
        ),
        _settingsAction(
          Icons.email,
          'Update Email',
          'Change your email address',
          _editEmail,
        ),
        _settingsAction(
          Icons.location_on,
          'Update Location',
          'Update your current location',
          _editLocation,
          last: true,
        ),
      ],
    ),
  );

  Widget _settingsAction(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap, {
    bool last = false,
  }) => InkWell(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFE6ECE8))),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.forest, size: 20),
        ],
      ),
    ),
  );

  Widget _preferencesCard() {
    const preferenceRows = [
      (
        key: 'pest_alert_notifications',
        icon: Icons.notifications_none,
        title: 'Pest Alert Notifications',
        subtitle: 'Receive alerts about rice pests and outbreaks',
      ),
      (
        key: 'agricultural_tips_updates',
        icon: Icons.lightbulb_outline,
        title: 'Agricultural Tips Updates',
        subtitle: 'Get the latest farming tips and best practices',
      ),
      (
        key: 'community_activity',
        icon: Icons.groups_outlined,
        title: 'Community Activity',
        subtitle: 'Get updates on community posts and discussions',
      ),
    ];
    return WhiteCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SettingsSectionTitle(
            icon: Icons.notifications_none,
            title: 'Preferences',
          ),
          const SizedBox(height: 8),
          for (final item in preferenceRows)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFFE6ECE8))),
              ),
              child: Row(
                children: [
                  Icon(item.icon, color: AppColors.primary, size: 24),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          item.subtitle,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Switch(
                    value: _preferences[item.key] ?? false,
                    onChanged: _loading || _savingPreference != null
                        ? null
                        : (value) => _setPreference(item.key, value),
                    activeThumbColor: Colors.white,
                    activeTrackColor: AppColors.primary,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _bottomButton(
    String title,
    IconData icon,
    VoidCallback onPressed, {
    bool light = false,
  }) => FilledButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 20),
    label: Text(title),
    style: FilledButton.styleFrom(
      backgroundColor: light ? const Color(0xFFDCEFE3) : AppColors.primary,
      foregroundColor: light ? AppColors.forest : Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
    ),
  );
}

class _SettingsSectionTitle extends StatelessWidget {
  const _SettingsSectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 21),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.forest,
          ),
        ),
      ],
    );
  }
}

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, this.initialUsers = false});

  final bool initialUsers;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _searchController = TextEditingController();
  Timer? _searchTimer;
  Map<String, dynamic>? _stats;
  List<Map<String, dynamic>> _users = const [];
  bool _statsLoading = true;
  bool _usersLoading = false;
  String? _statsError;
  String? _usersError;
  String _userType = 'all';
  String _sort = 'newest';
  int _page = 1;
  int _pageSize = 10;
  int _totalUsers = 0;
  int _totalPages = 0;

  bool get _showUsers => widget.initialUsers;

  @override
  void initState() {
    super.initState();
    _loadStats();
    if (_showUsers) _loadUsers();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    setState(() {
      _statsLoading = true;
      _statsError = null;
    });
    try {
      final result = await context.read<AuthService>().api.adminStats();
      if (!mounted) return;
      setState(() => _stats = result);
    } on Exception catch (error) {
      if (mounted) setState(() => _statsError = error.toString());
    } finally {
      if (mounted) setState(() => _statsLoading = false);
    }
  }

  Future<void> _loadUsers([int? requestedPage]) async {
    final page = requestedPage ?? _page;
    setState(() {
      _usersLoading = true;
      _usersError = null;
    });
    try {
      final result = await context.read<AuthService>().api.adminUsers(
        page: page,
        pageSize: _pageSize,
        search: _searchController.text.trim(),
        userType: _userType,
        sort: _sort,
      );
      if (!mounted) return;
      setState(() {
        _users = (result['items'] as List? ?? const [])
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
        _totalUsers = (result['total'] as num?)?.toInt() ?? 0;
        _totalPages = (result['total_pages'] as num?)?.toInt() ?? 0;
        _page = page;
      });
    } on Exception catch (error) {
      if (mounted) setState(() => _usersError = error.toString());
    } finally {
      if (mounted) setState(() => _usersLoading = false);
    }
  }

  void _searchChanged(String _) {
    _searchTimer?.cancel();
    _searchTimer = Timer(
      const Duration(milliseconds: 350),
      () => _loadUsers(1),
    );
  }

  int _stat(String key) => (_stats?[key] as num?)?.toInt() ?? 0;

  String _date(dynamic value) {
    if (value == null) return 'Not available';
    final date = DateTime.tryParse(value.toString());
    return date == null ? 'Not available' : DateFormat.yMMMd().format(date);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().user;
    return PageScaffold(
      title: _showUsers ? 'Users Management' : 'Admin Dashboard',
      icon: _showUsers
          ? Icons.manage_accounts_outlined
          : Icons.admin_panel_settings_outlined,
      child: ListView(
        children: [
          WhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Signed in as ${user?.fullName ?? 'Administrator'}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Monitor registered AgriAssist accounts and their available profile information.',
                  style: TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _sectionButton(
                      context,
                      'Overview',
                      Icons.dashboard_outlined,
                      '/admin',
                      !_showUsers,
                    ),
                    _sectionButton(
                      context,
                      'Users Management',
                      Icons.people_outline,
                      '/admin/users',
                      _showUsers,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_showUsers) _buildUsers() else _buildOverview(),
        ],
      ),
    );
  }

  Widget _sectionButton(
    BuildContext context,
    String title,
    IconData icon,
    String route,
    bool selected,
  ) {
    return OutlinedButton.icon(
      onPressed: selected ? null : () => context.go(route),
      icon: Icon(icon),
      label: Text(title),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.forest,
        backgroundColor: selected ? AppColors.activeNav : Colors.white,
      ),
    );
  }

  Widget _buildOverview() {
    if (_statsLoading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_statsError != null) {
      return _errorCard(_statsError!, _loadStats);
    }
    return Column(
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _AdminMetric(
              title: 'Total Registered Users',
              value: _stat('total_users'),
              icon: Icons.people_alt_outlined,
            ),
            _AdminMetric(
              title: 'Farmers',
              value: _stat('farmers'),
              icon: Icons.agriculture_outlined,
            ),
            _AdminMetric(
              title: 'Agricultural Workers',
              value: _stat('agricultural_workers'),
              icon: Icons.eco_outlined,
            ),
            _AdminMetric(
              title: 'Administrators',
              value: _stat('administrators'),
              icon: Icons.admin_panel_settings_outlined,
            ),
            _AdminMetric(
              title: 'New Users (30 days)',
              value: _stat('newly_registered'),
              icon: Icons.person_add_alt_1_outlined,
            ),
            _AdminMetric(
              title: 'Community Members',
              value: _stat('community_members'),
              icon: Icons.groups_outlined,
            ),
          ],
        ),
        const SizedBox(height: 14),
        WhiteCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, color: AppColors.primary),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'This database records registration details, but does not track account status, last login, or an activity log. Those details are not displayed.',
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
              IconButton(
                tooltip: 'Refresh statistics',
                onPressed: _loadStats,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUsers() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WhiteCard(
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 340,
                child: TextField(
                  controller: _searchController,
                  onChanged: _searchChanged,
                  decoration: InputDecoration(
                    labelText: 'Search name, username, or email',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              _loadUsers(1);
                            },
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
              ),
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<String>(
                  initialValue: _userType,
                  decoration: const InputDecoration(labelText: 'User type'),
                  items: const [
                    DropdownMenuItem(
                      value: 'all',
                      child: Text('All user types'),
                    ),
                    DropdownMenuItem(value: 'Farmer', child: Text('Farmer')),
                    DropdownMenuItem(
                      value: 'Agricultural Worker',
                      child: Text('Agricultural Worker'),
                    ),
                    DropdownMenuItem(
                      value: 'Community Member',
                      child: Text('Community Member'),
                    ),
                    DropdownMenuItem(
                      value: 'Administrator',
                      child: Text('Administrator'),
                    ),
                  ],
                  onChanged: _usersLoading
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() => _userType = value);
                          _loadUsers(1);
                        },
                ),
              ),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String>(
                  initialValue: _sort,
                  decoration: const InputDecoration(
                    labelText: 'Registration date',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'newest',
                      child: Text('Newest first'),
                    ),
                    DropdownMenuItem(
                      value: 'oldest',
                      child: Text('Oldest first'),
                    ),
                  ],
                  onChanged: _usersLoading
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() => _sort = value);
                          _loadUsers(1);
                        },
                ),
              ),
              IconButton(
                tooltip: 'Refresh users',
                onPressed: _usersLoading ? null : () => _loadUsers(),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_usersLoading) const LinearProgressIndicator(),
        if (_usersError != null) _errorCard(_usersError!, () => _loadUsers()),
        if (!_usersLoading && _usersError == null && _users.isEmpty)
          const WhiteCard(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'No registered users match these filters.',
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
            ),
          ),
        if (_usersError == null)
          for (final entry in _users) _userCard(entry),
        const SizedBox(height: 8),
        if (_usersError == null)
          WhiteCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Text('$_totalUsers users'),
                const Spacer(),
                const Text('Rows'),
                const SizedBox(width: 8),
                DropdownButton<int>(
                  value: _pageSize,
                  underline: const SizedBox.shrink(),
                  items: const [10, 20, 50]
                      .map(
                        (size) =>
                            DropdownMenuItem(value: size, child: Text('$size')),
                      )
                      .toList(),
                  onChanged: (size) {
                    if (size == null) return;
                    setState(() => _pageSize = size);
                    _loadUsers(1);
                  },
                ),
                IconButton(
                  tooltip: 'Previous page',
                  onPressed: _usersLoading || _page <= 1
                      ? null
                      : () => _loadUsers(_page - 1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text('${_totalPages == 0 ? 0 : _page} / $_totalPages'),
                IconButton(
                  tooltip: 'Next page',
                  onPressed: _usersLoading || _page >= _totalPages
                      ? null
                      : () => _loadUsers(_page + 1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _userCard(Map<String, dynamic> user) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: WhiteCard(
        child: Wrap(
          spacing: 20,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 270,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (user['full_name'] ?? '').toString(),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'ID ${user['id']}  ·  @${user['username']}',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ],
              ),
            ),
            SizedBox(width: 240, child: Text((user['email'] ?? '').toString())),
            SizedBox(
              width: 190,
              child: Text(
                (user['location'] ?? 'Not available').toString(),
                style: const TextStyle(color: AppColors.muted),
              ),
            ),
            SizedBox(
              width: 180,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text((user['user_type'] ?? '').toString()),
                  Text(
                    'Joined ${_date(user['created_at'])}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _showUserDetails((user['id'] as num).toInt()),
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('Details'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showUserDetails(int id) async {
    final api = context.read<AuthService>().api;
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: FutureBuilder<Map<String, dynamic>>(
              future: api.adminUserDetails(id),
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const SizedBox(
                    height: 140,
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Could not load user details.',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        snapshot.error.toString(),
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Close'),
                        ),
                      ),
                    ],
                  );
                }
                final user = snapshot.data!;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (user['full_name'] ?? '').toString(),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _detailRow('User ID', user['id']),
                    _detailRow('Username', user['username']),
                    _detailRow('Email', user['email']),
                    _detailRow('Location', user['location']),
                    _detailRow('User type', user['user_type']),
                    _detailRow('Registered', _date(user['created_at'])),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(child: Text((value ?? 'Not available').toString())),
        ],
      ),
    );
  }

  Widget _errorCard(String error, VoidCallback retry) {
    return WhiteCard(
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.danger),
          const SizedBox(width: 10),
          Expanded(
            child: Text(error, style: const TextStyle(color: AppColors.danger)),
          ),
          TextButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _AdminMetric extends StatelessWidget {
  const _AdminMetric({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: WhiteCard(
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.mint,
              foregroundColor: AppColors.primary,
              child: Icon(icon),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                  Text(
                    '$value',
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: AppColors.forest,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
