import 'dart:convert';
import 'dart:io';

import 'package:connect_flutter_plugin/connect_flutter_plugin.dart';
import 'package:connect_sample/connect_profile.dart';
import 'package:connect_sample/contract.dart';
import 'package:connect_sample/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> pluginCalls;
  String? launchProfile;

  setUp(() {
    pluginCalls = [];
    launchProfile = null;
    messenger.setMockMethodCallHandler(
      const MethodChannel('connect_flutter_plugin'),
      (call) async {
        pluginCalls.add(call);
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
    await tester.pumpWidget(Connect(child: const ConnectSampleApp()));
    await tester.pumpAndSettle();
  }

  Future<void> tapId(WidgetTester tester, String id) async {
    await tester.tap(find.bySemanticsIdentifier(id));
    await tester.pumpAndSettle();
    // The plugin logs a screen from post-frame callbacks and schedules no
    // frame for them; pump() draws only a scheduled frame.
    for (var i = 0; i < 3; i++) {
      tester.binding.scheduleFrame();
      await tester.pump();
    }
  }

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
      ScreenName.verification,
    ]);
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
}
