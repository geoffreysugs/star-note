/// Reference photographs for targets and their credits
/// (`assets/images/targets/credits.json`).
///
/// Every bundled image is public domain, CC0, CC BY or CC BY-SA as stated on
/// its own Wikimedia Commons file page. No image of the Sun is bundled.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

const String targetPhotoDirectory = 'assets/images/targets/';
const String targetPhotoCreditsPath = '${targetPhotoDirectory}credits.json';

/// One bundled photograph and what its licence asks us to say about it.
class TargetPhoto {
  const TargetPhoto({
    required this.id,
    required this.file,
    required this.width,
    required this.height,
    required this.title,
    required this.author,
    required this.licence,
    required this.source,
    required this.modified,
    required this.changes,
    this.licenceUrl,
  });

  factory TargetPhoto.fromJson(Map<String, Object?> json) => TargetPhoto(
    id: json['id']! as String,
    file: json['file']! as String,
    width: json['width']! as int,
    height: json['height']! as int,
    title: json['title']! as String,
    author: json['author']! as String,
    licence: json['licence']! as String,
    licenceUrl: json['licenceUrl'] as String?,
    source: json['source']! as String,
    modified: json['modified']! as bool,
    changes: json['changes']! as String,
  );

  /// `m1`..`m110`, `moon`, a planet name or a lower-case catalogue id
  /// (`ngc7000`).
  final String id;
  final String file;
  final int width;
  final int height;

  /// File name on Wikimedia Commons.
  final String title;
  final String author;
  final String licence;
  final String? licenceUrl;

  /// The file page the licence was read from.
  final String source;
  final bool modified;
  final String changes;

  String get assetPath => '$targetPhotoDirectory$file';

  /// The photo key for a target, or null for targets that never have one.
  static String? keyFor({
    int? messierNumber,
    String? bodyName,
    String? catalogId,
  }) {
    if (messierNumber != null) return 'm$messierNumber';
    return bodyName ?? catalogId?.toLowerCase();
  }

  /// `NGC 188` for `ngc0188`, `C 14` for `c014`; Messier ids become `M31`.
  static String designationFor(String id) {
    final String upper = id.toUpperCase();
    final RegExpMatch? m = RegExp(r'^(NGC|IC|C|ESO)0*(\d.*)$')
        .firstMatch(upper);
    return m == null ? upper : '${m[1]} ${m[2]}';
  }
}

/// All credits, read once per bundle.
abstract final class TargetPhotos {
  static Map<String, TargetPhoto>? _cache;

  /// The credits if [load] has already finished.
  static Map<String, TargetPhoto>? get cached => _cache;

  static Map<String, TargetPhoto> parse(String source) {
    final Map<String, Object?> root =
        jsonDecode(source) as Map<String, Object?>;
    return Map<String, TargetPhoto>.unmodifiable(<String, TargetPhoto>{
      for (final Object? item in root['images']! as List<Object?>)
        (item! as Map<String, Object?>)['id']! as String: TargetPhoto.fromJson(
          item as Map<String, Object?>,
        ),
    });
  }

  static Future<Map<String, TargetPhoto>> load([AssetBundle? bundle]) async {
    final Map<String, TargetPhoto>? known = _cache;
    if (known != null) return known;
    // Not loadString: it decodes large files on another isolate.
    final data = await (bundle ?? rootBundle).load(targetPhotoCreditsPath);
    return _cache = parse(
      utf8.decode(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      ),
    );
  }
}
