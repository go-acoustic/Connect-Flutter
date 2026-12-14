import 'package:connect_flutter_plugin/connect_flutter_plugin.dart';
// Only the localizations TextField and its selection toolbar read from the app
// root; nothing else comes from cupertino.dart or material.dart.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show DefaultCupertinoLocalizations;
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show DefaultMaterialLocalizations;
// widgets.dart for the widgets: material.dart is deprecated from Flutter 3.47
// and its replacement, package:material_ui, requires Flutter 3.44 or later.
import 'package:flutter/widgets.dart';

import 'connect_profile.dart';
import 'contract.dart';
import 'gestures.dart';
import 'screen_views.dart';
import 'screens.dart';
import 'showcase.dart';
import 'widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(Connect(child: const ConnectSampleApp()));
}

class ConnectSampleApp extends StatelessWidget {
  const ConnectSampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      title: 'ConnectFlutterDemo',
      color: SampleColors.violet,
      textStyle: const TextStyle(color: SampleColors.violet, fontSize: 15),
      localizationsDelegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultCupertinoLocalizations.delegate,
      ],
      pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) =>
          PageRouteBuilder<T>(
            settings: settings,
            pageBuilder: (context, _, _) => builder(context),
          ),
      home: const SampleTabs(),
    );
  }
}

/// The Identity and Behaviour tabs, each with its own navigator so that a tab
/// keeps the screen it was left on.
class SampleTabs extends StatefulWidget {
  const SampleTabs({super.key});

  @override
  State<SampleTabs> createState() => _SampleTabsState();
}

class _SampleTabsState extends State<SampleTabs> {
  // Bottom strip the Android launcher takes for its home gesture on the CI
  // emulator (API 37), which reports no inset for it; as the React Native
  // sample's ANDROID_GESTURE_AREA_HEIGHT.
  static const double _androidGestureAreaHeight = 32;

  late final List<_Tab> _tabs = [
    _Tab(SampleId.tabIdentity, ScreenName.identity, (_) => const IdentityScreen()),
    _Tab(
      SampleId.tabBehaviour,
      ScreenName.behaviour,
      (_) => BehaviourHub(connectProfile: _connectProfile),
    ),
  ];
  final Future<String?> _connectProfile = readConnectProfile();
  int _current = 0;

  @override
  void initState() {
    super.initState();
    _tabs[_current].built = true;
  }

  void _select(int index) {
    final tab = _tabs[index];
    if (index == _current) {
      // As a native tab bar: tapping the open tab pops its stack to the root.
      tab.navigatorKey.currentState?.popUntil((route) => route.isFirst);
      return;
    }
    final reopened = tab.built;
    setState(() {
      _current = index;
      tab.built = true;
    });
    if (reopened) {
      tab.observer.logTopRouteAgain();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ColoredBox(
      color: SampleColors.white,
      child: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _current,
              children: [
                for (final (index, tab) in _tabs.indexed)
                  tab.built
                      ? tab.buildNavigator(current: index == _current)
                      : const SizedBox.shrink(),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.only(
              bottom: defaultTargetPlatform == TargetPlatform.android
                  ? (bottomInset > _androidGestureAreaHeight
                        ? bottomInset
                        : _androidGestureAreaHeight)
                  : bottomInset,
            ),
            child: Row(
              children: [
                for (final (index, tab) in _tabs.indexed)
                  Expanded(
                    child: _TabButton(
                      tab: tab,
                      selected: index == _current,
                      onTap: () => _select(index),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tab {
  _Tab(this.id, this.screenName, this.rootBuilder);

  final String id;
  final String screenName;
  final WidgetBuilder rootBuilder;
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  final _TabObserver observer = _TabObserver();

  /// Whether the tab was opened yet: its navigator, and the screen view of its
  /// root, wait for the first visit.
  bool built = false;

  /// The system back pops only the [current] tab's stack: the hidden tabs
  /// stay mounted in the IndexedStack.
  Widget buildNavigator({required bool current}) {
    return NavigatorPopHandler<Object?>(
      enabled: current,
      onPopWithResult: (_) => navigatorKey.currentState?.maybePop(),
      child: Navigator(
        key: navigatorKey,
        initialRoute: screenName,
        observers: [observer],
        onGenerateRoute: (settings) => PageRouteBuilder<void>(
          settings: settings,
          pageBuilder: (context, _, _) => switch (settings.name) {
            ScreenName.showcase => const ShowcaseScreen(),
            ScreenName.verification => const VerificationScreen(),
            ScreenName.screenViews => const ScreenViewsScreen(),
            ScreenName.gestures => const GesturesScreen(),
            _ => rootBuilder(context),
          },
        ),
      ),
    );
  }
}

/// The plugin's observer, which logs each pushed route under its name, plus
/// the route on top, logged again when its tab is reopened.
class _TabObserver extends LoggingNavigatorObserver {
  Route<dynamic>? _top;

  /// Logs the top route as the plugin logs a push: its capture check, its
  /// display-name lookup and its layout.
  void logTopRouteAgain() {
    if (_top case final top?) {
      super.didPush(top, null);
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _top = route;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _top = previousRoute;
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final _Tab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: tab.id,
      container: true,
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: SampleColors.middleGrey)),
          ),
          alignment: Alignment.center,
          child: Text(
            tab.screenName,
            style: TextStyle(
              color: selected ? SampleColors.periwinkle : SampleColors.darkGrey,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
