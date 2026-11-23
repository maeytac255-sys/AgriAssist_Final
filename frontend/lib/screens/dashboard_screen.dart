import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../data/pest_catalog.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';

const _distributionPalette = [
  Color(0xFF2E7D32),
  Color(0xFF8BC34A),
  Color(0xFFFB8C00),
  Color(0xFF26A69A),
  Color(0xFF7E57C2),
  Color(0xFFEF5350),
];

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardData? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await context.read<AuthService>().api.dashboard();
      if (mounted) setState(() => _data = data);
    } catch (error, stackTrace) {
      debugPrint('Dashboard load failed: $error\n$stackTrace');
      if (mounted) {
        setState(() {
          _error = error is ApiException
              ? error.message
              : 'Unable to load dashboard data.';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 18) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().user;
    final now = DateTime.now();
    final error = _error;
    return ColoredBox(
      color: AppColors.mintSoft,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.eco, color: AppColors.primary, size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_greeting()}, ${user?.firstName ?? ''}!',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          "Here's an overview of your farming activity.",
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        DateFormat('MMMM d, yyyy').format(now),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        DateFormat('EEEE').format(now),
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => context.go('/alerts'),
                    icon: const Icon(
                      Icons.notifications_outlined,
                      color: AppColors.forest,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_loading) const LinearProgressIndicator(),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    error,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ),
              Expanded(
                child: ListView(
                  children: [
                    _statRow(),
                    const SizedBox(height: 14),
                    _dashboardSectionGrid(),
                    const SizedBox(height: 14),
                    _actionsAndAlerts(),
                    const SizedBox(height: 14),
                    _activityAndBanner(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statRow() {
    final week = _data?.identificationsThisWeek ?? 0;
    final cards = [
      _StatCard(
        icon: Icons.biotech_outlined,
        value: '${_data?.identifications ?? 0}',
        label: 'Identifications',
        background: const Color(0xFFE8F6EC),
        iconBackground: const Color(0xFFD4EDDA),
        subtitle: week > 0
            ? '$week new this week'
            : 'No new identifications this week',
        subtitleColor: week > 0 ? AppColors.primary : AppColors.muted,
        showTrend: week > 0,
        onTap: () => context.go('/history'),
      ),
      _StatCard(
        icon: Icons.menu_book_outlined,
        value: '${_data?.pests ?? 0}',
        label: 'Pests in Library',
        background: const Color(0xFFEEF4FF),
        iconBackground: const Color(0xFFD9E6FF),
        subtitle: 'View all pests →',
        subtitleColor: const Color(0xFF3D6FD8),
        onTap: () => context.go('/library'),
      ),
      _StatCard(
        icon: Icons.forum_outlined,
        value: '${_data?.communityPosts ?? 0}',
        label: 'Community Posts',
        background: const Color(0xFFEEF2FB),
        iconBackground: const Color(0xFFDDE4F7),
        subtitle: 'View community →',
        subtitleColor: const Color(0xFF5B6BC0),
        onTap: () => context.go('/community'),
      ),
      _StatCard(
        icon: Icons.warning_amber_rounded,
        value: '${_data?.activeAlerts ?? 0}',
        label: 'Active Alerts',
        background: const Color(0xFFFDECEC),
        iconBackground: const Color(0xFFF8D7DA),
        subtitle: 'View alerts →',
        subtitleColor: const Color(0xFFC62828),
        onTap: () => context.go('/alerts'),
      ),
    ];

    final wide = MediaQuery.of(context).size.width > 980;
    if (!wide) {
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: cards
            .map((card) => SizedBox(width: 260, child: card))
            .toList(),
      );
    }
    return Row(
      children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(child: cards[i]),
        ],
      ],
    );
  }

  Widget _dashboardSectionGrid() {
    final wide = MediaQuery.of(context).size.width > 1100;
    final analytics = WhiteCard(child: _analyticsBody());
    final distribution = WhiteCard(child: _distributionBody());
    final weather = _weatherCard();

    if (!wide) {
      return Column(
        children: [
          analytics,
          const SizedBox(height: 12),
          distribution,
          const SizedBox(height: 12),
          weather,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 5, child: analytics),
          const SizedBox(width: 12),
          Expanded(flex: 4, child: distribution),
          const SizedBox(width: 12),
          Expanded(flex: 4, child: weather),
        ],
      ),
    );
  }

  Widget _analyticsBody() {
    final analytics = _data?.analytics ?? const <DashboardMetric>[];
    final successful = _data?.successfulIdentifications ?? 0;
    final total = _data?.identifications ?? 0;
    final rate = total == 0 ? 0.0 : (successful / total) * 100;
    final top = _data?.topPest;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.show_chart, color: AppColors.primary, size: 18),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Identification Analytics',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F6F4),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Last 7 days',
                style: TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: SizedBox(
                height: 168,
                child: analytics.isEmpty
                    ? const Center(
                        child: Text('No identification history available yet.'),
                      )
                    : _MiniLineChart(data: analytics),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  _insightTile(
                    icon: Icons.eco_outlined,
                    title: 'Most Detected Pest',
                    value: top == null || top.value == 0
                        ? 'No data'
                        : top.label,
                    detail: top == null || top.value == 0
                        ? 'No successful identifications yet'
                        : '${top.value} detection${top.value == 1 ? '' : 's'} (${top.percentage.toStringAsFixed(1)}%)',
                  ),
                  const SizedBox(height: 10),
                  _insightTile(
                    icon: Icons.check_circle_outline,
                    title: 'Total Successful Analysis',
                    value: '$successful / $total',
                    detail: total == 0
                        ? 'No analyses recorded yet'
                        : '${rate.toStringAsFixed(0)}% success rate',
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _insightTile({
    required IconData icon,
    required String title,
    required String value,
    required String detail,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF6FBF7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _distributionBody() {
    final items =
        _data?.pestDistribution ?? const <DashboardPestDistribution>[];
    final total = items.fold<int>(0, (sum, item) => sum + item.value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pest Distribution',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Text('No identified pests yet.'),
          )
        else
          Row(
            children: [
              SizedBox(
                width: 132,
                height: 132,
                child: _DonutChart(data: items, total: total),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color:
                                    _distributionPalette[i %
                                        _distributionPalette.length],
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                items[i].label,
                                style: const TextStyle(fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '${items[i].value} (${items[i].percentage.toStringAsFixed(1)}%)',
                              style: const TextStyle(
                                fontSize: 11,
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
      ],
    );
  }

  Widget _weatherCard() {
    final weather = _data?.weather;
    final available = weather?.available ?? false;
    final condition = weather?.condition;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Weather & Farm Conditions',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 120),
                          child: Text(
                            weather?.location ?? 'Current farm',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.primary,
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: available
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    _weatherIcon(weather?.condition),
                                    color: const Color(0xFFF9A825),
                                    size: 28,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${weather?.temperature?.toStringAsFixed(0) ?? '–'}°C',
                                    style: const TextStyle(
                                      fontSize: 34,
                                      fontWeight: FontWeight.w800,
                                      height: 1,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                condition != null && condition.isNotEmpty
                                    ? condition
                                    : 'Current conditions',
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _weatherLine(
                              Icons.water_drop_outlined,
                              'Humidity',
                              '${weather?.humidity?.toStringAsFixed(0) ?? '–'}%',
                            ),
                            _weatherLine(
                              Icons.grain_outlined,
                              'Rainfall',
                              '${weather?.rainfall?.toStringAsFixed(1) ?? '–'} mm',
                            ),
                            _weatherLine(
                              Icons.air,
                              'Wind',
                              '${weather?.wind?.toStringAsFixed(1) ?? '–'} km/h',
                            ),
                          ],
                        ),
                      ],
                    )
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        weather?.message ?? 'Live weather is unavailable for this location right now.',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 10),
            const SizedBox(
              height: 92,
              child: SafeAssetImage(
                'assets/images/rice_field_background.png',
                fit: BoxFit.cover,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _weatherLine(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.muted),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
          const SizedBox(width: 10),
          Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _actionsAndAlerts() {
    final wide = MediaQuery.of(context).size.width > 1100;
    final actions = WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Actions',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 620;
              final items = [
                _QuickActionCard(
                  label: 'Identify Rice Pest',
                  caption: 'Upload an image',
                  icon: Icons.camera_alt_outlined,
                  color: const Color(0xFFDFF5E6),
                  onTap: () => context.go('/identify'),
                ),
                _QuickActionCard(
                  label: 'Pest Library',
                  caption: 'Explore pest info',
                  icon: Icons.menu_book_outlined,
                  color: const Color(0xFFE3F2FD),
                  onTap: () => context.go('/library'),
                ),
                _QuickActionCard(
                  label: 'View My History',
                  caption: 'Check past records',
                  icon: Icons.history_outlined,
                  color: const Color(0xFFEDE7F6),
                  onTap: () => context.go('/history'),
                ),
                _QuickActionCard(
                  label: 'Community Support',
                  caption: 'Ask & share',
                  icon: Icons.groups_outlined,
                  color: const Color(0xFFFFF0E0),
                  onTap: () => context.go('/community'),
                ),
              ];
              if (compact) {
                return Wrap(spacing: 10, runSpacing: 10, children: items);
              }
              return Row(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(child: items[i]),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
    final alerts = WhiteCard(child: _latestAlertsBody());
    if (!wide) {
      return Column(children: [actions, const SizedBox(height: 12), alerts]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 7, child: actions),
        const SizedBox(width: 12),
        Expanded(flex: 5, child: alerts),
      ],
    );
  }

  Widget _latestAlertsBody() {
    final alerts = _data?.latestAlerts ?? const <AlertInfo>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Latest Pest Alerts',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            TextButton(
              onPressed: () => context.go('/alerts'),
              child: const Text('View All →', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
        if (alerts.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('No active pest alerts right now.'),
          )
        else
          ...alerts.take(3).map(_alertRow),
      ],
    );
  }

  Widget _alertRow(AlertInfo alert) {
    final color = _alertColor(alert.severity);
    final asset =
        pestAssetFor(alert.title)?.asset ??
        'assets/images/rice_leaf_closeup.png';
    final createdAt = alert.createdAt;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => context.go('/alerts'),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 46,
                height: 46,
                child: SafeAssetImage(asset),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          alert.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _severityLabel(alert.severity),
                          style: TextStyle(
                            color: color,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        createdAt == null
                            ? ''
                            : DateFormat('MMM d, yyyy')
                                  .format(createdAt.toLocal()),
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    alert.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                      height: 1.35,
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

  Widget _activityAndBanner() {
    final wide = MediaQuery.of(context).size.width > 1100;
    final activity = WhiteCard(child: _recentActivityBody());
    final banner = _banner();
    if (!wide) {
      return Column(children: [activity, const SizedBox(height: 12), banner]);
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 7, child: activity),
          const SizedBox(width: 12),
          Expanded(flex: 5, child: banner),
        ],
      ),
    );
  }

  Widget _recentActivityBody() {
    final items = _data?.recentActivity ?? const <DashboardActivity>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Recent Activity',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            TextButton(
              onPressed: () => context.go('/history'),
              child: const Text('View All →', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('No recent user activity recorded yet.'),
          )
        else
          ...items.take(5).map((activity) {
            final timestamp = activity.timestamp;
            return InkWell(
              onTap: () => _activityTap(activity),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.mint,
                      child: Icon(
                        _activityIcon(activity.type),
                        color: AppColors.primary,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activity.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            timestamp == null
                                ? 'Just now'
                                : DateFormat('MMM d, yyyy • hh:mm a')
                                      .format(timestamp.toLocal()),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.muted),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _banner() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 188,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const SafeAssetImage(
              'assets/images/rice_field_background.png',
              fit: BoxFit.cover,
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xE0124A2C),
                    const Color(0xCC1F7A4C),
                    AppColors.primary.withValues(alpha: 0.55),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.eco, color: Colors.white, size: 28),
                  SizedBox(height: 10),
                  Text(
                    'Healthy Rice, Brighter Future',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Monitor. Identify. Protect.',
                    style: TextStyle(color: Color(0xFFE4F5EA), fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _activityTap(DashboardActivity activity) {
    switch (activity.type) {
      case 'community_post':
        context.go('/community');
        break;
      case 'identification':
      default:
        context.go('/history');
        break;
    }
  }

  Color _alertColor(String value) {
    final severity = value.toUpperCase();
    if (severity == 'HIGH' || severity == 'IMPORTANT') return AppColors.danger;
    if (severity == 'MEDIUM') return AppColors.warning;
    return AppColors.primary;
  }

  String _severityLabel(String value) {
    final severity = value.toUpperCase();
    if (severity == 'HIGH' || severity == 'IMPORTANT') return 'High';
    if (severity == 'MEDIUM') return 'Medium';
    return 'Low';
  }

  IconData _activityIcon(String type) {
    switch (type) {
      case 'community_post':
        return Icons.forum_outlined;
      case 'identification':
      default:
        return Icons.eco_outlined;
    }
  }

  IconData _weatherIcon(String? condition) {
    final value = (condition ?? '').toLowerCase();
    if (value.contains('rain') || value.contains('drizzle')) {
      return Icons.umbrella_outlined;
    }
    if (value.contains('thunder')) {
      return Icons.thunderstorm_outlined;
    }
    if (value.contains('cloud') || value.contains('overcast')) {
      return Icons.wb_cloudy_outlined;
    }
    if (value.contains('fog')) {
      return Icons.cloud_outlined;
    }
    return Icons.wb_sunny_outlined;
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.background,
    required this.iconBackground,
    required this.subtitle,
    required this.subtitleColor,
    required this.onTap,
    this.showTrend = false,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color background;
  final Color iconBackground;
  final String subtitle;
  final Color subtitleColor;
  final VoidCallback onTap;
  final bool showTrend;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: iconBackground,
                    child: Icon(icon, color: AppColors.forest, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  if (showTrend) ...[
                    Icon(Icons.arrow_upward, size: 12, color: subtitleColor),
                    const SizedBox(width: 2),
                  ],
                  Flexible(
                    child: Text(
                      subtitle,
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniLineChart extends StatelessWidget {
  const _MiniLineChart({required this.data});

  final List<DashboardMetric> data;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _LineChartPainter(data),
      child: const SizedBox.expand(),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  const _LineChartPainter(this.data);

  final List<DashboardMetric> data;

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    const left = 28.0;
    const bottom = 22.0;
    const top = 8.0;
    final chart = Rect.fromLTRB(
      left,
      top,
      size.width - 6,
      size.height - bottom,
    );
    final maxValue = data.fold<int>(
      0,
      (value, item) => math.max(value, item.value),
    );
    final yMax = math.max(5, ((maxValue + 4) ~/ 5) * 5);

    final gridPaint = Paint()
      ..color = const Color(0xFFE6EEE9)
      ..strokeWidth = 1;
    final textPainter = TextPainter(textDirection: ui.TextDirection.ltr);

    for (var i = 0; i <= 4; i++) {
      final y = chart.bottom - (chart.height * i / 4);
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
      textPainter.text = TextSpan(
        text: '${(yMax * i / 4).round()}',
        style: const TextStyle(fontSize: 9, color: AppColors.muted),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(0, y - 6));
    }

    Offset pointFor(int index, int value) {
      final dx = data.length == 1
          ? chart.center.dx
          : chart.left + (chart.width * index / (data.length - 1));
      final dy = chart.bottom - (chart.height * (value / yMax));
      return Offset(dx, dy);
    }

    final path = Path();
    final fill = Path();
    for (var i = 0; i < data.length; i++) {
      final point = pointFor(i, data[i].value);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
        fill.moveTo(point.dx, chart.bottom);
        fill.lineTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
        fill.lineTo(point.dx, point.dy);
      }
    }
    fill.lineTo(pointFor(data.length - 1, data.last.value).dx, chart.bottom);
    fill.close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x552E7D32), Color(0x052E7D32)],
        ).createShader(chart),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    final dotFill = Paint()..color = Colors.white;
    final dotStroke = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < data.length; i++) {
      final point = pointFor(i, data[i].value);
      canvas.drawCircle(point, 4, dotFill);
      canvas.drawCircle(point, 4, dotStroke);

      final label = _shortDate(data[i].period);
      textPainter.text = TextSpan(
        text: label,
        style: const TextStyle(fontSize: 9, color: AppColors.muted),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(point.dx - textPainter.width / 2, chart.bottom + 6),
      );
    }
  }

  String _shortDate(String period) {
    final parsed = DateTime.tryParse(period);
    if (parsed != null) return DateFormat('MMM d').format(parsed);
    return period.length >= 7 ? period.substring(5) : period;
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) =>
      oldDelegate.data != data;
}

class _DonutChart extends StatelessWidget {
  const _DonutChart({required this.data, required this.total});

  final List<DashboardPestDistribution> data;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: const Size.square(132),
          painter: _DonutPainter([
            for (var i = 0; i < data.length; i++)
              _ChartSlice(
                fraction: total <= 0 ? 0 : data[i].value / total,
                color: _distributionPalette[i % _distributionPalette.length],
              ),
          ]),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$total',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const Text(
              'Total',
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ],
        ),
      ],
    );
  }
}

class _ChartSlice {
  const _ChartSlice({required this.fraction, required this.color});

  final double fraction;
  final Color color;
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.slices);

  final List<_ChartSlice> slices;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 8;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.butt;
    var start = -math.pi / 2;
    for (final slice in slices) {
      final sweep = slice.fraction * math.pi * 2;
      paint.color = slice.color;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        false,
        paint,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) => true;
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.label,
    required this.caption,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String caption;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.forest),
              const SizedBox(height: 12),
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                caption,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
