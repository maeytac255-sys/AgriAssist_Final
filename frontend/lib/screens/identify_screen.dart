import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/pest_catalog.dart';
import '../models/models.dart';
import '../models/selected_image.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_shell.dart';
import '../widgets/brand_logo.dart';

String _sampleFilename(PestAsset pest) =>
    '${pest.slug}.${pest.asset.split('.').last}';

class IdentifyScreen extends StatefulWidget {
  const IdentifyScreen({super.key});

  @override
  State<IdentifyScreen> createState() => _IdentifyScreenState();
}

class _IdentifyScreenState extends State<IdentifyScreen> {
  static const _maxFileBytes = 5 * 1024 * 1024;
  static const _supportedExtensions = {'jpg', 'jpeg', 'png'};

  SelectedImage? _file;
  Uint8List? _imageBytes;
  IdentifyResult? _result;
  String? _error;
  bool _loading = false;

  Future<void> _pick() async {
    if (_loading) return;
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png'],
      );
      if (!mounted || picked == null) return;
      final length = picked.lengthSync() ?? await picked.length();
      if (!mounted) return;
      if (length == null) {
        setState(
          () => _error = 'The selected image could not be read. Please choose another image.',
        );
        return;
      }
      if (length > _maxFileBytes) {
        setState(() => _error = 'Image must be 5 MB or smaller.');
        return;
      }
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      _setSelectedFile(SelectedImage(name: picked.name, bytes: bytes));
    } on Exception catch (error) {
      if (mounted) {
        setState(
          () => _error =
              'Could not open the image picker. Please try again. ($error)',
        );
      }
    }
  }

  void _setSelectedFile(SelectedImage file) {
    final extension = file.extension?.toLowerCase();
    if (extension == null || !_supportedExtensions.contains(extension)) {
      setState(() => _error = 'Choose a JPG, JPEG, or PNG image.');
      return;
    }
    if (file.bytes.length > _maxFileBytes) {
      setState(() => _error = 'Image must be 5 MB or smaller.');
      return;
    }
    final bytes = file.bytes;
    if (bytes.isEmpty) {
      setState(
        () => _error = 'The selected image could not be read. Please choose another image.',
      );
      return;
    }

    setState(() {
      _file = file;
      _imageBytes = bytes;
      _result = null;
      _error = null;
    });
  }

  Future<void> _selectSample(PestAsset pest) async {
    if (_loading) return;
    try {
      final data = await rootBundle.load(pest.asset);
      if (!mounted) return;
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      _setSelectedFile(
        SelectedImage(name: _sampleFilename(pest), bytes: bytes),
      );
    } on Exception catch (error) {
      if (mounted) {
        setState(
          () => _error =
              'Could not load this sample image. Please try another. ($error)',
        );
      }
    }
  }

  void _removeImage() {
    if (_loading) return;
    setState(() {
      _file = null;
      _imageBytes = null;
      _result = null;
      _error = null;
    });
  }

  Future<void> _identify() async {
    final file = _file;
    if (_loading || file == null || _imageBytes == null) return;

    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });

    try {
      final result = await context.read<AuthService>().api.identify(file);
      if (mounted) setState(() => _result = result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _error =
              'Could not complete identification. Check your connection and try again. ($error)';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Pest Identification',
      icon: Icons.camera_alt_outlined,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth < 600 ? 2.0 : 4.0;
          return ListView(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              0,
              horizontalPadding,
              12,
            ),
            children: [
              _buildUploadAndPromo(constraints.maxWidth),
              if (_loading) ...[
                const SizedBox(height: 12),
                const _AnalyzingBanner(),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                _ErrorBanner(message: _error!),
              ],
              if (_result != null && _imageBytes != null) ...[
                const SizedBox(height: 14),
                _ResultCard(result: _result!, imageBytes: _imageBytes!),
              ],
              const SizedBox(height: 14),
              _buildFeatureSamplesAndTips(constraints.maxWidth),
              const SizedBox(height: 14),
              const _HowItWorksCard(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildUploadAndPromo(double width) {
    final stacked = width < 900;
    final upload = _UploadCard(
      bytes: _imageBytes,
      filename: _file?.name,
      loading: _loading,
      hasImage: _file != null && _imageBytes != null,
      onChoose: _pick,
      onIdentify: _identify,
      onRemove: _removeImage,
    );
    const promo = _PromoCard();

    if (stacked) {
      return Column(
        children: [
          upload,
          const SizedBox(height: 12),
          const SizedBox(height: 205, child: promo),
        ],
      );
    }
    return Row(
      children: [
        Expanded(flex: 6, child: SizedBox(height: 320, child: upload)),
        const SizedBox(width: 14),
        const Expanded(flex: 4, child: SizedBox(height: 320, child: promo)),
      ],
    );
  }

  Widget _buildFeatureSamplesAndTips(double width) {
    final samples = _SampleImages(
      selectedName: _file?.name,
      loading: _loading,
      onSelect: _selectSample,
      onViewMore: () => context.go('/library'),
    );
    const tips = _IdentificationTipsCard();

    if (width < 900) {
      return Column(
        children: [
          const _FeatureBar(),
          const SizedBox(height: 12),
          samples,
          const SizedBox(height: 12),
          tips,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 7,
          child: Column(
            children: [
              const _FeatureBar(),
              const SizedBox(height: 12),
              samples,
            ],
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(flex: 3, child: tips),
      ],
    );
  }
}

class _UploadCard extends StatelessWidget {
  const _UploadCard({
    required this.bytes,
    required this.filename,
    required this.loading,
    required this.hasImage,
    required this.onChoose,
    required this.onIdentify,
    required this.onRemove,
  });

  final Uint8List? bytes;
  final String? filename;
  final bool loading;
  final bool hasImage;
  final VoidCallback onChoose;
  final VoidCallback onIdentify;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x16000000),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _DashedBorderPainter(
          color: const Color(0xFFD5E7DC),
          radius: 18,
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 470) {
                return Column(
                  children: [
                    _ImagePreview(
                      bytes: bytes,
                      filename: filename,
                      onRemove: hasImage && !loading ? onRemove : null,
                      compact: true,
                    ),
                    const SizedBox(height: 12),
                    _UploadControls(
                      hasImage: hasImage,
                      loading: loading,
                      onChoose: onChoose,
                      onIdentify: onIdentify,
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  SizedBox(
                    width: constraints.maxWidth < 620 ? 128 : 190,
                    child: _ImagePreview(
                      bytes: bytes,
                      filename: filename,
                      onRemove: hasImage && !loading ? onRemove : null,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _UploadControls(
                      hasImage: hasImage,
                      loading: loading,
                      onChoose: onChoose,
                      onIdentify: onIdentify,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({
    required this.bytes,
    required this.filename,
    required this.onRemove,
    this.compact = false,
  });

  final Uint8List? bytes;
  final String? filename;
  final VoidCallback? onRemove;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final height = compact ? 128.0 : 206.0;
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: bytes == null
                  ? const SafeAssetImage('assets/images/rice_pest_hero.png')
                  : Image.memory(bytes!, fit: BoxFit.cover),
            ),
          ),
          if (bytes == null)
            Positioned(
              left: 7,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.search, color: Colors.white, size: 15),
                    SizedBox(width: 4),
                    Text(
                      'Rice leaf',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Positioned(
              left: 6,
              right: 34,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  filename ?? 'Selected image',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
            ),
          if (onRemove != null)
            Positioned(
              top: 5,
              right: 5,
              child: IconButton.filled(
                onPressed: onRemove,
                tooltip: 'Remove selected image',
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.95),
                  foregroundColor: AppColors.danger,
                ),
                icon: const Icon(Icons.close, size: 17),
              ),
            ),
        ],
      ),
    );
  }
}

class _UploadControls extends StatelessWidget {
  const _UploadControls({
    required this.hasImage,
    required this.loading,
    required this.onChoose,
    required this.onIdentify,
  });

  final bool hasImage;
  final bool loading;
  final VoidCallback onChoose;
  final VoidCallback onIdentify;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          hasImage ? Icons.image_outlined : Icons.cloud_upload_outlined,
          size: 44,
          color: AppColors.primary,
        ),
        const SizedBox(height: 3),
        Text(
          hasImage
              ? 'Image ready for identification'
              : 'Upload a rice leaf image or take a photo',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.forest,
            fontSize: 18,
            height: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          hasImage
              ? 'Review the preview, or choose another image.'
              : 'Choose a clear, well-lit image from your device.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            return SizedBox(
              width: constraints.maxWidth < 196 ? constraints.maxWidth : 196,
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: loading ? null : onChoose,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                        minimumSize: const Size.fromHeight(36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 17,
                          vertical: 6,
                        ),
                      ),
                      icon: const Icon(Icons.image_outlined, size: 18),
                      label: Text(hasImage ? 'Choose Another' : 'Choose Image'),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: !hasImage || loading ? null : onIdentify,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryDark,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFFB7CBBE),
                        shape: const StadiumBorder(),
                        minimumSize: const Size.fromHeight(36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 17,
                          vertical: 6,
                        ),
                      ),
                      icon: loading
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.search, size: 18),
                      label: Text(loading ? 'Analyzing…' : 'Identify Pest'),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 7),
        const Text(
          'Supported formats: JPG, PNG\nMax file size: 5MB',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted, fontSize: 11),
        ),
      ],
    );
  }
}

class _PromoCard extends StatelessWidget {
  const _PromoCard();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const SafeAssetImage('assets/images/rice_leaf_closeup.png'),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0x8805120D),
                  Color(0x5505120D),
                  Color(0x8805120D),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '“Detect Early,\nPrevent Damage”',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: 48,
                    height: 3,
                    decoration: BoxDecoration(
                      color: const Color(0xFFB4D942),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureBar extends StatelessWidget {
  const _FeatureBar();

  static const _items = [
    (Icons.bolt_outlined, 'Fast Identification', 'Get results in seconds'),
    (
      Icons.track_changes_outlined,
      'High Accuracy',
      'AI-powered pest detection',
    ),
    (Icons.eco_outlined, 'Rice-Focused', 'Trained for common rice pests'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FCFA),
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
          if (constraints.maxWidth >= 650) {
            return Row(
              children: [
                for (var index = 0; index < _items.length; index++) ...[
                  if (index > 0)
                    Container(
                      width: 1,
                      height: 38,
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      color: const Color(0xFFD6E8DC),
                    ),
                  Expanded(child: _FeatureItem(item: _items[index])),
                ],
              ],
            );
          }
          final itemWidth = (constraints.maxWidth - 12) / 2;
          return Wrap(
            spacing: 12,
            runSpacing: 14,
            children: [
              for (final item in _items)
                SizedBox(
                  width: itemWidth,
                  child: _FeatureItem(item: item),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  const _FeatureItem({required this.item});

  final (IconData, String, String) item;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(item.$1, size: 30, color: AppColors.primary),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.$2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.forest,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                item.$3,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SampleImages extends StatelessWidget {
  const _SampleImages({
    required this.selectedName,
    required this.loading,
    required this.onSelect,
    required this.onViewMore,
  });

  final String? selectedName;
  final bool loading;
  final ValueChanged<PestAsset> onSelect;
  final VoidCallback onViewMore;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Text(
            'Sample Images',
            style: TextStyle(
              color: AppColors.forest,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        SizedBox(
          height: 118,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = ((constraints.maxWidth - 152) / 4)
                  .clamp(128.0, 172.0)
                  .toDouble();
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: activePestCatalog.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  if (index == activePestCatalog.length) {
                    return _ViewMoreSamples(onTap: onViewMore);
                  }
                  final pest = activePestCatalog[index];
                  final selected = selectedName == _sampleFilename(pest);
                  return _SampleCard(
                    pest: pest,
                    width: cardWidth,
                    selected: selected,
                    enabled: !loading,
                    onTap: () => onSelect(pest),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SampleCard extends StatelessWidget {
  const _SampleCard({
    required this.pest,
    required this.width,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final PestAsset pest;
  final double width;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  border: selected
                      ? Border.all(color: AppColors.primary, width: 2)
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      SafeAssetImage(pest.asset),
                      if (selected)
                        const Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: EdgeInsets.all(5),
                            child: Icon(
                              Icons.check_circle,
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              pest.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewMoreSamples extends StatelessWidget {
  const _ViewMoreSamples({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 112,
      child: Material(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: const Padding(
            padding: EdgeInsets.all(10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.image_search_outlined,
                  color: AppColors.primary,
                  size: 23,
                ),
                SizedBox(height: 6),
                Text(
                  'View More\nSamples  ›',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IdentificationTipsCard extends StatelessWidget {
  const _IdentificationTipsCard();

  static const _tips = [
    'Use a clear and well-lit photo of the leaf.',
    'Focus on the affected area (spots, lesions, or pests).',
    'Avoid blurry or low-resolution images.',
    'Use JPG or PNG format (max 5 MB).',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 13,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.mint,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: const Row(
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  color: AppColors.primary,
                  size: 22,
                ),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Identification Tips',
                    style: TextStyle(
                      color: AppColors.forest,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 10, 15, 12),
            child: Column(
              children: [
                for (final tip in _tips)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Color(0xFF8FCA41),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tip,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 12,
                              height: 1.3,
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

class _HowItWorksCard extends StatelessWidget {
  const _HowItWorksCard();

  static const _steps = [
    (
      Icons.cloud_upload_outlined,
      '1. Upload Image',
      'Choose a rice leaf image from your device.',
    ),
    (
      Icons.search,
      '2. Analyze',
      'Our AI examines the image and identifies the pest.',
    ),
    (
      Icons.description_outlined,
      '3. Get Results',
      'View the detected pest, details, and recommended actions.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.settings_outlined, color: AppColors.primary, size: 21),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'How It Works',
                  style: TextStyle(
                    color: AppColors.forest,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 620) {
                return Column(
                  children: [
                    for (var index = 0; index < _steps.length; index++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: _StepItem(step: _steps[index], compact: true),
                      ),
                  ],
                );
              }
              return Row(
                children: [
                  for (var index = 0; index < _steps.length; index++) ...[
                    Expanded(child: _StepItem(step: _steps[index])),
                    if (index < _steps.length - 1)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(
                          Icons.arrow_forward,
                          color: AppColors.primary,
                          size: 24,
                        ),
                      ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StepItem extends StatelessWidget {
  const _StepItem({required this.step, this.compact = false});

  final (IconData, String, String) step;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: AppColors.mint,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(step.$1, color: AppColors.primary, size: 25),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                step.$2,
                style: const TextStyle(
                  color: AppColors.forest,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                step.$3,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AnalyzingBanner extends StatelessWidget {
  const _AnalyzingBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 11),
          Expanded(
            child: Text(
              'Analyzing your image with the rice-pest detection model…',
              style: TextStyle(
                color: AppColors.forest,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F0),
        border: Border.all(color: const Color(0xFFF3C7C4)),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.danger, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result, required this.imageBytes});

  final IdentifyResult result;
  final Uint8List imageBytes;

  @override
  Widget build(BuildContext context) {
    final pest = result.pest;
    final title = result.detected
        ? (pest?.commonName ?? result.label)
        : 'No supported rice pest detected';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x16000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.analytics_outlined,
                color: AppColors.primary,
                size: 23,
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'Identification Result',
                  style: TextStyle(
                    color: AppColors.forest,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _StatusBadge(detected: result.detected),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final image = ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  imageBytes,
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              );
              if (constraints.maxWidth < 620) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    image,
                    const SizedBox(height: 14),
                    _PredictionSummary(result: result, title: title),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: image),
                  const SizedBox(width: 18),
                  Expanded(
                    flex: 4,
                    child: _PredictionSummary(result: result, title: title),
                  ),
                ],
              );
            },
          ),
          if (result.detected && result.detections.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Detected objects',
              style: TextStyle(
                color: AppColors.forest,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            for (final detection in result.detections)
              _DetectionRow(detection: detection),
          ],
          if (result.detected && pest != null) ...[
            if (pest.description.isNotEmpty) ...[
              const SizedBox(height: 16),
              const _ResultSectionTitle(
                title: 'About this Pest',
                icon: Icons.info_outline,
              ),
              const SizedBox(height: 5),
              Text(
                pest.description,
                style: const TextStyle(color: AppColors.text, height: 1.4),
              ),
            ],
            if (pest.symptoms.isNotEmpty) ...[
              const SizedBox(height: 14),
              const _ResultSectionTitle(
                title: 'Symptoms and Damage',
                icon: Icons.visibility_outlined,
              ),
              const SizedBox(height: 5),
              Text(
                pest.symptoms,
                style: const TextStyle(color: AppColors.text, height: 1.4),
              ),
              if (pest.damage.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  pest.damage,
                  style: const TextStyle(color: AppColors.muted, height: 1.4),
                ),
              ],
            ],
            if (pest.management.isNotEmpty) ...[
              const SizedBox(height: 14),
              const _ResultSectionTitle(
                title: 'Recommended Management',
                icon: Icons.eco_outlined,
              ),
              const SizedBox(height: 6),
              Text(
                pest.management,
                style: const TextStyle(color: AppColors.text, height: 1.4),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _PredictionSummary extends StatelessWidget {
  const _PredictionSummary({required this.result, required this.title});

  final IdentifyResult result;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.forest,
            fontSize: 23,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (result.detected && result.pest?.scientificName != null) ...[
          const SizedBox(height: 3),
          Text(
            result.pest!.scientificName!,
            style: const TextStyle(
              color: AppColors.muted,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
        if (result.detected) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.mint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.verified_outlined,
                  color: AppColors.primary,
                  size: 18,
                ),
                const SizedBox(width: 7),
                Text(
                  'Model confidence: ${result.confidence.toStringAsFixed(1)}%',
                  style: const TextStyle(
                    color: AppColors.forest,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: 9),
          const Text(
            'The model did not detect a supported rice pest in this image. Try a clear photo focused on the affected area.',
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
        ],
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.detected});

  final bool detected;

  @override
  Widget build(BuildContext context) {
    final color = detected ? AppColors.primary : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        detected ? 'Pest detected' : 'No detection',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _DetectionRow extends StatelessWidget {
  const _DetectionRow({required this.detection});

  final Map<String, dynamic> detection;

  @override
  Widget build(BuildContext context) {
    final label = (detection['label'] ?? 'Detected object').toString();
    final confidence = detection['confidence'];
    final box = detection['box'];
    final boxText = box is List
        ? 'Box: ${box.map((value) => value is num ? value.toStringAsFixed(1) : value).join(', ')}'
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.crop_free, color: AppColors.primary, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          if (confidence is num)
            Text(
              '${confidence.toStringAsFixed(1)}%',
              style: const TextStyle(color: AppColors.muted),
            ),
          if (boxText != null) ...[
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                boxText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultSectionTitle extends StatelessWidget {
  const _ResultSectionTitle({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 7),
        Text(
          title,
          style: const TextStyle(
            color: AppColors.forest,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final rect = Offset.zero & size;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 7).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + 4;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
