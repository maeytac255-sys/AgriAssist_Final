class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.userType,
    required this.location,
    this.avatarUrl,
  });

  final int id;
  final String fullName;
  final String username;
  final String email;
  final String userType;
  final String location;
  final String? avatarUrl;

  bool get isAdmin => userType == 'Administrator';
  String get firstName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? fullName : parts.first;
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as int,
      fullName: json['full_name'] as String? ?? '',
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      userType: json['user_type'] as String? ?? 'Farmer',
      location: json['location'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}

class PestInfo {
  const PestInfo({
    required this.id,
    required this.slug,
    required this.commonName,
    this.scientificName,
    required this.description,
    required this.symptoms,
    required this.damage,
    required this.management,
  });

  final int id;
  final String slug;
  final String commonName;
  final String? scientificName;
  final String description;
  final String symptoms;
  final String damage;
  final String management;

  factory PestInfo.fromJson(Map<String, dynamic> json) {
    return PestInfo(
      id: json['id'] as int? ?? 0,
      slug: json['slug'] as String? ?? '',
      commonName: json['common_name'] as String? ?? '',
      scientificName: json['scientific_name'] as String?,
      description: json['description'] as String? ?? '',
      symptoms: json['symptoms'] as String? ?? '',
      damage: json['damage'] as String? ?? '',
      management: json['management'] as String? ?? '',
    );
  }
}

class IdentificationRecord {
  const IdentificationRecord({
    required this.id,
    required this.predictedLabel,
    required this.confidence,
    required this.createdAt,
    this.commonName,
    this.slug,
    this.imageFilename,
    this.management,
  });

  final int id;
  final String predictedLabel;
  final double confidence;
  final DateTime? createdAt;
  final String? commonName;
  final String? slug;
  final String? imageFilename;
  final String? management;

  factory IdentificationRecord.fromJson(Map<String, dynamic> json) {
    return IdentificationRecord(
      id: json['id'] as int? ?? 0,
      predictedLabel:
          json['predicted_label'] as String? ??
          json['common_name'] as String? ??
          '',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'].toString()),
      commonName: json['common_name'] as String?,
      slug: json['slug'] as String?,
      imageFilename: json['image_filename'] as String?,
      management: json['management'] as String?,
    );
  }
}

class TipInfo {
  const TipInfo({
    required this.id,
    required this.title,
    required this.content,
    this.category,
    this.createdAt,
  });

  final int id;
  final String title;
  final String content;
  final String? category;
  final DateTime? createdAt;

  factory TipInfo.fromJson(Map<String, dynamic> json) {
    return TipInfo(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      content: json['content'] as String? ?? '',
      category: json['category'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'].toString()),
    );
  }
}

class AlertInfo {
  const AlertInfo({
    required this.id,
    required this.title,
    required this.content,
    required this.severity,
    this.createdAt,
  });

  final int id;
  final String title;
  final String content;
  final String severity;
  final DateTime? createdAt;

  factory AlertInfo.fromJson(Map<String, dynamic> json) {
    return AlertInfo(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      content: json['content'] as String? ?? '',
      severity: json['severity'] as String? ?? 'INFO',
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'].toString()),
    );
  }

  String get riskLabel {
    switch (severity.toUpperCase()) {
      case 'HIGH':
        return 'High Risk';
      case 'IMPORTANT':
      case 'MEDIUM':
        return 'Medium Risk';
      default:
        return 'Low Risk';
    }
  }
}

class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.title,
    required this.content,
    this.category,
    this.fullName,
    this.userType,
    this.imageUrl,
    this.createdAt,
    this.isOwner = false,
  });

  final int id;
  final String title;
  final String content;
  final String? category;
  final String? fullName;
  final String? userType;
  final String? imageUrl;
  final DateTime? createdAt;
  final bool isOwner;

  factory CommunityPost.fromJson(Map<String, dynamic> json) {
    return CommunityPost(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      content: json['content'] as String? ?? '',
      category: json['category'] as String?,
      fullName: json['full_name'] as String?,
      userType: json['user_type'] as String?,
      imageUrl: json['image_url'] as String? ?? json['image_path'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'].toString()),
      isOwner: json['is_owner'] as bool? ?? false,
    );
  }
}

class IdentifyResult {
  const IdentifyResult({
    required this.detected,
    required this.label,
    required this.confidence,
    this.slug,
    this.pest,
    this.imageUrl,
    this.detections = const [],
  });

  final bool detected;
  final String label;
  final double confidence;
  final String? slug;
  final PestInfo? pest;
  final String? imageUrl;
  final List<Map<String, dynamic>> detections;

  factory IdentifyResult.fromJson(Map<String, dynamic> json) {
    final prediction = json['prediction'] as Map<String, dynamic>? ?? {};
    final pestJson = json['pest'];
    return IdentifyResult(
      detected: prediction['detected'] == true,
      label:
          prediction['label'] as String? ?? 'No supported rice pest detected',
      confidence: (prediction['confidence'] as num?)?.toDouble() ?? 0,
      slug: prediction['slug'] as String?,
      pest: pestJson is Map<String, dynamic>
          ? PestInfo.fromJson(pestJson)
          : null,
      imageUrl: json['image_url'] as String?,
      detections:
          (prediction['detections'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .toList() ??
          const [],
    );
  }
}

class DashboardMetric {
  const DashboardMetric({required this.period, required this.value});

  final String period;
  final int value;

  factory DashboardMetric.fromJson(Map<String, dynamic> json) {
    return DashboardMetric(
      period: (json['period'] ?? '').toString(),
      value: (json['value'] as num?)?.toInt() ?? 0,
    );
  }
}

class DashboardActivity {
  const DashboardActivity({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.timestamp,
  });

  final int? id;
  final String type;
  final String title;
  final String description;
  final DateTime? timestamp;

  factory DashboardActivity.fromJson(Map<String, dynamic> json) {
    return DashboardActivity(
      id: json['id'] is num ? (json['id'] as num).toInt() : null,
      type: (json['type'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      timestamp: json['timestamp'] == null
          ? null
          : DateTime.tryParse(json['timestamp'].toString()),
    );
  }
}

class DashboardPestDistribution {
  const DashboardPestDistribution({
    required this.label,
    required this.value,
    required this.percentage,
  });

  final String label;
  final int value;
  final double percentage;

  factory DashboardPestDistribution.fromJson(Map<String, dynamic> json) {
    return DashboardPestDistribution(
      label: (json['label'] ?? '').toString(),
      value: (json['value'] as num?)?.toInt() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0,
    );
  }
}

class DashboardWeather {
  const DashboardWeather({
    required this.available,
    required this.location,
    required this.message,
    this.temperature,
    this.humidity,
    this.rainfall,
    this.wind,
    this.condition,
    this.updatedAt,
  });

  final bool available;
  final String location;
  final String message;
  final double? temperature;
  final double? humidity;
  final double? rainfall;
  final double? wind;
  final String? condition;
  final DateTime? updatedAt;

  factory DashboardWeather.fromJson(Map<String, dynamic> json) {
    return DashboardWeather(
      available: json['available'] == true,
      location: (json['location'] ?? 'Current farm').toString(),
      message: (json['message'] ?? '').toString(),
      temperature: (json['temperature'] as num?)?.toDouble(),
      humidity: (json['humidity'] as num?)?.toDouble(),
      rainfall: (json['rainfall'] as num?)?.toDouble(),
      wind: (json['wind'] as num?)?.toDouble(),
      condition: json['condition']?.toString(),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.tryParse(json['updated_at'].toString()),
    );
  }
}

class DashboardData {
  const DashboardData({
    required this.identifications,
    required this.pests,
    required this.communityPosts,
    required this.activeAlerts,
    required this.recent,
    this.identificationsThisWeek = 0,
    this.latestTip,
    this.latestAlerts = const [],
    this.analytics = const [],
    this.topPest = const DashboardPestDistribution(
      label: 'No data',
      value: 0,
      percentage: 0,
    ),
    this.successfulIdentifications = 0,
    this.pestDistribution = const [],
    this.recentActivity = const [],
    this.weather = const DashboardWeather(
      available: false,
      location: 'Current farm',
      message: 'Live weather is unavailable for this location right now.',
    ),
  });

  final int identifications;
  final int identificationsThisWeek;
  final int pests;
  final int communityPosts;
  final int activeAlerts;
  final List<IdentificationRecord> recent;
  final TipInfo? latestTip;
  final List<AlertInfo> latestAlerts;
  final List<DashboardMetric> analytics;
  final DashboardPestDistribution topPest;
  final int successfulIdentifications;
  final List<DashboardPestDistribution> pestDistribution;
  final List<DashboardActivity> recentActivity;
  final DashboardWeather weather;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    return DashboardData(
      identifications: (json['identifications'] as num?)?.toInt() ?? 0,
      identificationsThisWeek:
          (json['identifications_this_week'] as num?)?.toInt() ?? 0,
      pests: (json['pests'] as num?)?.toInt() ?? 0,
      communityPosts: (json['community_posts'] as num?)?.toInt() ?? 0,
      activeAlerts: (json['active_alerts'] as num?)?.toInt() ?? 0,
      recent: (json['recent_identifications'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(IdentificationRecord.fromJson)
          .toList(),
      latestTip: json['latest_tip'] is Map<String, dynamic>
          ? TipInfo.fromJson(json['latest_tip'] as Map<String, dynamic>)
          : null,
      latestAlerts: (json['latest_alerts'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AlertInfo.fromJson)
          .toList(),
      analytics: (json['analytics'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(DashboardMetric.fromJson)
          .toList(),
      topPest: json['top_pest'] is Map<String, dynamic>
          ? DashboardPestDistribution.fromJson(
              json['top_pest'] as Map<String, dynamic>,
            )
          : const DashboardPestDistribution(
              label: 'No data',
              value: 0,
              percentage: 0,
            ),
      successfulIdentifications:
          (json['successful_identifications'] as num?)?.toInt() ?? 0,
      pestDistribution: (json['pest_distribution'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(DashboardPestDistribution.fromJson)
          .toList(),
      recentActivity: (json['recent_activity'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(DashboardActivity.fromJson)
          .toList(),
      weather: json['weather'] is Map<String, dynamic>
          ? DashboardWeather.fromJson(json['weather'] as Map<String, dynamic>)
          : const DashboardWeather(
              available: false,
              location: 'Current farm',
              message:
                  'Live weather is unavailable for this location right now.',
            ),
    );
  }
}
