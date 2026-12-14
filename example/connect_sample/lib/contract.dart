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

  static const String btnShowcaseOpenDetail = 'btn_showcase_open_detail';
  static const String btnShowcaseTap = 'btn_showcase_tap';
  static const String txtShowcaseTaps = 'txt_showcase_taps';
  static const String fieldShowcaseNote = 'field_showcase_note';
  static const String fieldShowcaseSecret = 'field_showcase_secret';
  static const String btnSendCustomEvent = 'btn_send_custom_event';
  static const String txtCustomEventResult = 'txt_custom_event_result';
  static const String btnSendNestedSignal = 'btn_send_nested_signal';
  static const String btnSendFlatSignal = 'btn_send_flat_signal';
  static const String txtSignalResult = 'txt_signal_result';
  static const String btnShowcaseException = 'btn_showcase_exception';
  static const String txtShowcaseExceptionResult = 'txt_showcase_exception_result';
  static const String btnShowcaseDialog = 'btn_showcase_dialog';
  static const String txtShowcaseDialogResult = 'txt_showcase_dialog_result';

  /// Not in `SampleId.java`: the Flutter dialog's own buttons, which the
  /// suite's platform-alert locators do not match.
  static const String btnShowcaseDialogOk = 'btn_showcase_dialog_ok';
  static const String btnShowcaseDialogCancel = 'btn_showcase_dialog_cancel';
  static const String btnOpenReplayModalOpaque = 'btn_open_replay_modal_opaque';
  static const String btnOpenReplayModalTransparent = 'btn_open_replay_modal_transparent';
  static const String fieldReplayModalNote = 'field_replay_modal_note';
  static const String btnReplayModalAction = 'btn_replay_modal_action';
  static const String btnCloseReplayModal = 'btn_close_replay_modal';
  static const String txtReplayModalResult = 'txt_replay_modal_result';
  static const String btnShowcasePushDetail = 'btn_showcase_push_detail';
  static const String btnShowcaseBack = 'btn_showcase_back';

  static const String btnCaptureDisable = 'btn_capture_disable';
  static const String btnCaptureEnable = 'btn_capture_enable';
  static const String txtCaptureState = 'txt_capture_state';

  /// Not built: it shows only under AutoStart false, which the plugin lacks.
  static const String txtCaptureConsentPending = 'txt_capture_consent_pending';

  static const String fieldMasked = 'field_masked';
  static const String maskRulesLabelled = 'mask_rules_labelled';
  static const String maskRulesUnlabelled = 'mask_rules_unlabelled';
  static const String maskRulesCard = 'mask_rules_card';
  static const String maskRulesEmailField = 'mask_rules_email_field';
  static const String maskRulesPassword = 'mask_rules_password';
  static const String maskRulesTyped = 'mask_rules_typed';
  static const String btnMaskRulesSend = 'btn_mask_rules_send';
  static const String btnMaskRulesReveal = 'btn_mask_rules_reveal';
  static const String txtMaskRulesResult = 'txt_mask_rules_result';
  static const String txtFocusEvents = 'txt_focus_events';
  static const String focusProbeField = 'focus_probe_field';
  static const String btnFocusOther = 'btn_focus_other';

  static const String btnOpenScreenViews = 'btn_open_screen_views';
  static const String btnScreenViewsBack = 'btn_screen_views_back';
  static const String btnCaseBack = 'btn_case_back';
  static const String btnScreenviewSendAll = 'btn_screenview_send_all';
  static const String btnScreenviewQuickVisit = 'btn_screenview_quick_visit';
  static const String a11yImplicit = 'a11y_implicit';
  static const String a11yValue = 'a11y_value';

  /// The accessibility-masking card's rows; `SampleId.java` names the middle
  /// one only in this list.
  static const List<String> accessibilityMaskRows = [
    a11yImplicit,
    'a11y_explicit',
    a11yValue,
  ];
  static const String txtScreenviewResult = 'txt_screenview_result';
  static const String btnCaseRelog = 'btn_case_relog';
  static const String txtCaseRelogResult = 'txt_case_relog_result';
  static const String btnCasePushNext = 'btn_case_push_next';

  static const String btnOpenGestures = 'btn_open_gestures';
  static const String gestureLongPress = 'gesture_long_press';
  static const String gestureDoubleTap = 'gesture_double_tap';
  static const String gestureSwipe = 'gesture_swipe';
  static const String gesturePinchZoom = 'gesture_pinch_zoom';
  static const String txtGesturesLast = 'tv_gestures_last';

  /// The Screen Views button that logs case [caseId]'s name directly.
  static String screenviewDirect(String caseId) => 'btn_screenview_$caseId';

  /// The Screen Views button that opens case [caseId]'s own screen.
  static String navigateTo(String caseId) => 'btn_navigate_$caseId';
}

/// Screen names the sample logs in its screen views and layouts, as in
/// `ScreenName.java`. The plugin's navigator observer logs a route's
/// `RouteSettings.name`.
abstract final class ScreenName {
  static const String identity = 'Identity';
  static const String behaviour = 'Behaviour';
  static const String showcase = 'Showcase';
  static const String verification = 'Verification';

  /// The screen the replay modals log.
  static const String replayModal = 'Replay modal';

  /// The Showcase detail chain stops at this depth.
  static const int maxShowcaseDepth = 5;

  /// `Showcase detail` for the first screen of the chain, then
  /// `Showcase detail 2` and so on up to [maxShowcaseDepth].
  static String showcaseDetail(int depth) {
    RangeError.checkValueInInterval(depth, 1, maxShowcaseDepth, 'depth');
    return depth == 1 ? 'Showcase detail' : 'Showcase detail $depth';
  }

  static const String screenViews = 'Screen Views';
  static const String gestures = 'Gestures';
}
