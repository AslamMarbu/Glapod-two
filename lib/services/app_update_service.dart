import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

class AppUpdateService {
  static const String apiUrl = 'https://edmaster.in/api/app-version';

  /// Checks the installed app version against the minimum
  /// version configured in the Laravel backend.
  static Future<Map<String, dynamic>> checkUpdate() async {
    try {
      debugPrint('========== APP UPDATE CHECK ==========');

      // 1. Get installed application information
      final packageInfo = await PackageInfo.fromPlatform();

      final currentVersion = packageInfo.version;

      debugPrint('APP NAME: ${packageInfo.appName}');
      debugPrint('PACKAGE: ${packageInfo.packageName}');
      debugPrint('CURRENT VERSION: $currentVersion');
      debugPrint('API URL: $apiUrl');

      // 2. Call Laravel API
      final response = await http
          .get(Uri.parse(apiUrl), headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 15));

      debugPrint('API STATUS CODE: ${response.statusCode}');
      debugPrint('API RESPONSE: ${response.body}');

      // 3. Validate HTTP response
      if (response.statusCode != 200) {
        throw Exception('Version API returned HTTP ${response.statusCode}');
      }

      // 4. Decode JSON response
      final dynamic decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw Exception('Invalid API response format');
      }

      final data = decoded;

      if (data['status'] != true) {
        throw Exception(data['message'] ?? 'Invalid version response');
      }

      // 5. Read backend version information
      final latestVersion = data['latest_version']?.toString() ?? '';

      final minimumVersion = data['minimum_version']?.toString() ?? '';

      final forceUpdate =
          data['force_update'] == true ||
          data['force_update'] == 1 ||
          data['force_update'] == '1';

      final storeUrl = data['store_url']?.toString() ?? '';

      final releaseNotes = data['release_notes']?.toString() ?? '';

      if (latestVersion.isEmpty || minimumVersion.isEmpty) {
        throw Exception('Version information is missing');
      }

      debugPrint('LATEST VERSION: $latestVersion');
      debugPrint('MINIMUM VERSION: $minimumVersion');
      debugPrint('FORCE UPDATE: $forceUpdate');

      // 6. Compare installed version with minimum version
      final comparison = compareVersions(currentVersion, minimumVersion);

      final updateRequired = comparison < 0;

      debugPrint('VERSION COMPARISON: $comparison');
      debugPrint('UPDATE REQUIRED: $updateRequired');
      debugPrint('======================================');

      // 7. Return information to SplashScreen
      return {
        'current_version': currentVersion,
        'latest_version': latestVersion,
        'minimum_version': minimumVersion,
        'update_required': updateRequired,
        'force_update': forceUpdate,
        'store_url': storeUrl,
        'release_notes': releaseNotes,
      };
    } catch (e, stackTrace) {
      debugPrint('========== UPDATE CHECK ERROR ==========');
      debugPrint('ERROR: $e');
      debugPrint('$stackTrace');
      debugPrint('========================================');

      rethrow;
    }
  }

  /// Compares two version strings.
  ///
  /// Returns:
  /// -1 = Current version is older
  ///  0 = Both versions are equal
  ///  1 = Current version is newer
  ///
  /// Examples:
  /// 1.0.0 vs 1.1.0 = -1
  /// 1.1.0 vs 1.1.0 = 0
  /// 1.2.0 vs 1.1.0 = 1
  static int compareVersions(String current, String minimum) {
    final currentParts = _parseVersion(current);
    final minimumParts = _parseVersion(minimum);

    final length = currentParts.length > minimumParts.length
        ? currentParts.length
        : minimumParts.length;

    for (int i = 0; i < length; i++) {
      final currentPart = i < currentParts.length ? currentParts[i] : 0;

      final minimumPart = i < minimumParts.length ? minimumParts[i] : 0;

      if (currentPart < minimumPart) return -1;
      if (currentPart > minimumPart) return 1;
    }

    return 0;
  }

  /// Converts version strings into numeric parts.
  static List<int> _parseVersion(String version) {
    final cleaned = version.trim();

    if (cleaned.isEmpty) {
      throw FormatException('Empty version string');
    }

    final parts = cleaned.split('.');

    return parts.map((part) {
      final number = int.tryParse(part);

      if (number == null || number < 0) {
        throw FormatException('Invalid version number: $version');
      }

      return number;
    }).toList();
  }
}
