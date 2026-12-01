import 'dart:convert';

/// One part of an asymmetric work interval ("tanda"), e.g. "Sprint, 30 s".
class AsymmetricPart {
  final String name;
  final int seconds;

  const AsymmetricPart({this.name = "", required this.seconds});

  Map<String, dynamic> toJson() => {'name': name, 'seconds': seconds};

  factory AsymmetricPart.fromJson(Map<String, dynamic> json) => AsymmetricPart(
        name: (json['name'] ?? "").toString(),
        seconds: json['seconds'] is int ? json['seconds'] : 0,
      );
}

/// Optional "serie asimétrica" mode: each work interval is split into
/// consecutive parts with their own duration, optionally separated by a
/// short pause.
///
/// The work time of the timer is the total of the parts. If the parts add
/// up to less, the remaining time is added as one last part. Pauses between
/// parts are extra time, not part of that total.
class AsymmetricSettings {
  final bool enabled;
  final List<AsymmetricPart> parts;
  final int pauseSeconds;

  const AsymmetricSettings({
    this.enabled = false,
    this.parts = const [],
    this.pauseSeconds = 0,
  });

  static const AsymmetricSettings disabled = AsymmetricSettings();

  AsymmetricSettings copyWith({
    bool? enabled,
    List<AsymmetricPart>? parts,
    int? pauseSeconds,
  }) =>
      AsymmetricSettings(
        enabled: enabled ?? this.enabled,
        parts: parts ?? this.parts,
        pauseSeconds: pauseSeconds ?? this.pauseSeconds,
      );

  /// Sum of the parts entered by the user (ignoring empty ones).
  int get partsSeconds =>
      parts.where((p) => p.seconds > 0).fold(0, (a, p) => a + p.seconds);

  /// Whether the mode actually changes the intervals.
  bool get isActive => enabled && partsSeconds > 0;

  /// True when the parts add up to more than [workTime].
  bool exceeds(int workTime) => isActive && partsSeconds > workTime;

  /// The parts used for one work interval of [workTime] seconds, including
  /// the automatic last part with the remaining time.
  List<AsymmetricPart> effectiveParts(int workTime) {
    final result = parts.where((p) => p.seconds > 0).toList();
    final remaining = workTime - partsSeconds;
    if (remaining > 0) {
      result.add(AsymmetricPart(seconds: remaining));
    }
    return result;
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'parts': parts.map((p) => p.toJson()).toList(),
        'pauseSeconds': pauseSeconds,
      };

  factory AsymmetricSettings.fromJson(Map<String, dynamic> json) {
    final rawParts = json['parts'];
    return AsymmetricSettings(
      enabled: json['enabled'] == true,
      parts: rawParts is List
          ? rawParts
              .whereType<Map>()
              .map((p) => AsymmetricPart.fromJson(Map<String, dynamic>.from(p)))
              .toList()
          : const [],
      pauseSeconds: json['pauseSeconds'] is int ? json['pauseSeconds'] : 0,
    );
  }

  /// Database column value (TEXT). Null or invalid means disabled.
  String encode() => jsonEncode(toJson());

  static AsymmetricSettings decode(Object? value) {
    if (value is Map) {
      return AsymmetricSettings.fromJson(Map<String, dynamic>.from(value));
    }
    if (value is String && value.isNotEmpty) {
      try {
        return AsymmetricSettings.fromJson(
            Map<String, dynamic>.from(jsonDecode(value) as Map));
      } catch (_) {
        return disabled;
      }
    }
    return disabled;
  }
}
