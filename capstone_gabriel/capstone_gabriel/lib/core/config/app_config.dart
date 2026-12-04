class AppConfig {
  final String appName;

  final String authEmailDomain;

  final String tileUrlTemplate;

  final String userAgentPackageName;

  final String photoFolderName;

  final double defaultMapZoom;

  final double defaultLatitude;

  final double defaultLongitude;

  const AppConfig({
    required this.appName,

    required this.authEmailDomain,

    required this.tileUrlTemplate,

    required this.userAgentPackageName,

    required this.photoFolderName,

    required this.defaultMapZoom,

    required this.defaultLatitude,

    required this.defaultLongitude,
  });

  factory AppConfig.fromJson(Map<String, dynamic> json) => AppConfig(
    appName: json['appName'] as String,

    authEmailDomain: json['authEmailDomain'] as String,

    tileUrlTemplate: json['tileUrlTemplate'] as String,

    userAgentPackageName: json['userAgentPackageName'] as String,

    photoFolderName: json['photoFolderName'] as String,

    defaultMapZoom: (json['defaultMapZoom'] as num).toDouble(),

    defaultLatitude: (json['defaultLatitude'] as num).toDouble(),

    defaultLongitude: (json['defaultLongitude'] as num).toDouble(),
  );
}
