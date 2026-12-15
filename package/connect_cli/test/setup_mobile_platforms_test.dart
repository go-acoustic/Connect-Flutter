import 'dart:io';

import 'package:connect_cli/setup_mobile_platforms.dart';
import 'package:test/test.dart';

String _update(String fileName, String content) {
  final dir = Directory.systemTemp.createTempSync('connect_cli_test');
  try {
    final file = File('${dir.path}/$fileName')..writeAsStringSync(content);
    SetupMobilePlatforms().updateBuildGradle(file.path);
    return file.readAsStringSync();
  } finally {
    dir.deleteSync(recursive: true);
  }
}

void main() {
  group('updateBuildGradle', () {
    test('raises the flutter.minSdkVersion token to 26', () {
      expect(
        _update('build.gradle', '    minSdkVersion flutter.minSdkVersion\n'),
        '    minSdkVersion 26\n',
      );
      expect(
        _update('build.gradle.kts', '        minSdk = flutter.minSdkVersion\n'),
        '        minSdk = 26\n',
      );
    });

    test('raises a literal 21 in Groovy and Kotlin DSL', () {
      expect(
        _update('build.gradle', '    minSdkVersion 21\n    targetSdkVersion 34\n'),
        '    minSdkVersion 26\n    targetSdkVersion 34\n',
      );
      expect(
        _update('build.gradle.kts', '        minSdk = 21\n        targetSdk = 34\n'),
        '        minSdk = 26\n        targetSdk = 34\n',
      );
    });

    test('keeps a literal of 26 or higher', () {
      expect(
        _update('build.gradle', '    minSdkVersion 26\n'),
        '    minSdkVersion 26\n',
      );
      expect(
        _update('build.gradle', '    minSdkVersion 30\n'),
        '    minSdkVersion 30\n',
      );
      expect(
        _update('build.gradle.kts', '        minSdk = 30\n'),
        '        minSdk = 30\n',
      );
    });

    test('skips a commented-out line and raises the real one', () {
      expect(
        _update('build.gradle', '    // minSdkVersion 21\n    minSdkVersion 21\n'),
        '    // minSdkVersion 21\n    minSdkVersion 26\n',
      );
    });
  });
}
