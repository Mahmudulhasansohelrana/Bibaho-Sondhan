import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class AppUpdateResult {
  final String currentVersion;
  final String latestVersion;
  final Uri releaseUrl;
  final bool updateAvailable;

  const AppUpdateResult({
    required this.currentVersion,
    required this.latestVersion,
    required this.releaseUrl,
    required this.updateAvailable,
  });
}

class AppUpdateService {
  static const _latestReleaseApi =
      'https://api.github.com/repos/Mahmudulhasansohelrana/Bibaho-Sondhan/releases/latest';

  // The share link points directly to the APK asset in the latest GitHub release.
  static const appShareLink =
      'https://github.com/Mahmudulhasansohelrana/Bibaho-Sondhan/releases/latest/download/app-release.apk';

  // Keep the existing update-download link unchanged.
  static const appDownloadLink = 'https://tinyurl.com/y2pnjusk';

  Future<AppUpdateResult> checkForUpdate() async {
    final package = await PackageInfo.fromPlatform();
    final response = await http.get(
      Uri.parse(_latestReleaseApi),
      headers: const {
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
      },
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('Release তথ্য পাওয়া যায়নি (' + response.statusCode.toString() + ')');
    }

    final release = jsonDecode(response.body);
    if (release is! Map<String, dynamic>) {
      throw Exception('Release তথ্যের ফরম্যাট সঠিক নয়।');
    }

    final tag = (release['tag_name'] ?? '').toString().trim();
    final assets = release['assets'];
    final hasApk = assets is List && assets.any((asset) =>
        asset is Map<String, dynamic> &&
        (asset['name'] ?? '').toString().toLowerCase().endsWith('.apk'));

    if (tag.isEmpty || !hasApk) {
      throw Exception('সর্বশেষ Release-এ APK পাওয়া যায়নি।');
    }

    final latest = tag.replaceFirst(RegExp(r'^[vV]'), '');
    final current = package.version;
    return AppUpdateResult(
      currentVersion: current,
      latestVersion: latest,
      releaseUrl: Uri.parse(appDownloadLink),
      updateAvailable: _compareVersions(latest, current) > 0,
    );
  }

  static int _compareVersions(String a, String b) {
    List<int> parse(String value) {
      final core = value.split('+').first.split('-').first;
      return core.split('.').map((part) => int.tryParse(part) ?? 0).toList();
    }

    final left = parse(a);
    final right = parse(b);
    final length = left.length > right.length ? left.length : right.length;
    for (var i = 0; i < length; i++) {
      final x = i < left.length ? left[i] : 0;
      final y = i < right.length ? right[i] : 0;
      if (x != y) return x.compareTo(y);
    }
    return 0;
  }

  static Future<bool> openRelease(Uri url) async {
    return launchUrl(url, mode: LaunchMode.externalApplication);
  }
}
