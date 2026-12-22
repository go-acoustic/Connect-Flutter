import 'dart:convert';
import 'dart:io';

import 'package:connect_flutter_plugin/connect_flutter_plugin.dart';
import 'package:connect_sample/connect_profile.dart';
import 'package:connect_sample/contract.dart';
import 'package:connect_sample/main.dart';
import 'package:connect_sample/screen_view_cases.dart';
import 'package:connect_sample/screen_views.dart';
import 'package:connect_sample/screens.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> pluginCalls;
  late Set<String> failingMethods;
  String? launchProfile;

  setUp(() {
    pluginCalls = [];
    failingMethods = {};
    launchProfile = null;
    messenger.setMockMethodCallHandler(
      const MethodChannel('connect_flutter_plugin'),
      (call) async {
        pluginCalls.add(call);
        if (failingMethods.contains(call.method)) {
          throw PlatformException(code: 'failed');
        }
        // What the plugin's own calls expect back from a running SDK.
        return switch (call.method) {
          'getGlobalConfiguration' => '{}',
          'logPerformanceEvent' => true,
          // The AutoLayout the iOS plugin loads from this sample's config.
          'getStringItemForKey' when call.arguments['key'] == 'AutoLayout' =>
            jsonEncode(
              jsonDecode(File('ConnectConfig.json').readAsStringSync())
                  ['Connect']['layoutConfigIos']['AutoLayout'],
            ),
          _ => null,
        };
      },
    );
    messenger.setMockMethodCallHandler(launchChannel, (call) async {
      expect(call.method, 'connectProfile');
      return launchProfile;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(
      const MethodChannel('connect_flutter_plugin'),
      null,
    );
    messenger.setMockMethodCallHandler(launchChannel, null);
  });

  Future<void> launch(WidgetTester tester) async {
    final testErrorHandler = FlutterError.onError;
    await tester.pumpWidget(Connect(child: const ConnectSampleApp()));
    // Connect forwards Flutter errors to the SDK; a failed expect would then
    // hang the test instead of failing it.
    FlutterError.onError = testErrorHandler;
    await tester.pumpAndSettle();
  }

  Future<void> tapFinder(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapId(WidgetTester tester, String id) =>
      tapFinder(tester, find.bySemanticsIdentifier(id));

  // A tap also posts its pointer events through the plugin.
  List<Object?> signalsLogged() => [
    for (final call in pluginCalls)
      if (call.method == 'logSignal') call.arguments['data'],
  ];

  List<Object?> screensLoaded() => [
    for (final call in pluginCalls)
      if (call.method == 'screenview' && call.arguments['tlType'] == 'LOAD')
        call.arguments['logicalPageName'],
  ];

  String labelOf(WidgetTester tester, String id) =>
      tester.getSemantics(find.bySemanticsIdentifier(id)).label;

  void expectSelected(WidgetTester tester, String id, bool selected) => expect(
    tester.getSemantics(find.bySemanticsIdentifier(id)),
    isSemantics(isSelected: selected),
  );

  // Every card of a screen built at once, so that a finder needs no scroll;
  // a focused field's cursor does not blink, so that frames settle.
  void tallView(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 12000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    EditableText.debugDeterministicCursor = true;
    addTearDown(() => EditableText.debugDeterministicCursor = false);
  }

  Future<void> openVerification(WidgetTester tester) async {
    await launch(tester);
    await tapId(tester, SampleId.tabBehaviour);
    await tapId(tester, SampleId.btnOpenVerification);
  }

  Future<void> openScreenViews(WidgetTester tester) async {
    await openVerification(tester);
    await tapId(tester, SampleId.btnOpenScreenViews);
  }

  // The direct screenview calls: navigation passes the screen's layout.
  List<(Object?, Object?)> directLoads() => [
    for (final call in pluginCalls)
      if (call.method == 'screenview' &&
          call.arguments['tlType'] == 'LOAD' &&
          call.arguments['layoutParameters'] == null)
        (call.arguments['logicalPageName'], call.arguments['referrer']),
  ];

  List<Object?> screensUnloaded() => [
    for (final call in pluginCalls)
      if (call.method == 'logScreenViewContextUnLoad') call.arguments['name'],
  ];

  String valueOf(WidgetTester tester, String id) =>
      tester.getSemantics(find.bySemanticsIdentifier(id)).getSemanticsData().value;

  void expectIds(Iterable<String> ids) {
    for (final id in ids) {
      expect(find.bySemanticsIdentifier(id), findsOneWidget, reason: id);
    }
  }

  test('the contract values are byte-identical to SampleId.java and ScreenName.java', () {
    expect(SampleId.tabIdentity, 'tab_identity');
    expect(SampleId.tabBehaviour, 'tab_behaviour');
    expect(SampleId.btnOpenShowcase, 'btn_open_showcase');
    expect(SampleId.btnOpenVerification, 'btn_open_verification');
    expect(SampleId.txtConnectProfile, 'txt_connect_profile');
    expect(SampleId.btnIdentityDefaulted, 'btn_identity_defaulted');
    expect(SampleId.btnIdentityExplicit, 'btn_identity_explicit');
    expect(SampleId.txtIdentityDefaultsResult, 'txt_identity_defaults_result');
    expect(ScreenName.identity, 'Identity');
    expect(ScreenName.behaviour, 'Behaviour');
    expect(ScreenName.showcase, 'Showcase');
    expect(ScreenName.verification, 'Verification');
  });

  testWidgets('back pops only the open tab', (tester) async {
    final semantics = tester.ensureSemantics();
    await launch(tester);
    await tapId(tester, SampleId.tabBehaviour);
    await tapId(tester, SampleId.btnOpenVerification);
    await tapId(tester, SampleId.tabIdentity);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapId(tester, SampleId.tabBehaviour);
    expect(
      find.bySemanticsIdentifier(SampleId.btnIdentityDefaulted),
      findsOneWidget,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.bySemanticsIdentifier(SampleId.btnOpenShowcase), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('each screen loads under its contract name', (tester) async {
    final semantics = tester.ensureSemantics();
    await launch(tester);
    await tapId(tester, SampleId.tabBehaviour);
    await tapId(tester, SampleId.btnOpenShowcase);
    await tapId(tester, SampleId.tabBehaviour);
    await tapId(tester, SampleId.btnOpenVerification);

    expect(screensLoaded(), [
      ScreenName.identity,
      ScreenName.behaviour,
      ScreenName.showcase,
      ScreenName.behaviour,
      ScreenName.verification,
    ]);
    semantics.dispose();
  });

  testWidgets('a screen loads with the screen before as referrer, and again on the way back', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openVerification(tester);

    pluginCalls.clear();
    await tapId(tester, SampleId.btnOpenScreenViews);
    await tapId(tester, SampleId.btnScreenViewsBack);

    expect(
      [
        for (final call in pluginCalls)
          if (call.method == 'screenview' && call.arguments['tlType'] == 'LOAD')
            '${call.arguments['logicalPageName']} <- ${call.arguments['referrer']}',
      ],
      [
        '${ScreenName.screenViews} <- ${ScreenName.verification}',
        '${ScreenName.verification} <- ${ScreenName.screenViews}',
      ],
    );
    semantics.dispose();
  });

  testWidgets('popping to the tab root loads only the root, with the screen left as referrer', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openScreenViews(tester);

    pluginCalls.clear();
    await tapId(tester, SampleId.tabBehaviour);

    expect(screensUnloaded(), [ScreenName.screenViews, ScreenName.verification]);
    expect(
      [
        for (final call in pluginCalls)
          if (call.method == 'screenview' && call.arguments['tlType'] == 'LOAD')
            '${call.arguments['logicalPageName']} <- ${call.arguments['referrer']}',
      ],
      ['${ScreenName.behaviour} <- ${ScreenName.screenViews}'],
    );
    semantics.dispose();
  });

  testWidgets('opens on the Identity tab with both tab ids', (tester) async {
    final semantics = tester.ensureSemantics();
    await launch(tester);

    expect(find.bySemanticsIdentifier(SampleId.tabIdentity), findsOneWidget);
    expect(find.bySemanticsIdentifier(SampleId.tabBehaviour), findsOneWidget);
    expectSelected(tester, SampleId.tabIdentity, true);
    expectSelected(tester, SampleId.tabBehaviour, false);
    expect(find.text(ScreenName.identity), findsWidgets);
    expect(find.bySemanticsIdentifier(SampleId.btnOpenShowcase), findsNothing);
    semantics.dispose();
  });

  testWidgets('the Behaviour hub shows its ids and the default profile', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await launch(tester);
    await tapId(tester, SampleId.tabBehaviour);

    expectSelected(tester, SampleId.tabBehaviour, true);
    expect(find.bySemanticsIdentifier(SampleId.btnOpenShowcase), findsOneWidget);
    expect(
      find.bySemanticsIdentifier(SampleId.btnOpenVerification),
      findsOneWidget,
    );
    expect(labelOf(tester, SampleId.txtConnectProfile), 'Profile: default');
    semantics.dispose();
  });

  testWidgets('the hub names the launch profile', (tester) async {
    final semantics = tester.ensureSemantics();
    launchProfile = 'no-screenshots';
    await launch(tester);
    await tapId(tester, SampleId.tabBehaviour);

    expect(
      labelOf(tester, SampleId.txtConnectProfile),
      'Profile: unknown no-screenshots',
    );
    semantics.dispose();
  });

  testWidgets('Showcase opens under its screen name; the tab pops back', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await launch(tester);
    await tapId(tester, SampleId.tabBehaviour);
    await tapId(tester, SampleId.btnOpenShowcase);

    expect(find.text(ScreenName.showcase), findsOneWidget);
    expect(find.bySemanticsIdentifier(SampleId.btnOpenShowcase), findsNothing);

    await tapId(tester, SampleId.tabBehaviour);
    expect(find.bySemanticsIdentifier(SampleId.btnOpenShowcase), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a tab keeps its screen and logs it again when reopened', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await launch(tester);
    await tapId(tester, SampleId.tabBehaviour);
    await tapId(tester, SampleId.btnOpenVerification);
    await tapId(tester, SampleId.tabIdentity);

    expect(
      find.bySemanticsIdentifier(SampleId.btnIdentityDefaulted),
      findsNothing,
    );

    pluginCalls.clear();
    await tapId(tester, SampleId.tabBehaviour);
    expect(
      find.bySemanticsIdentifier(SampleId.btnIdentityDefaulted),
      findsOneWidget,
    );
    expect(screensLoaded(), [ScreenName.verification]);
    semantics.dispose();
  });

  testWidgets('Verification logs the defaulted and the explicit identity', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tallView(tester);
    await launch(tester);
    await tapId(tester, SampleId.tabBehaviour);
    await tapId(tester, SampleId.btnOpenVerification);

    expect(find.text(ScreenName.verification), findsOneWidget);
    expect(
      find.bySemanticsIdentifier(SampleId.btnIdentityExplicit),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier(SampleId.txtIdentityDefaultsResult),
      findsNothing,
    );

    pluginCalls.clear();
    await tapId(tester, SampleId.btnIdentityDefaulted);
    expect(
      labelOf(tester, SampleId.txtIdentityDefaultsResult),
      '✓ defaulted — expect loginMethod: email',
    );
    expect(signalsLogged().single, {
      'audience': {'Email': 'defaults@example.com'},
      'signalType': 'loggedIn',
      'loginMethod': 'email',
    });

    pluginCalls.clear();
    await tapId(tester, SampleId.btnIdentityExplicit);
    expect(
      labelOf(tester, SampleId.txtIdentityDefaultsResult),
      '✓ explicit — expect registrationMethod: email',
    );
    expect(signalsLogged().single, {
      'audience': {'Email': 'explicit@example.com'},
      'signalType': 'accountRegistered',
      'registrationMethod': 'email',
    });
    semantics.dispose();
  });

  // Showcase and Verification are taller than the test screen, and the list
  // builds only what is near the viewport.
  Future<void> reveal(WidgetTester tester, String id) async {
    await tester.scrollUntilVisible(
      find.bySemanticsIdentifier(id),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> revealAndTap(WidgetTester tester, String id) async {
    await reveal(tester, id);
    await tapId(tester, id);
  }

  Future<void> openShowcase(WidgetTester tester) async {
    await launch(tester);
    await tapId(tester, SampleId.tabBehaviour);
    await tapId(tester, SampleId.btnOpenShowcase);
  }

  Finder fieldWithId(String id) => find.descendant(
    of: find.bySemanticsIdentifier(id),
    matching: find.byType(EditableText),
    matchRoot: true,
  );

  List<Object?> argumentsOf(String method) => [
    for (final call in pluginCalls)
      if (call.method == method) call.arguments,
  ];

  test('the Showcase contract values are byte-identical to SampleId.java and ScreenName.java', () {
    expect(SampleId.btnShowcaseOpenDetail, 'btn_showcase_open_detail');
    expect(SampleId.btnShowcaseTap, 'btn_showcase_tap');
    expect(SampleId.txtShowcaseTaps, 'txt_showcase_taps');
    expect(SampleId.fieldShowcaseNote, 'field_showcase_note');
    expect(SampleId.fieldShowcaseSecret, 'field_showcase_secret');
    expect(SampleId.btnSendCustomEvent, 'btn_send_custom_event');
    expect(SampleId.txtCustomEventResult, 'txt_custom_event_result');
    expect(SampleId.btnSendNestedSignal, 'btn_send_nested_signal');
    expect(SampleId.btnSendFlatSignal, 'btn_send_flat_signal');
    expect(SampleId.txtSignalResult, 'txt_signal_result');
    expect(SampleId.btnShowcaseException, 'btn_showcase_exception');
    expect(SampleId.txtShowcaseExceptionResult, 'txt_showcase_exception_result');
    expect(SampleId.btnShowcaseDialog, 'btn_showcase_dialog');
    expect(SampleId.txtShowcaseDialogResult, 'txt_showcase_dialog_result');
    expect(SampleId.btnOpenReplayModalOpaque, 'btn_open_replay_modal_opaque');
    expect(
      SampleId.btnOpenReplayModalTransparent,
      'btn_open_replay_modal_transparent',
    );
    expect(SampleId.fieldReplayModalNote, 'field_replay_modal_note');
    expect(SampleId.btnReplayModalAction, 'btn_replay_modal_action');
    expect(SampleId.btnCloseReplayModal, 'btn_close_replay_modal');
    expect(SampleId.txtReplayModalResult, 'txt_replay_modal_result');
    expect(SampleId.btnShowcasePushDetail, 'btn_showcase_push_detail');
    expect(SampleId.btnShowcaseBack, 'btn_showcase_back');
    expect(ScreenName.replayModal, 'Replay modal');
    expect(ScreenName.maxShowcaseDepth, 5);
    expect(
      [for (var depth = 1; depth <= 5; depth++) ScreenName.showcaseDetail(depth)],
      [
        'Showcase detail',
        'Showcase detail 2',
        'Showcase detail 3',
        'Showcase detail 4',
        'Showcase detail 5',
      ],
    );
    expect(() => ScreenName.showcaseDetail(0), throwsRangeError);
    expect(() => ScreenName.showcaseDetail(6), throwsRangeError);
  });

  testWidgets('Showcase shows every Showcase id', (tester) async {
    final semantics = tester.ensureSemantics();
    await openShowcase(tester);

    for (final id in [
      SampleId.btnShowcaseOpenDetail,
      SampleId.btnShowcaseTap,
      SampleId.txtShowcaseTaps,
      SampleId.fieldShowcaseNote,
      SampleId.fieldShowcaseSecret,
      SampleId.btnSendCustomEvent,
      SampleId.btnSendNestedSignal,
      SampleId.btnSendFlatSignal,
      SampleId.btnShowcaseException,
      SampleId.btnShowcaseDialog,
      SampleId.btnOpenReplayModalOpaque,
      SampleId.btnOpenGestures,
      SampleId.btnCaptureDisable,
      SampleId.btnCaptureEnable,
    ]) {
      await reveal(tester, id);
      expect(find.bySemanticsIdentifier(id), findsOneWidget, reason: id);
    }
    await tester.scrollUntilVisible(
      find.bySemanticsIdentifier(SampleId.btnShowcaseDialog),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapId(tester, SampleId.btnShowcaseDialog);
    expectIds([SampleId.btnShowcaseDialogOk, SampleId.btnShowcaseDialogCancel]);
    semantics.dispose();
  });

  testWidgets('the plugin posts each Gestures gesture under its SDK name', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openShowcase(tester);
    await revealAndTap(tester, SampleId.btnOpenGestures);

    // The plugin posts a gesture after the next frame logs the screen.
    Future<Map<Object?, Object?>> posted() async {
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        tester.binding.scheduleFrame();
        await tester.pump();
      }
      final gestures = argumentsOf('gesture');
      expect(gestures, isNotEmpty);
      final last = gestures.last as Map<Object?, Object?>;
      pluginCalls.clear();
      return last;
    }

    pluginCalls.clear();
    await tester.longPress(
      find.bySemanticsIdentifier(SampleId.gestureLongPress),
    );
    final tapHold = await posted();
    expect(tapHold['tlType'], 'tapHold');
    expect(tapHold['data'], {
      'accessibility': {'id': SampleId.gestureLongPress},
    });

    final doubleTap = find.bySemanticsIdentifier(SampleId.gestureDoubleTap);
    await tester.tap(doubleTap);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(doubleTap);
    final doubleTapped = await posted();
    expect(doubleTapped['tlType'], 'doubleTap');
    expect(doubleTapped['data'], {
      'accessibility': {'id': SampleId.gestureDoubleTap},
    });

    await tester.drag(
      find.bySemanticsIdentifier(SampleId.gestureSwipe),
      const Offset(-200, 0),
    );
    final swipe = await posted();
    expect(swipe['tlType'], 'swipe');
    expect((swipe['data'] as Map)['direction'], 'left');
    // iOS writes `accessibility` into every swipe and pinch touch; they keep
    // their own data only.
    expect((swipe['data'] as Map).containsKey('accessibility'), isFalse);

    // As a driver's pinch: both fingers start on one point and spread.
    final pinchCentre = tester.getCenter(
      find.bySemanticsIdentifier(SampleId.gesturePinchZoom),
    );
    final left = await tester.startGesture(pinchCentre);
    final right = await tester.startGesture(pinchCentre);
    for (var step = 0; step < 5; step++) {
      await left.moveBy(const Offset(-10, 0));
      await right.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await left.up();
    await right.up();
    final pinch = await posted();
    expect(pinch['tlType'], 'pinch');
    expect((pinch['data'] as Map)['direction'], 'open');
    expect((pinch['data'] as Map).containsKey('accessibility'), isFalse);

    // Two taps further apart than the double-tap timeout stay taps.
    final target = tester.getCenter(
      find.bySemanticsIdentifier(SampleId.gestureLongPress),
    );
    for (final at in const [Duration(seconds: 10), Duration(seconds: 11)]) {
      final finger = await tester.createGesture();
      await finger.down(target, timeStamp: at);
      await finger.up(timeStamp: at + const Duration(milliseconds: 50));
      final tap = await posted();
      expect(tap['tlType'], 'tap');
      expect(tap['data'], {
        'accessibility': {'id': SampleId.gestureLongPress},
      });
      final up = tap['pointerEvent'] as Map<Object?, Object?>;
      expect(up['action'], 'UP');
      expect((up['position'] as Map)['dx'], target.dx);
      expect((up['position'] as Map)['dy'], target.dy);
      expect(
        up['timestamp'],
        (at + const Duration(milliseconds: 50)).inMicroseconds.toString(),
      );
    }
    semantics.dispose();
  });

  testWidgets('the tap counter counts the taps and prints the posted id', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openShowcase(tester);

    expect(labelOf(tester, SampleId.txtShowcaseTaps), startsWith('taps: 0 · '));
    await revealAndTap(tester, SampleId.btnShowcaseTap);
    pluginCalls.clear();
    await tapId(tester, SampleId.btnShowcaseTap);
    final posted = (argumentsOf('gesture').last as Map)['data'] as Map;
    expect(posted['accessibility'], {'id': SampleId.btnShowcaseTap});
    expect(
      labelOf(tester, SampleId.txtShowcaseTaps),
      'taps: 2 · control id: ${SampleId.btnShowcaseTap}',
    );
    semantics.dispose();
  });

  testWidgets('a tap sends the semantics identifier of the tapped control', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await launch(tester);
    await tapId(tester, SampleId.tabBehaviour);
    pluginCalls.clear();
    await tapId(tester, SampleId.btnOpenShowcase);
    expect((argumentsOf('gesture').last as Map)['data'], {
      'accessibility': {'id': SampleId.btnOpenShowcase},
    });

    await revealAndTap(tester, SampleId.btnShowcaseTap);
    pluginCalls.clear();
    await tapId(tester, SampleId.btnShowcaseTap);
    final tapped = argumentsOf('gesture').last as Map;
    expect(tapped['data'], {
      'accessibility': {'id': SampleId.btnShowcaseTap},
    });

    final untagged = find.textContaining('Every touch inside Connect');
    await tester.ensureVisible(untagged);
    await tester.pumpAndSettle();
    pluginCalls.clear();
    await tapFinder(tester, untagged);
    expect((argumentsOf('gesture').last as Map)['data'], isNull);
    semantics.dispose();
  });

  testWidgets('the note and secret fields take text under their ids', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openShowcase(tester);

    for (final (id, text) in [
      (SampleId.fieldShowcaseNote, 'showcase-note-1'),
      (SampleId.fieldShowcaseSecret, 'SECRET-31'),
    ]) {
      await reveal(tester, id);
      expect(
        tester.getSemantics(find.bySemanticsIdentifier(id)),
        isSemantics(isTextField: true),
        reason: id,
      );
      await tester.enterText(fieldWithId(id), text);
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget, reason: id);
    }
    semantics.dispose();
  });

  testWidgets('the custom event card sends demoCustomEvent', (tester) async {
    final semantics = tester.ensureSemantics();
    await openShowcase(tester);
    await reveal(tester, SampleId.btnSendCustomEvent);
    expect(
      find.bySemanticsIdentifier(SampleId.txtCustomEventResult),
      findsNothing,
    );

    pluginCalls.clear();
    await tapId(tester, SampleId.btnSendCustomEvent);
    expect(
      labelOf(tester, SampleId.txtCustomEventResult),
      '✓ queued demoCustomEvent — read customEvent in the posted message',
    );
    expect(argumentsOf('customevent').single, {
      'eventname': 'demoCustomEvent',
      'loglevel': 1,
      'data': {'tier': 'pro', 'isTrial': false, 'seats': 2},
    });

    failingMethods.add('customevent');
    await tapId(tester, SampleId.btnSendCustomEvent);
    expect(
      labelOf(tester, SampleId.txtCustomEventResult),
      '✗ failed demoCustomEvent',
    );
    semantics.dispose();
  });

  testWidgets('the signal card sends the nested and the flat signal', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openShowcase(tester);
    await reveal(tester, SampleId.btnSendFlatSignal);
    expect(find.bySemanticsIdentifier(SampleId.txtSignalResult), findsNothing);

    const nested = {
      'signalContent': {
        'signalType': 'pageview',
        'url': 'https://app.example.com/behaviour-demo',
        'pageCategory': 'behaviour-demo',
      },
      'audience': [
        {'name': 'Account Name', 'value': 'Acme Corp'},
        {'name': 'Account ID', 'value': '4815162342'},
      ],
      'cart': {'items': 3, 'total': 24.99, 'coupon': null},
    };
    pluginCalls.clear();
    await revealAndTap(tester, SampleId.btnSendNestedSignal);
    expect(signalsLogged().single, nested);
    expect(
      labelOf(tester, SampleId.txtSignalResult),
      '✓ nested — ${jsonEncode(nested)}',
    );

    pluginCalls.clear();
    await revealAndTap(tester, SampleId.btnSendFlatSignal);
    expect(signalsLogged().single, {
      'signalType': 'pageview',
      'pageCategory': 'behaviour-demo',
    });
    expect(
      labelOf(tester, SampleId.txtSignalResult),
      '✓ flat — {"signalType":"pageview","pageCategory":"behaviour-demo"}',
    );
    semantics.dispose();
  });

  testWidgets('the exception card logs a handled exception', (tester) async {
    final semantics = tester.ensureSemantics();
    await openShowcase(tester);
    await reveal(tester, SampleId.btnShowcaseException);
    expect(
      find.bySemanticsIdentifier(SampleId.txtShowcaseExceptionResult),
      findsNothing,
    );

    pluginCalls.clear();
    await tapId(tester, SampleId.btnShowcaseException);
    expect(
      labelOf(tester, SampleId.txtShowcaseExceptionResult),
      '✓ queued exception "Showcase: handled exception"',
    );
    final exception = argumentsOf('exception').single as Map;
    expect(exception['message'], 'Showcase: handled exception');
    expect(exception['handled'], true);
    expect(exception['stacktrace'], isNotEmpty);

    failingMethods.add('exception');
    await tapId(tester, SampleId.btnShowcaseException);
    expect(
      labelOf(tester, SampleId.txtShowcaseExceptionResult),
      '✗ failed exception "Showcase: handled exception"',
    );
    semantics.dispose();
  });

  testWidgets('the dialog names the button pressed', (tester) async {
    final semantics = tester.ensureSemantics();
    await openShowcase(tester);
    await reveal(tester, SampleId.btnShowcaseDialog);
    expect(
      find.bySemanticsIdentifier(SampleId.txtShowcaseDialogResult),
      findsNothing,
    );

    for (final (button, id) in [
      ('Cancel', SampleId.btnShowcaseDialogCancel),
      ('OK', SampleId.btnShowcaseDialogOk),
    ]) {
      await tapId(tester, SampleId.btnShowcaseDialog);
      expect(find.text('Showcase dialog'), findsOneWidget);
      expect(find.text('Pick a button — each press is logged.'), findsOneWidget);
      expect(labelOf(tester, id), button);
      await tester.tap(find.bySemanticsIdentifier(id));
      await tester.pumpAndSettle();
      expect(find.text('Showcase dialog'), findsNothing);
      expect(
        labelOf(tester, SampleId.txtShowcaseDialogResult),
        '$button pressed',
      );
    }
    semantics.dispose();
  });

  testWidgets('the detail chain loads to depth 5 and backs out to Showcase', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openShowcase(tester);

    pluginCalls.clear();
    await revealAndTap(tester, SampleId.btnShowcaseOpenDetail);
    for (var depth = 2; depth <= ScreenName.maxShowcaseDepth; depth++) {
      await revealAndTap(tester, SampleId.btnShowcasePushDetail);
    }
    expect(screensLoaded(), [
      for (var depth = 1; depth <= ScreenName.maxShowcaseDepth; depth++)
        ScreenName.showcaseDetail(depth),
    ]);

    // At the cap the push button stays and pushes nothing.
    pluginCalls.clear();
    await tapId(tester, SampleId.btnShowcasePushDetail);
    expect(screensLoaded(), isEmpty);
    expect(find.text('Chain limit reached'), findsOneWidget);

    for (var depth = ScreenName.maxShowcaseDepth; depth > 0; depth--) {
      expect(find.text(ScreenName.showcaseDetail(depth)), findsWidgets);
      await revealAndTap(tester, SampleId.btnShowcaseBack);
    }
    expect(
      find.bySemanticsIdentifier(SampleId.btnShowcaseOpenDetail),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('Showcase opens the opaque replay modal', (tester) async {
    final semantics = tester.ensureSemantics();
    await openShowcase(tester);
    await reveal(tester, SampleId.btnOpenReplayModalOpaque);

    pluginCalls.clear();
    await tapId(tester, SampleId.btnOpenReplayModalOpaque);
    expect(screensLoaded(), [ScreenName.replayModal]);
    expect(
      find.bySemanticsIdentifier(SampleId.btnShowcaseOpenDetail),
      findsNothing,
    );
    await tapId(tester, SampleId.btnCloseReplayModal);
    expect(
      find.bySemanticsIdentifier(SampleId.btnOpenReplayModalOpaque),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('Showcase keeps the taps and the typed note across a scroll', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openShowcase(tester);
    await revealAndTap(tester, SampleId.btnShowcaseTap);
    await reveal(tester, SampleId.fieldShowcaseNote);
    await tester.enterText(fieldWithId(SampleId.fieldShowcaseNote), 'kept-1');
    // A focused field keeps its list item alive on its own.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    await reveal(tester, SampleId.btnCaptureEnable);
    await tester.scrollUntilVisible(
      find.bySemanticsIdentifier(SampleId.txtShowcaseTaps),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(labelOf(tester, SampleId.txtShowcaseTaps), startsWith('taps: 1 · '));
    expect(find.text('kept-1'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('Showcase opens Gestures and backs out to Showcase', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openShowcase(tester);

    pluginCalls.clear();
    await revealAndTap(tester, SampleId.btnOpenGestures);
    expect(screensLoaded(), [ScreenName.gestures]);
    expect(labelOf(tester, SampleId.txtGesturesLast), 'Last gesture: none');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsIdentifier(SampleId.btnOpenGestures),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('Showcase capture control says the plugin has no disable or enable', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openShowcase(tester);
    await reveal(tester, SampleId.btnCaptureEnable);
    expect(find.bySemanticsIdentifier(SampleId.txtCaptureState), findsNothing);

    pluginCalls.clear();
    await tapId(tester, SampleId.btnCaptureDisable);
    expect(
      labelOf(tester, SampleId.txtCaptureState),
      startsWith('disable() unavailable'),
    );
    await tapId(tester, SampleId.btnCaptureEnable);
    expect(
      labelOf(tester, SampleId.txtCaptureState),
      startsWith('enable() unavailable'),
    );
    expect(
      pluginCalls.where((call) => call.method.contains('able')),
      isEmpty,
    );
    semantics.dispose();
  });

  testWidgets('Verification sends the custom event and the nested signal', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await launch(tester);
    await tapId(tester, SampleId.tabBehaviour);
    await tapId(tester, SampleId.btnOpenVerification);

    pluginCalls.clear();
    await revealAndTap(tester, SampleId.btnSendCustomEvent);
    expect(
      labelOf(tester, SampleId.txtCustomEventResult),
      startsWith('✓ queued demoCustomEvent'),
    );
    await revealAndTap(tester, SampleId.btnSendNestedSignal);
    expect(labelOf(tester, SampleId.txtSignalResult), startsWith('✓ nested — '));
    expect(argumentsOf('customevent'), hasLength(1));
    expect(signalsLogged(), hasLength(1));
    semantics.dispose();
  });

  testWidgets('Verification opens both replay modals with their ids', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await launch(tester);
    await tapId(tester, SampleId.tabBehaviour);
    await tapId(tester, SampleId.btnOpenVerification);

    for (final (id, note, transparent) in [
      (SampleId.btnOpenReplayModalOpaque, 'opaque-note', false),
      (SampleId.btnOpenReplayModalTransparent, 'transparent-note', true),
    ]) {
      await reveal(tester, id);
      pluginCalls.clear();
      await tapId(tester, id);
      expect(screensLoaded(), [ScreenName.replayModal], reason: id);
      // Only the transparent modal keeps Verification on stage beneath it.
      expect(
        find.text('Open modal'),
        transparent ? findsWidgets : findsNothing,
        reason: id,
      );
      for (final control in [
        SampleId.fieldReplayModalNote,
        SampleId.btnReplayModalAction,
        SampleId.btnCloseReplayModal,
      ]) {
        expect(find.bySemanticsIdentifier(control), findsOneWidget);
      }
      expect(
        labelOf(tester, SampleId.txtReplayModalResult),
        'Note: — · Primary action taps: 0',
      );

      await tester.enterText(fieldWithId(SampleId.fieldReplayModalNote), note);
      await tester.pumpAndSettle();
      await tapId(tester, SampleId.btnReplayModalAction);
      expect(
        labelOf(tester, SampleId.txtReplayModalResult),
        'Note: $note · Primary action taps: 1',
      );

      await tapId(tester, SampleId.btnCloseReplayModal);
      expect(find.bySemanticsIdentifier(SampleId.txtReplayModalResult), findsNothing);
      expect(find.bySemanticsIdentifier(id), findsOneWidget);
    }
    semantics.dispose();
  });

  test('the S3 contract values are byte-identical to SampleId.java and ScreenName.java', () {
    expect(SampleId.btnCaptureDisable, 'btn_capture_disable');
    expect(SampleId.btnCaptureEnable, 'btn_capture_enable');
    expect(SampleId.txtCaptureState, 'txt_capture_state');
    expect(SampleId.txtCaptureConsentPending, 'txt_capture_consent_pending');
    expect(SampleId.fieldMasked, 'field_masked');
    expect(SampleId.maskRulesLabelled, 'mask_rules_labelled');
    expect(SampleId.maskRulesUnlabelled, 'mask_rules_unlabelled');
    expect(SampleId.maskRulesCard, 'mask_rules_card');
    expect(SampleId.maskRulesEmailField, 'mask_rules_email_field');
    expect(SampleId.maskRulesPassword, 'mask_rules_password');
    expect(SampleId.maskRulesTyped, 'mask_rules_typed');
    expect(SampleId.btnMaskRulesSend, 'btn_mask_rules_send');
    expect(SampleId.btnMaskRulesReveal, 'btn_mask_rules_reveal');
    expect(SampleId.txtMaskRulesResult, 'txt_mask_rules_result');
    expect(SampleId.txtFocusEvents, 'txt_focus_events');
    expect(SampleId.focusProbeField, 'focus_probe_field');
    expect(SampleId.btnFocusOther, 'btn_focus_other');
    expect(SampleId.btnOpenScreenViews, 'btn_open_screen_views');
    expect(SampleId.btnScreenViewsBack, 'btn_screen_views_back');
    expect(SampleId.btnCaseBack, 'btn_case_back');
    expect(SampleId.btnScreenviewSendAll, 'btn_screenview_send_all');
    expect(SampleId.btnScreenviewQuickVisit, 'btn_screenview_quick_visit');
    expect(SampleId.a11yImplicit, 'a11y_implicit');
    expect(SampleId.a11yValue, 'a11y_value');
    expect(SampleId.accessibilityMaskRows, [
      'a11y_implicit',
      'a11y_explicit',
      'a11y_value',
    ]);
    expect(SampleId.txtScreenviewResult, 'txt_screenview_result');
    expect(SampleId.btnCaseRelog, 'btn_case_relog');
    expect(SampleId.txtCaseRelogResult, 'txt_case_relog_result');
    expect(SampleId.btnCasePushNext, 'btn_case_push_next');
    expect(SampleId.btnOpenGestures, 'btn_open_gestures');
    expect(SampleId.gestureLongPress, 'gesture_long_press');
    expect(SampleId.gestureDoubleTap, 'gesture_double_tap');
    expect(SampleId.gestureSwipe, 'gesture_swipe');
    expect(SampleId.gesturePinchZoom, 'gesture_pinch_zoom');
    expect(SampleId.txtGesturesLast, 'tv_gestures_last');
    expect(SampleId.screenviewDirect('catalog'), 'btn_screenview_catalog');
    expect(SampleId.navigateTo('catalog'), 'btn_navigate_catalog');
    expect(ScreenName.screenViews, 'Screen Views');
    expect(ScreenName.gestures, 'Gestures');
  });

  test('the Screen Views cases are those of ScreenViewCases.java', () {
    expect([for (final c in allCases) c.id], [
      'catalog',
      'product_details',
      'bid_confirmation',
      'checkout',
      'reserved_chars',
      'non_ascii',
      'long',
      'url_shaped',
      'whitespace',
      'empty',
      'null',
    ]);
    expect([for (final c in navCases) c.id], [
      for (final c in allCases)
        if (c.id != 'empty' && c.id != 'null') c.id,
    ]);
    expect([for (final c in directCases) c.id], [
      for (final c in allCases)
        if (!const ['catalog', 'product_details', 'bid_confirmation', 'checkout']
            .contains(c.id))
          c.id,
    ]);
    expect(longName.length, 300);
    expect(longName, startsWith('Lot 4815 Lot 4815 '));
    expect(quickVisitCase.name, 'Catalog');
    expect(nextCase(allCases.first).id, 'product_details');
  });

  testWidgets('Verification shows the focus, masking and capture ids', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tallView(tester);
    await openVerification(tester);

    expectIds([
      SampleId.txtFocusEvents,
      SampleId.btnFocusOther,
      SampleId.focusProbeField,
      SampleId.btnOpenScreenViews,
      SampleId.btnIdentityDefaulted,
      SampleId.fieldMasked,
      ...SampleId.accessibilityMaskRows,
      SampleId.maskRulesLabelled,
      SampleId.maskRulesUnlabelled,
      SampleId.maskRulesCard,
      SampleId.maskRulesEmailField,
      SampleId.maskRulesPassword,
      SampleId.maskRulesTyped,
      SampleId.btnMaskRulesReveal,
      SampleId.btnMaskRulesSend,
      SampleId.btnCaptureDisable,
      SampleId.btnCaptureEnable,
    ]);
    for (final id in [
      SampleId.focusProbeField,
      SampleId.fieldMasked,
      SampleId.maskRulesEmailField,
      SampleId.maskRulesPassword,
      SampleId.maskRulesTyped,
    ]) {
      // The id sits on the field's own node, the one the suite types into.
      expect(
        tester.getSemantics(find.bySemanticsIdentifier(id)),
        isSemantics(isTextField: true),
        reason: id,
      );
    }
    expect(labelOf(tester, SampleId.txtFocusEvents), 'focus 0, blur 0, end editing 0');
    expect(labelOf(tester, SampleId.maskRulesCard), 'Card number');
    expect(find.textContaining('not applied in Flutter'), findsOneWidget);
    expect(valueOf(tester, SampleId.maskRulesEmailField), 'analyticsp2@test.com');
    expect(labelOf(tester, SampleId.btnMaskRulesSend), 'Send to analyticsp2@test.com');
    expect(find.bySemanticsIdentifier(SampleId.txtMaskRulesResult), findsNothing);
    expect(find.bySemanticsIdentifier(SampleId.txtCaptureState), findsNothing);
    semantics.dispose();
  });

  testWidgets('the focus probe counts focus, blur and end editing', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tallView(tester);
    await openVerification(tester);

    for (var round = 1; round <= 2; round++) {
      await tapId(tester, SampleId.focusProbeField);
      await tapId(tester, SampleId.btnFocusOther);
      expect(
        labelOf(tester, SampleId.txtFocusEvents),
        'focus $round, blur $round, end editing $round',
      );
    }
    semantics.dispose();
  });

  testWidgets('the masked field takes typing; the masking-rules card reveals and sends', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tallView(tester);
    await openVerification(tester);

    await tester.enterText(
      find.descendant(
        of: find.bySemanticsIdentifier(SampleId.fieldMasked),
        matching: find.byType(EditableText),
      ),
      'SECRET-1234',
    );
    await tester.pump();
    expect(valueOf(tester, SampleId.fieldMasked), 'SECRET-1234');

    expect(valueOf(tester, SampleId.maskRulesPassword), isNot('sample-pass-42'));
    expect(labelOf(tester, SampleId.btnMaskRulesReveal), 'Show password');
    await tapId(tester, SampleId.btnMaskRulesReveal);
    expect(valueOf(tester, SampleId.maskRulesPassword), 'sample-pass-42');
    expect(labelOf(tester, SampleId.btnMaskRulesReveal), 'Hide password');

    await tapId(tester, SampleId.btnMaskRulesSend);
    expect(labelOf(tester, SampleId.txtMaskRulesResult), startsWith('Tap sent.'));
    semantics.dispose();
  });

  testWidgets('capture control says the plugin has no disable or enable', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tallView(tester);
    await openVerification(tester);

    pluginCalls.clear();
    await tapId(tester, SampleId.btnCaptureDisable);
    expect(labelOf(tester, SampleId.txtCaptureState), startsWith('disable() unavailable'));
    await tapId(tester, SampleId.btnCaptureEnable);
    expect(labelOf(tester, SampleId.txtCaptureState), startsWith('enable() unavailable'));
    expect(
      pluginCalls.where((call) => call.method.contains('able')),
      isEmpty,
    );
    semantics.dispose();
  });

  testWidgets('Showcase opens Gestures and has the capture control', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tallView(tester);
    await launch(tester);
    await tapId(tester, SampleId.tabBehaviour);
    await tapId(tester, SampleId.btnOpenShowcase);

    expectIds([
      SampleId.btnOpenGestures,
      SampleId.btnCaptureDisable,
      SampleId.btnCaptureEnable,
    ]);
    pluginCalls.clear();
    await tapId(tester, SampleId.btnOpenGestures);
    expect(screensLoaded(), [ScreenName.gestures]);
    semantics.dispose();
  });

  testWidgets('Gestures names the last gesture on each target', (tester) async {
    final semantics = tester.ensureSemantics();
    await openShowcase(tester);
    await revealAndTap(tester, SampleId.btnOpenGestures);

    expectIds([
      SampleId.gestureLongPress,
      SampleId.gestureDoubleTap,
      SampleId.gestureSwipe,
      SampleId.gesturePinchZoom,
    ]);
    expect(labelOf(tester, SampleId.txtGesturesLast), 'Last gesture: none');

    await tester.longPress(find.bySemanticsIdentifier(SampleId.gestureLongPress));
    await tester.pumpAndSettle();
    expect(labelOf(tester, SampleId.txtGesturesLast), 'Last gesture: longPress');

    final doubleTap = find.bySemanticsIdentifier(SampleId.gestureDoubleTap);
    await tester.tap(doubleTap);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(doubleTap);
    await tester.pumpAndSettle();
    expect(labelOf(tester, SampleId.txtGesturesLast), 'Last gesture: doubleTap');

    await tester.drag(
      find.bySemanticsIdentifier(SampleId.gestureSwipe),
      const Offset(-200, 0),
    );
    await tester.pumpAndSettle();
    expect(labelOf(tester, SampleId.txtGesturesLast), 'Last gesture: swipeLeft');

    final pinchCentre = tester.getCenter(
      find.bySemanticsIdentifier(SampleId.gesturePinchZoom),
    );
    final first = await tester.startGesture(pinchCentre - const Offset(20, 0));
    final second = await tester.startGesture(pinchCentre + const Offset(20, 0));
    for (var step = 0; step < 5; step++) {
      await first.moveBy(const Offset(-10, 0));
      await second.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await first.up();
    await second.up();
    await tester.pumpAndSettle();
    expect(labelOf(tester, SampleId.txtGesturesLast), 'Last gesture: zoomIn');

    // A driver's pinch can start both fingers on one point.
    await tester.tap(find.bySemanticsIdentifier(SampleId.gestureLongPress));
    await tester.pumpAndSettle();
    expect(labelOf(tester, SampleId.txtGesturesLast), 'Last gesture: tap');
    final left = await tester.startGesture(pinchCentre);
    final right = await tester.startGesture(pinchCentre);
    for (var step = 0; step < 5; step++) {
      await left.moveBy(const Offset(-10, 0));
      await right.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
    expect(labelOf(tester, SampleId.txtGesturesLast), 'Last gesture: zoomIn');
    semantics.dispose();
  });

  testWidgets('Screen Views shows a button per case and logs direct names', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tallView(tester);
    await openScreenViews(tester);

    expect(screensLoaded().last, ScreenName.screenViews);
    expectIds([
      SampleId.btnScreenViewsBack,
      SampleId.btnScreenviewSendAll,
      SampleId.btnScreenviewQuickVisit,
      for (final c in directCases) SampleId.screenviewDirect(c.id),
      for (final c in navCases) SampleId.navigateTo(c.id),
    ]);
    expect(find.bySemanticsIdentifier(SampleId.txtScreenviewResult), findsNothing);
    expect(find.text(directReferrerLine), findsOneWidget);

    pluginCalls.clear();
    await tapId(tester, SampleId.screenviewDirect('reserved_chars'));
    expect(directLoads(), [('Order #4815 & Refund?ref=a/b', directReferrer)]);
    expect(
      labelOf(tester, SampleId.txtScreenviewResult),
      '✓ reserved_chars → Order #4815 & Refund?ref=a/b',
    );

    pluginCalls.clear();
    await tapId(tester, SampleId.screenviewDirect('null'));
    expect(directLoads(), [(null, directReferrer)]);
    expect(
      labelOf(tester, SampleId.txtScreenviewResult),
      '✓ null → (null)',
    );

    pluginCalls.clear();
    await tapId(tester, SampleId.btnScreenviewSendAll);
    expect(directLoads(), [
      for (final c in directCases) (c.name, directReferrer),
    ]);
    expect(
      labelOf(tester, SampleId.txtScreenviewResult),
      '✓ null → (null) (2)',
    );

    await tapId(tester, SampleId.screenviewDirect('reserved_chars'));
    expect(
      labelOf(tester, SampleId.txtScreenviewResult),
      '✓ reserved_chars → Order #4815 & Refund?ref=a/b (3)',
    );
    semantics.dispose();
  });

  testWidgets('a case screen loads, re-logs, pushes the next case and goes back', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tallView(tester);
    await openScreenViews(tester);

    pluginCalls.clear();
    await tapId(tester, SampleId.navigateTo('whitespace'));
    expect(screensLoaded(), ['   ']);
    await tapId(tester, SampleId.btnCaseBack);
    expect(screensUnloaded(), ['   ']);

    pluginCalls.clear();
    await tapId(tester, SampleId.navigateTo('catalog'));
    expect(screensLoaded(), ['Catalog']);
    expectIds([
      SampleId.btnCaseRelog,
      SampleId.btnCasePushNext,
      SampleId.btnCaseBack,
    ]);
    expect(find.bySemanticsIdentifier(SampleId.txtCaseRelogResult), findsNothing);
    expect(find.text(relogReferrerLine), findsOneWidget);

    pluginCalls.clear();
    await tapId(tester, SampleId.btnCaseRelog);
    expect(directLoads(), [('Catalog', ScreenName.screenViews)]);
    expect(labelOf(tester, SampleId.txtCaseRelogResult), '✓ re-logged directly');
    await tapId(tester, SampleId.btnCaseRelog);
    expect(directLoads(), [
      ('Catalog', ScreenName.screenViews),
      ('Catalog', ScreenName.screenViews),
    ]);
    expect(
      labelOf(tester, SampleId.txtCaseRelogResult),
      '✓ re-logged directly (2)',
    );

    pluginCalls.clear();
    await tapId(tester, SampleId.btnCasePushNext);
    expect(screensLoaded(), ['Product Details']);
    await tapId(tester, SampleId.btnCaseBack);
    expect(screensUnloaded(), ['Product Details']);
    await tapId(tester, SampleId.btnCaseBack);
    expect(screensUnloaded(), ['Product Details', 'Catalog']);
    expect(find.bySemanticsIdentifier(SampleId.btnScreenviewSendAll), findsOneWidget);

    await tapId(tester, SampleId.btnScreenViewsBack);
    expect(find.bySemanticsIdentifier(SampleId.btnOpenScreenViews), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('quick visit opens Catalog and is back within 200 ms', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tallView(tester);
    await openScreenViews(tester);

    pluginCalls.clear();
    await tester.tap(find.bySemanticsIdentifier(SampleId.btnScreenviewQuickVisit));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 199));
    expect(screensUnloaded(), isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(screensUnloaded(), ['Catalog']);
    await tester.pumpAndSettle();
    expect(screensLoaded(), ['Catalog', 'Screen Views']);
    expect(find.bySemanticsIdentifier(SampleId.btnScreenviewSendAll), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a Verification card keeps its state when scrolled far off', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    EditableText.debugDeterministicCursor = true;
    addTearDown(() => EditableText.debugDeterministicCursor = false);
    await openVerification(tester);
    final list = find
        .descendant(
          of: find.byType(VerificationScreen),
          matching: find.byType(Scrollable),
        )
        .first;

    await tester.scrollUntilVisible(
      find.bySemanticsIdentifier(SampleId.btnMaskRulesReveal),
      300,
      scrollable: list,
    );
    // Off the tab bar, which covers the bottom of the list.
    await tester.ensureVisible(
      find.bySemanticsIdentifier(SampleId.btnMaskRulesReveal),
    );
    await tester.pumpAndSettle();
    await tapId(tester, SampleId.btnMaskRulesReveal);
    expect(labelOf(tester, SampleId.btnMaskRulesReveal), 'Hide password');
    await tester.scrollUntilVisible(
      find.bySemanticsIdentifier(SampleId.txtFocusEvents),
      -300,
      scrollable: list,
    );
    await tester.scrollUntilVisible(
      find.bySemanticsIdentifier(SampleId.btnMaskRulesReveal),
      300,
      scrollable: list,
    );
    expect(labelOf(tester, SampleId.btnMaskRulesReveal), 'Hide password');
    semantics.dispose();
  });

  testWidgets('the identity result survives a scroll to the bottom and back', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await openVerification(tester);
    final list = find
        .descendant(
          of: find.byType(VerificationScreen),
          matching: find.byType(Scrollable),
        )
        .first;

    await tester.scrollUntilVisible(
      find.bySemanticsIdentifier(SampleId.btnIdentityDefaulted),
      300,
      scrollable: list,
    );
    await tester.ensureVisible(
      find.bySemanticsIdentifier(SampleId.btnIdentityDefaulted),
    );
    await tester.pumpAndSettle();
    await tapId(tester, SampleId.btnIdentityDefaulted);
    expect(
      find.bySemanticsIdentifier(SampleId.txtIdentityDefaultsResult),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.bySemanticsIdentifier(SampleId.btnCaptureEnable),
      300,
      scrollable: list,
    );
    await tester.scrollUntilVisible(
      find.bySemanticsIdentifier(SampleId.txtIdentityDefaultsResult),
      -300,
      scrollable: list,
    );
    expect(
      labelOf(tester, SampleId.txtIdentityDefaultsResult),
      startsWith('✓ defaulted'),
    );
    semantics.dispose();
  });

  testWidgets('a text field shows its selection toolbar on a long press', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tallView(tester);
    await openVerification(tester);
    final field = find.descendant(
      of: find.bySemanticsIdentifier(SampleId.maskRulesEmailField),
      matching: find.byType(EditableText),
    );

    await tester.longPress(field);
    await tester.pumpAndSettle();
    expect(
      tester.state<EditableTextState>(field).selectionOverlay?.toolbarIsVisible,
      isTrue,
    );
    semantics.dispose();
  });
}
