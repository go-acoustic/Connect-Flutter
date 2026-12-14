import 'package:connect_flutter_plugin/connect_flutter_plugin.dart';
import 'package:flutter/widgets.dart';

import 'contract.dart';
import 'screen_view_cases.dart';
import 'widgets.dart';

/// Verification's way to Screen Views.
class ScreenViewsOpenerCard extends StatelessWidget {
  const ScreenViewsOpenerCard({super.key});

  @override
  Widget build(BuildContext context) {
    return SampleCard(
      title: 'Screen view names',
      children: [
        const BodyText(
          'Each screen view carries a screen name. Screen Views sends a '
          'spread of name shapes, by navigation and by the direct call.',
        ),
        ContractButton(
          id: SampleId.btnOpenScreenViews,
          title: 'Open Screen Views',
          primary: false,
          onTap: () => Navigator.of(context).pushNamed(ScreenName.screenViews),
        ),
      ],
    );
  }
}

/// The route of case [screenViewCase]'s own screen, named after the case so
/// that the plugin's navigator observer logs its name.
Route<void> caseRoute(ScreenViewCase screenViewCase) => PageRouteBuilder<void>(
  settings: RouteSettings(name: screenViewCase.name),
  pageBuilder: (context, _, _) =>
      ScreenViewCaseScreen(screenViewCase: screenViewCase),
);

/// What the plugin's screenview call cannot do, as the screen states it.
const String pluginGapsLine =
    'The Flutter plugin has no screenview referrer and no null name: these '
    'buttons and the re-log send no referrer, and the null case is not sent.';

/// Logs [name] through the plugin's screenview call; false when the plugin
/// refused it. The plugin takes no null name, so a null one is never sent.
///
/// The call takes no referrer: the plugin has no `logScreenViewContextLoad`.
Future<bool> logScreenViewLoad(String? name) async {
  if (name == null) {
    return false;
  }
  try {
    await PluginConnect.onScreenview('LOAD', name);
    return true;
  } on ConnectException {
    return false;
  }
}

/// Per case, a button that opens the case's own screen and one that logs its
/// name directly.
class ScreenViewsScreen extends StatefulWidget {
  const ScreenViewsScreen({super.key});

  @override
  State<ScreenViewsScreen> createState() => _ScreenViewsScreenState();
}

class _ScreenViewsScreenState extends State<ScreenViewsScreen> {
  static const Duration _quickVisitStay = Duration(milliseconds: 200);

  final List<String> _log = [];
  final Map<String, int> _sends = {};

  Future<void> _send(ScreenViewCase screenViewCase) async {
    final ok = await logScreenViewLoad(screenViewCase.name);
    if (!mounted) {
      return;
    }
    setState(() {
      final count = _sends.update(
        screenViewCase.id,
        (n) => n + 1,
        ifAbsent: () => 1,
      );
      _log.insert(
        0,
        '${ok ? '✓' : '✗'} ${screenViewCase.id} → '
        '${describeName(screenViewCase.name)}'
        '${screenViewCase.name == null ? ' — not sent: no null name' : ''}'
        '${count > 1 ? ' ($count)' : ''}',
      );
      if (_log.length > 12) {
        _log.removeLast();
      }
    });
  }

  Future<void> _sendAll() async {
    for (final screenViewCase in directCases) {
      await _send(screenViewCase);
    }
  }

  /// Opens the quick-visit case's screen and goes back faster than a tap.
  Future<void> _quickVisit() async {
    final navigator = Navigator.of(context);
    final route = caseRoute(quickVisitCase);
    navigator.push(route);
    await Future<void>.delayed(_quickVisitStay);
    if (route.isCurrent) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SampleScreen(
      title: ScreenName.screenViews,
      children: [
        ContractButton(
          id: SampleId.btnScreenViewsBack,
          title: 'Back',
          primary: false,
          onTap: () => Navigator.of(context).maybePop(),
        ),
        SampleCard(
          title: 'Navigate',
          children: [
            const BodyText(
              'Opens a screen whose route name the plugin logs as the screen '
              'name.',
            ),
            for (final screenViewCase in navCases) ...[
              ContractButton(
                id: SampleId.navigateTo(screenViewCase.id),
                title: screenViewCase.label,
                primary: false,
                onTap: () =>
                    Navigator.of(context).push(caseRoute(screenViewCase)),
              ),
              BodyText('logs: ${describeName(screenViewCase.name)}'),
            ],
            ContractButton(
              id: SampleId.btnScreenviewQuickVisit,
              title: 'Quick visit — ${quickVisitCase.label}, back in 200 ms',
              primary: false,
              onTap: _quickVisit,
            ),
          ],
        ),
        SampleCard(
          title: 'Screen view — exact name',
          children: [
            const BodyText(
              'Logs a screenview whose name is the exact string of each case. '
              'The empty name is only reachable here.',
            ),
            const BodyText(pluginGapsLine),
            ContractButton(
              id: SampleId.btnScreenviewSendAll,
              title: 'Send all ${directCases.length} names',
              onTap: _sendAll,
            ),
            for (final screenViewCase in directCases)
              ContractButton(
                id: SampleId.screenviewDirect(screenViewCase.id),
                title: screenViewCase.label,
                primary: false,
                onTap: () => _send(screenViewCase),
              ),
            for (final (index, line) in _log.indexed)
              index == 0
                  ? ContractText(id: SampleId.txtScreenviewResult, text: line)
                  : Text(line, style: const TextStyle(fontSize: 13)),
          ],
        ),
      ],
    );
  }
}

/// One case's own screen: opening it is what logs the case's name.
class ScreenViewCaseScreen extends StatefulWidget {
  const ScreenViewCaseScreen({super.key, required this.screenViewCase});

  final ScreenViewCase screenViewCase;

  @override
  State<ScreenViewCaseScreen> createState() => _ScreenViewCaseScreenState();
}

class _ScreenViewCaseScreenState extends State<ScreenViewCaseScreen> {
  String? _relogged;
  int _relogs = 0;

  Future<void> _relog() async {
    final ok = await logScreenViewLoad(widget.screenViewCase.name);
    if (mounted) {
      setState(() {
        _relogs++;
        _relogged =
            '${ok ? '✓' : '✗'} re-logged directly'
            '${_relogs > 1 ? ' ($_relogs)' : ''}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.screenViewCase.name;
    final next = nextCase(widget.screenViewCase);
    return SampleScreen(
      title: widget.screenViewCase.label,
      children: [
        ContractButton(
          id: SampleId.btnCaseBack,
          title: 'Back',
          primary: false,
          onTap: () => Navigator.of(context).maybePop(),
        ),
        SampleCard(
          title: 'Logged screen name',
          children: [
            Text(describeName(name), style: const TextStyle(fontSize: 13)),
            BodyText('${name?.length ?? 0} characters · route name'),
          ],
        ),
        SampleCard(
          title: 'Repeat',
          children: [
            const BodyText(pluginGapsLine),
            ContractButton(
              id: SampleId.btnCaseRelog,
              title: 'Log this name directly',
              onTap: _relog,
            ),
            if (_relogged case final relogged?)
              ContractText(id: SampleId.txtCaseRelogResult, text: relogged),
            ContractButton(
              id: SampleId.btnCasePushNext,
              title: 'Push deeper — ${next.label}',
              primary: false,
              onTap: () => Navigator.of(context).push(caseRoute(next)),
            ),
          ],
        ),
      ],
    );
  }
}
