import 'package:flutter/services.dart';

/// The channel the runners answer `connectProfile` on: Android from the
/// launching intent's string extra `connectProfile`, iOS from the launch
/// argument `-connectProfile <name>`.
const MethodChannel launchChannel = MethodChannel(
  'co.acoustic.connect.connect_sample/launch',
);

/// The SDK configuration profile the E2E suite asked for at launch, or null.
Future<String?> readConnectProfile() =>
    launchChannel.invokeMethod<String>('connectProfile');

/// The Behaviour hub's profile line, as the native samples word it.
///
/// This sample applies no profile yet, so a named one is reported the way the
/// native samples report a name they do not know.
String connectProfileLine(String? name) =>
    name == null || name.isEmpty ? 'Profile: default' : 'Profile: unknown $name';
