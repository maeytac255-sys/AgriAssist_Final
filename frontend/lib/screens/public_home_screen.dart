import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/pest_catalog.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';
import '../widgets/public_nav.dart';

class PublicHomeScreen extends StatefulWidget {
  const PublicHomeScreen({super.key});

  @override
  State<PublicHomeScreen> createState() => _PublicHomeScreenState();
}

class _PublicHomeScreenState extends State<PublicHomeScreen> {
  final _aboutKey = GlobalKey();
  final _api = ApiClient();

  Map<String, dynamic>? _publicStats;
  Map<String, dynamic>? _latestAlert;
  String? _statsError;
  String? _alertError;
  bool _statsLoading = true;
  bool _alertLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
    _loadAlert();
  }

  Future<void> _loadStats() async {
    setState(() {
      _statsLoading = true;
      _statsError = null;
    });
    try {
      final stats = await _api.publicStats();
      if (mounted) {
        setState(() {
          _publicStats = stats;
          _statsLoading = false;
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _statsError = error.toString();
          _statsLoading = false;
        });
      }
    }
  }

  Future<void> _loadAlert() async {
    setState(() {
      _alertLoading = true;
      _alertError = null;
    });
    try {
      final alert = await _api.publicAlert();
      if (mounted) {
        setState(() {
          _latestAlert = alert;
          _alertLoading = false;
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _alertError = error.toString();
          _alertLoading = false;
        });
      }
    }
  }

  void _scrollAbout() {
    final aboutContext = _aboutKey.currentContext;
    if (aboutContext != null) {
      Scrollable.ensureVisible(
        aboutContext,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    }
  }

  void _getStarted() {
    final isLoggedIn = context.read<AuthService>().isLoggedIn;
    context.go(isLoggedIn ? '/identify' : '/login');
  }

  void _showDemoDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.play_circle_outline, color: AppColors.primary),
            SizedBox(width: 10),
            Text('AgriAssist Demo'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Explore how AgriAssist supports rice farmers:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 14),
              _DemoStep(
                icon: Icons.camera_alt_outlined,
                text:
                    'Submit a rice pest image for AI-assisted identification.',
              ),
              SizedBox(height: 10),
              _DemoStep(
                icon: Icons.menu_book_outlined,
                text: 'Browse the pest library and practical farming tips.',
              ),
              SizedBox(height: 10),
              _DemoStep(
                icon: Icons.groups_outlined,
                text: 'Connect with the farming community and check active alerts.',
              ),
              SizedBox(height: 14),
              Text(
                'Identification results are decision support and should be confirmed when uncertain.',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _getStarted();
            },
            child: const Text('Try Identification'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const SafeAssetImage('assets/images/rice_field_background.png'),
          const ColoredBox(color: Color(0x4D07160D)),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontalPadding = constraints.maxWidth < 600
                    ? 16.0
                    : 36.0;
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    constraints.maxWidth < 600 ? 12 : 14,
                    horizontalPadding,
                    28,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PublicNav(onAbout: _scrollAbout),
                          SizedBox(
                            height: constraints.maxWidth < 600 ? 18 : 24,
                          ),
                          _heroSection(
                            constraints.maxWidth - horizontalPadding * 2,
                          ),
                          SizedBox(
                            height: constraints.maxWidth < 600 ? 22 : 10,
                          ),
                          _featureHighlights(),
                          const SizedBox(height: 18),
                          LayoutBuilder(
                            builder: (context, sectionConstraints) {
                              if (sectionConstraints.maxWidth < 980) {
                                return Column(
                                  children: [
                                    _whyUseSection(sectionConstraints.maxWidth),
                                    const SizedBox(height: 18),
                                    _latestAlertSection(),
                                  ],
                                );
                              }
                              return Row(
                                children: [
                                  Expanded(
                                    flex: 6,
                                    child: _whyUseSection(
                                      sectionConstraints.maxWidth * 0.6,
                                    ),
                                  ),
                                  const SizedBox(width: 18),
                                  Expanded(
                                    flex: 4,
                                    child: _latestAlertSection(),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 18),
                          _statsSection(),
                          const SizedBox(height: 18),
                          KeyedSubtree(key: _aboutKey, child: _aboutSection()),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroSection(double width) {
    final compact = width < 820;
    return LayoutBuilder(
      builder: (context, constraints) {
        final titleSize = constraints.maxWidth < 480 ? 30.0 : 36.0;
        final copy = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'AgriAssist: A Machine Learning-Based Rice Pest Identification and Community Agricultural Support',
              style: TextStyle(
                color: Colors.white,
                fontSize: titleSize,
                height: 1.04,
                fontWeight: FontWeight.w800,
                shadows: const [
                  Shadow(color: Color(0x66000000), blurRadius: 10),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Identify rice pests using AI, learn from expert tips, and connect with a farming community for healthier and higher yields.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                height: 1.4,
                shadows: [Shadow(color: Color(0x66000000), blurRadius: 8)],
              ),
            ),
            const SizedBox(height: 22),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: _getStarted,
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: const Text('Get Started'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    shape: const StadiumBorder(),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _showDemoDialog,
                  icon: const Icon(Icons.play_arrow, size: 18),
                  label: const Text('Watch Demo'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white, width: 1.4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    shape: const StadiumBorder(),
                  ),
                ),
              ],
            ),
          ],
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              copy,
              const SizedBox(height: 18),
              Center(
                child: _HeroCircles(
                  compact: true,
                  availableWidth: constraints.maxWidth,
                ),
              ),
            ],
          );
        }

        return SizedBox(
          height: 290,
          child: Row(
            children: [
              Expanded(flex: 6, child: copy),
              const SizedBox(width: 20),
              Expanded(
                flex: 5,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _HeroCircles(
                    compact: false,
                    availableWidth: constraints.maxWidth,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _featureHighlights() {
    const features = [
      _FeatureData(
        Icons.camera_alt_outlined,
        'AI Pest Identification',
        '/identify',
      ),
      _FeatureData(Icons.spa_outlined, 'Expert Farming Tips', '/tips'),
      _FeatureData(Icons.groups_outlined, 'Active Community', '/community'),
      _FeatureData(
        Icons.notifications_active_outlined,
        'Pest Alerts',
        '/alerts',
      ),
      _FeatureData(Icons.eco_outlined, 'Sustainable Farming', '/tips'),
    ];

    return WhiteCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      radius: 22,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 740) {
            return Row(
              children: [
                for (var index = 0; index < features.length; index++) ...[
                  if (index > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _Feature(
                      features[index],
                      () => context.go(features[index].path),
                    ),
                  ),
                ],
              ],
            );
          }
          final itemWidth = (constraints.maxWidth - 20) / 2;
          return Wrap(
            alignment: WrapAlignment.spaceAround,
            runSpacing: 16,
            children: [
              for (final feature in features)
                SizedBox(
                  width: itemWidth,
                  child: _Feature(feature, () => context.go(feature.path)),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _whyUseSection(double width) {
    return Container(
      padding: EdgeInsets.all(width < 560 ? 20 : 18),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5E8),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final benefits = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              _Benefit('Fast & Accurate Detection'),
              SizedBox(height: 10),
              _Benefit('Practical Farming Guidance'),
              SizedBox(height: 10),
              _Benefit('Community Knowledge Sharing'),
            ],
          );
          final introduction = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Row(
                children: [
                  Icon(Icons.eco, color: AppColors.primary, size: 24),
                  SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Why Use AgriAssist?',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Text(
                'A smart and community-driven platform that helps farmers detect rice pests early, access reliable agricultural knowledge, and make informed farming decisions.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: AppColors.text,
                ),
              ),
            ],
          );

          if (constraints.maxWidth < 620) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [introduction, const SizedBox(height: 20), benefits],
            );
          }
          return Row(
            children: [
              Expanded(flex: 5, child: introduction),
              const SizedBox(width: 22),
              Container(width: 1, height: 100, color: const Color(0xFFB7CFB5)),
              const SizedBox(width: 22),
              Expanded(flex: 5, child: benefits),
            ],
          );
        },
      ),
    );
  }

  Widget _latestAlertSection() {
    final card = WhiteCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.notifications_active,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Latest Pest Alert',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forest,
                  ),
                ),
              ),
              if (_latestAlert != null && !_alertLoading)
                _severityBadge(_latestAlert!['severity']?.toString()),
            ],
          ),
          const SizedBox(height: 8),
          if (_alertLoading)
            const SizedBox(
              height: 74,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_alertError != null)
            _loadError(
              message: 'Could not load pest alerts.',
              error: _alertError!,
              onRetry: _loadAlert,
            )
          else if (_latestAlert == null)
            const _EmptyAlert()
          else
            InkWell(
              onTap: () => context.go('/alerts'),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    _alertImage(_latestAlert!),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _latestAlert!['title']?.toString() ??
                                'Untitled alert',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.forest,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _latestAlert!['content']?.toString() ??
                                _latestAlert!['description']?.toString() ??
                                '',
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.3,
                              color: AppColors.muted,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right,
                      color: AppColors.forest,
                      size: 24,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );

    return Semantics(label: 'Latest pest alert', child: card);
  }

  Widget _alertImage(Map<String, dynamic> alert) {
    final text =
        '${alert['title'] ?? ''} ${alert['content'] ?? alert['description'] ?? ''}';
    final imageUrl = alert['image_url']?.toString();
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          _api.resolveUrl(imageUrl),
          width: 72,
          height: 72,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              _alertImagePlaceholder(),
        ),
      );
    }
    for (final pest in activePestCatalog) {
      if (text.toLowerCase().contains(pest.name.toLowerCase())) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset(
            pest.slug == 'brown-planthopper'
                ? 'assets/images/pests/brown_planthopper (2).png'
                : pest.asset,
            width: 72,
            height: 72,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                _alertImagePlaceholder(),
          ),
        );
      }
    }
    return _alertImagePlaceholder();
  }

  Widget _alertImagePlaceholder() {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(
        Icons.notifications_none,
        color: AppColors.primary,
        size: 30,
      ),
    );
  }

  Widget _severityBadge(String? severity) {
    final normalized = (severity ?? '').toUpperCase();
    final color = switch (normalized) {
      'HIGH' => AppColors.danger,
      'MEDIUM' || 'IMPORTANT' => AppColors.warning,
      'LOW' => AppColors.primary,
      _ => AppColors.muted,
    };
    final label = switch (normalized) {
      'HIGH' => 'High Risk',
      'MEDIUM' || 'IMPORTANT' => 'Medium Risk',
      'LOW' => 'Low Risk',
      '' => 'Unrated',
      _ => severity!,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _loadError({
    required String message,
    required String error,
    required Future<void> Function() onRetry,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
          error,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Retry'),
          ),
        ),
      ],
    );
  }

  Widget _statsSection() {
    if (_statsLoading) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.forestDeep,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white70),
        ),
        child: const Center(
          child: SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2.5,
            ),
          ),
        ),
      );
    }
    if (_statsError != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.forestDeep,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white70),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Homepage statistics could not be loaded: $_statsError',
                style: const TextStyle(color: Colors.white),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(
              onPressed: _loadStats,
              child: const Text('Retry', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }

    final stats = _publicStats ?? const <String, dynamic>{};
    final entries = [
      _StatData(
        Icons.groups_outlined,
        'Registered Farmers',
        _statValue(stats['registered_farmers']),
      ),
      _StatData(
        Icons.camera_alt_outlined,
        'Pest Identifications',
        _statValue(stats['identifications']),
      ),
      _StatData(
        Icons.menu_book_outlined,
        'Pest Library Entries',
        _statValue(stats['library_entries']),
      ),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        color: AppColors.forestDeep,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white70, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 620) {
            return Wrap(
              alignment: WrapAlignment.spaceAround,
              runSpacing: 20,
              children: [
                for (final entry in entries)
                  SizedBox(
                    width: (constraints.maxWidth - 24) / 2,
                    child: _statItem(entry),
                  ),
              ],
            );
          }
          return Row(
            children: [
              for (var index = 0; index < entries.length; index++) ...[
                if (index > 0)
                  Container(
                    width: 1,
                    height: 38,
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    color: AppColors.primary.withValues(alpha: 0.65),
                  ),
                Expanded(child: _statItem(entries[index])),
              ],
            ],
          );
        },
      ),
    );
  }

  String _statValue(dynamic value) {
    if (value is num) return value.toInt().toString();
    if (value is String && value.trim().isNotEmpty) return value;
    return '—';
  }

  Widget _statItem(_StatData data) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(data.icon, color: const Color(0xFFE5F4E4), size: 34),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data.value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Text(
                data.label,
                style: const TextStyle(fontSize: 12, color: Colors.white70),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _aboutSection() {
    return WhiteCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'About AgriAssist',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'AgriAssist is a smart agricultural platform designed to help farmers identify rice pests using artificial intelligence, access expert farming tips, and connect with a supportive community of agricultural practitioners.',
            style: TextStyle(fontSize: 15, height: 1.5, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          const Text(
            'Our mission is to empower farmers with modern technology and community knowledge so they can make informed decisions for healthier crops and sustainable agricultural practices.',
            style: TextStyle(fontSize: 15, height: 1.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _FeatureData {
  const _FeatureData(this.icon, this.label, this.path);

  final IconData icon;
  final String label;
  final String path;
}

class _Feature extends StatelessWidget {
  const _Feature(this.data, this.onTap);

  final _FeatureData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: data.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: AppColors.mint,
                child: Icon(data.icon, color: AppColors.primary, size: 25),
              ),
              const SizedBox(height: 7),
              Text(
                data.label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.check_circle, color: AppColors.primary, size: 21),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyAlert extends StatelessWidget {
  const _EmptyAlert();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(Icons.notifications_none, color: AppColors.muted, size: 30),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'No active pest alerts are available right now.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoStep extends StatelessWidget {
  const _DemoStep({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    );
  }
}

class _StatData {
  const _StatData(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;
}

class _HeroCircles extends StatelessWidget {
  const _HeroCircles({required this.compact, required this.availableWidth});

  final bool compact;
  final double availableWidth;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      final pestSize = (availableWidth * 0.39).clamp(112.0, 154.0);
      final leafSize = (availableWidth * 0.43).clamp(120.0, 168.0);
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _circle('assets/images/rice_pest_hero.png', pestSize, caption: true),
          const SizedBox(width: 12),
          _circle('assets/images/rice_leaf_closeup.png', leafSize),
        ],
      );
    }
    return SizedBox(
      width: 430,
      height: 290,
      child: Stack(
        children: [
          Positioned(
            right: 0,
            top: 0,
            child: _circle('assets/images/rice_leaf_closeup.png', 202),
          ),
          Positioned(
            left: 18,
            bottom: 0,
            child: _circle(
              'assets/images/rice_pest_hero.png',
              180,
              caption: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _circle(String asset, double size, {bool caption = false}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 5),
        boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 16)],
      ),
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            SafeAssetImage(asset, fit: BoxFit.cover),
            if (caption)
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  color: const Color(0xE6106A3A),
                  child: const Text(
                    'AI-Powered Pest Identification',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
