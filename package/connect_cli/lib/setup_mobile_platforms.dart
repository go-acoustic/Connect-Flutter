import 'dart:io';

class SetupMobilePlatforms {
  void run(String flutterDir, String projectDir) {
    // Check if android and ios directories exist
    if (!Directory('$projectDir/android').existsSync() ||
        !Directory('$projectDir/ios').existsSync()) {
      stdout.writeln(
        "Error with Flutter project's root directory. Please confirm the directory contains an android and ios directory.",
      );
      exit(1);
    }

    // Set up Android
    // Copy assets from plugin to flutter project
    print("\nCopying Android assets");
    bool androidSuccess = copyAssets(
      '$flutterDir/automation/android/',
      '$projectDir/android/app/src/main/assets/',
    );

    if (androidSuccess) {
      stdout.writeln("Complete Copying Android assets\n");
    } else {
      exit(1);
    }

    // Update build gradle
    String androidBuildGradle = '$projectDir/android/app/build.gradle';

    // Check if build.gradle file exists
    if (!File(androidBuildGradle).existsSync()) {
      stdout.writeln(
        "Error: build.gradle file not found at $androidBuildGradle",
      );
      androidBuildGradle = '$projectDir/android/app/build.gradle.kts';
      stdout.writeln(
        "Error: I will now try to use build.gradle.kts file at $androidBuildGradle",
      );
    }

    updateBuildGradle(androidBuildGradle);

    if (!androidSuccess) {
      stdout.writeln("Android environment problem copy assets. \n");
    }
  }

  bool copyAssets(String sourceDir, String destinationDir) {
    try {
      Directory(destinationDir).createSync(recursive: true);
      Process.runSync('cp', ['-r', sourceDir, destinationDir]);
      return true;
    } catch (e) {
      stdout.writeln('Failed to copy assets: $e');
      return false;
    }
  }

  void updateBuildGradle(String androidBuildGradle) {
    String content = File(androidBuildGradle).readAsStringSync();
    content = content.replaceFirstMapped(
      RegExp(
        r'^([ \t]*)(minSdkVersion|minSdk)(\s*=\s*|[ \t]+)(flutter\.minSdkVersion|\d+)',
        multiLine: true,
      ),
      (m) {
        final value = int.tryParse(m[4]!);
        return value != null && value >= 26 ? m[0]! : '${m[1]}${m[2]}${m[3]}26';
      },
    );
    File(androidBuildGradle).writeAsStringSync(content);
  }
}

void main(List<String> args) {
  // String currentProjectDir = Directory.current.path;
  // String pluginRoot = getPluginPath(currentProjectDir);

  // Get the Flutter project path from the environment variable
  // final flutterProjectPath = Platform.environment['FLUTTER_PROJECT_PATH'];
  // print(flutterProjectPath);
  // print(Platform.resolvedExecutable);

  // if (pluginRoot.isEmpty) {
  //   print('Error: FLUTTER_PROJECT_PATH environment variable not set.');
  //   exit(1);
  // }

  if (args.length != 2) {
    print('Usage: dart run flutter_setup.dart <flutterDir> <projectDir>');
    exit(1);
  }

  String flutterDir = args[0];
  String projectDir = args[1];

  print(flutterDir);
  print(projectDir);

  SetupMobilePlatforms().run(flutterDir, projectDir);
}
