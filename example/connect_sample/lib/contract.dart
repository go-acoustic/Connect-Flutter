/// The sample apps' UI contract with the mobile E2E suite
/// (aipoweredmarketer/ac-sdk-mobile-ui-e2e-tests, `SampleId.java` and
/// `ScreenName.java` in `src/main/java/com/acoustic/page/contract`).
///
/// Keep every value byte-identical to the Java file. Each id is set through
/// `Semantics(identifier:)`, which Flutter posts as the Android resource-id
/// and the iOS accessibility identifier, the two the suite finds controls by.
library;

/// Control identifiers, as in `SampleId.java`.
abstract final class SampleId {
  static const String tabIdentity = 'tab_identity';
  static const String tabBehaviour = 'tab_behaviour';

  static const String btnOpenShowcase = 'btn_open_showcase';
  static const String btnOpenVerification = 'btn_open_verification';
  static const String txtConnectProfile = 'txt_connect_profile';

  static const String btnIdentityDefaulted = 'btn_identity_defaulted';
  static const String btnIdentityExplicit = 'btn_identity_explicit';
  static const String txtIdentityDefaultsResult = 'txt_identity_defaults_result';
}

/// Screen names the sample logs in its screen views and layouts, as in
/// `ScreenName.java`. The plugin's navigator observer logs a route's
/// `RouteSettings.name`.
abstract final class ScreenName {
  static const String identity = 'Identity';
  static const String behaviour = 'Behaviour';
  static const String showcase = 'Showcase';
  static const String verification = 'Verification';
}
