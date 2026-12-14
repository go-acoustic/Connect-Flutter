import 'dart:convert';

import 'package:connect_flutter_plugin/connect_flutter_plugin.dart';
import 'package:connect_flutter_plugin/connect_flutter_plugin_helper.dart'
    show WidgetPath;
import 'package:flutter/widgets.dart';

import 'contract.dart';
import 'gestures.dart';
import 'replay_modal.dart';
import 'verification_cards.dart';
import 'widgets.dart';

/// Showcase: one card per thing the SDK captures, in the React Native
/// sample's order, from what `Connect` captures with no code to the explicit
/// logging calls, then dialogs and modals.
class ShowcaseScreen extends StatelessWidget {
  const ShowcaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SampleScreen(
      title: ScreenName.showcase,
      children: [
        const SampleCard(
          title: 'How to read the results',
          children: [
            BodyText(
              'Every card sends something to the collector configured in '
              'ConnectConfig.json. Drive a card, then read the posted message '
              'there.',
            ),
          ],
        ),
        SampleCard(
          title: 'Screen views',
          children: [
            const BodyText(
              'Every route pushed on a navigator with the Connect observer '
              'logs a screen view under its RouteSettings.name. Its referrer '
              'is the last screen logged on Android and "none" on iOS.',
            ),
            ContractButton(
              id: SampleId.btnShowcaseOpenDetail,
              title: 'Open a detail screen',
              onTap: () => pushShowcaseDetail(context, 1),
            ),
          ],
        ),
        const _TapCard(),
        const _TextCaptureCard(),
        const CustomEventCard(),
        const SignalCard(),
        const _ExceptionCard(),
        const _DialogCard(),
        const ReplayModalCard(),
        const GesturesOpenerCard(),
        const CaptureControlCard(),
      ],
    );
  }
}

/// Pushes the Showcase detail screen at [depth], named as the chain names it.
void pushShowcaseDetail(BuildContext context, int depth) {
  Navigator.of(context).push(
    PageRouteBuilder<void>(
      settings: RouteSettings(name: ScreenName.showcaseDetail(depth)),
      pageBuilder: (context, _, _) => ShowcaseDetailScreen(depth: depth),
    ),
  );
}

/// A screen of the detail chain. Arriving here is the demo: the observer has
/// logged a screen view with this screen's name. Nothing here calls the SDK.
class ShowcaseDetailScreen extends StatelessWidget {
  const ShowcaseDetailScreen({super.key, required this.depth});

  final int depth;

  @override
  Widget build(BuildContext context) {
    final atCap = depth >= ScreenName.maxShowcaseDepth;
    return SampleScreen(
      title: ScreenName.showcaseDetail(depth),
      children: [
        SampleCard(
          title: 'Screen view logged',
          children: [
            const BodyText('Opening this screen logged a screen view named:'),
            Text(ScreenName.showcaseDetail(depth)),
            const BodyText(
              'Going back logs an unload of this screen, with the screen '
              'underneath as its referrer; the plugin logs no new screen view '
              'for that one.',
            ),
          ],
        ),
        SampleCard(
          title: 'Detail chain',
          children: [
            BodyText(
              'Push another detail screen to see the chain advance by one, '
              'then pop back through it. Depth $depth of '
              '${ScreenName.maxShowcaseDepth}.',
            ),
            ContractButton(
              id: SampleId.btnShowcasePushDetail,
              title: atCap ? 'Chain limit reached' : 'Push another',
              onTap: () {
                if (!atCap) {
                  pushShowcaseDetail(context, depth + 1);
                }
              },
            ),
            ContractButton(
              id: SampleId.btnShowcaseBack,
              title: 'Back',
              primary: false,
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ],
    );
  }
}

/// A tap needs no SDK call: `Connect` logs every pointer-up as a tap.
class _TapCard extends StatefulWidget {
  const _TapCard();

  @override
  State<_TapCard> createState() => _TapCardState();
}

class _TapCardState extends State<_TapCard>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  int _taps = 0;

  /// The plugin posts every tap under the Connect widget's path, not the
  /// tapped control's id; this reads that path from the plugin's registry.
  String? _postedTapId() {
    final connect = context.findAncestorWidgetOfExactType<Connect>();
    return connect == null
        ? null
        : WidgetPath.getPath(connect.hashCode)?.widgetPath();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final postedId = _postedTapId();
    return SampleCard(
      title: 'Taps',
      children: [
        const BodyText(
          'Every touch inside Connect is logged as a tap. Nothing to call — '
          'tap the button and look for the tap in the next post.',
        ),
        ContractButton(
          id: SampleId.btnShowcaseTap,
          title: 'Tap me',
          onTap: () => setState(() => _taps++),
        ),
        ContractText(
          id: SampleId.txtShowcaseTaps,
          text: postedId == null
              ? 'taps: $_taps'
              : 'taps: $_taps · control id: $postedId',
        ),
      ],
    );
  }
}

class _TextCaptureCard extends StatefulWidget {
  const _TextCaptureCard();

  @override
  State<_TextCaptureCard> createState() => _TextCaptureCardState();
}

class _TextCaptureCardState extends State<_TextCaptureCard>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return const SampleCard(
      title: 'Text entry and masking',
      children: [
        BodyText(
          'Type into a field; a value matching a masking rule in '
          'ConnectConfig.json is redacted before it leaves the device.',
        ),
        SampleTextField(id: SampleId.fieldShowcaseNote, label: 'Plain field'),
        SampleTextField(
          id: SampleId.fieldShowcaseSecret,
          label: 'Masked field',
        ),
        BodyText(
          'The sample config masks values starting with SECRET-: capitals '
          'become X, lowercase x, digits 9, other symbols #.',
        ),
      ],
    );
  }
}

/// The plugin's custom event takes string values only, so the React Native
/// sample's `isTrial: false` and `seats: 2` are sent as text.
const Map<String, String> _customEventValues = {
  'tier': 'pro',
  'isTrial': 'false',
  'seats': '2',
};

/// Shared with Verification, as in the React Native sample.
class CustomEventCard extends StatefulWidget {
  const CustomEventCard({super.key});

  @override
  State<CustomEventCard> createState() => _CustomEventCardState();
}

class _CustomEventCardState extends State<CustomEventCard>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  String? _result;

  Future<void> _send() async {
    var ok = true;
    try {
      await PluginConnect.tlApplicationCustomEvent(
        eventName: 'demoCustomEvent',
        customData: _customEventValues,
        logLevel: 1,
      );
    } on ConnectException {
      ok = false;
    }
    if (mounted) {
      setState(
        () => _result =
            ok
            ? '✓ queued demoCustomEvent — read customEvent in the posted '
                  'message'
            : '✗ failed demoCustomEvent',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SampleCard(
      title: 'Custom event',
      children: [
        BodyText(jsonEncode(_customEventValues)),
        ContractButton(
          id: SampleId.btnSendCustomEvent,
          title: 'Send custom event',
          onTap: _send,
        ),
        if (_result case final result?)
          ContractText(id: SampleId.txtCustomEventResult, text: result),
      ],
    );
  }
}

const Map<String, dynamic> _nestedSignal = {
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

const Map<String, dynamic> _flatSignal = {
  'signalType': 'pageview',
  'pageCategory': 'behaviour-demo',
};

/// Shared with Verification, as in the React Native sample.
class SignalCard extends StatefulWidget {
  const SignalCard({super.key});

  @override
  State<SignalCard> createState() => _SignalCardState();
}

class _SignalCardState extends State<SignalCard>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  String? _result;

  Future<void> _send(String label, Map<String, dynamic> signal) async {
    var ok = true;
    try {
      await PluginConnect.logSignal(signalData: signal, logLevel: 1);
    } on ConnectException {
      ok = false;
    }
    if (mounted) {
      setState(
        () => _result = '${ok ? '✓' : '✗'} $label — ${jsonEncode(signal)}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SampleCard(
      title: 'Log Signal',
      children: [
        const BodyText(
          'Sends a signal through logSignal. The nested payload carries an '
          'object and an array of objects; the flat one is scalars only.',
        ),
        ContractButton(
          id: SampleId.btnSendNestedSignal,
          title: 'Send Nested Signal',
          onTap: () => _send('nested', _nestedSignal),
        ),
        ContractButton(
          id: SampleId.btnSendFlatSignal,
          title: 'Send Flat Signal',
          primary: false,
          onTap: () => _send('flat', _flatSignal),
        ),
        if (_result case final result?)
          ContractText(id: SampleId.txtSignalResult, text: result),
      ],
    );
  }
}

/// An error the app caught. The plugin posts its `toString()` as the
/// exception's description, so it is the bare message.
class _HandledShowcaseException implements Exception {
  const _HandledShowcaseException(this.message);

  final String message;

  @override
  String toString() => message;
}

class _ExceptionCard extends StatefulWidget {
  const _ExceptionCard();

  @override
  State<_ExceptionCard> createState() => _ExceptionCardState();
}

class _ExceptionCardState extends State<_ExceptionCard>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  String? _result;

  Future<void> _report() async {
    try {
      throw const _HandledShowcaseException('Showcase: handled exception');
    } on _HandledShowcaseException catch (error, stack) {
      var ok = true;
      try {
        await PluginConnect.tlApplicationCaughtException(
          caughtException: error,
          stack: stack,
        );
      } on ConnectException {
        ok = false;
      }
      if (mounted) {
        setState(
          () => _result = ok
              ? '✓ queued exception "$error"'
              : '✗ failed exception "$error"',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SampleCard(
      title: 'Exceptions',
      children: [
        const BodyText(
          'Unhandled errors are reported automatically. For errors your app '
          'catches, tlApplicationCaughtException reports them explicitly. '
          'This button throws, catches and reports one.',
        ),
        ContractButton(
          id: SampleId.btnShowcaseException,
          title: 'Log a handled exception',
          onTap: _report,
        ),
        if (_result case final result?)
          ContractText(id: SampleId.txtShowcaseExceptionResult, text: result),
      ],
    );
  }
}

/// A dialog drawn by Flutter: the plugin has no platform alert, so this is a
/// dialog route on the tab's navigator, which its observer logs.
class _DialogCard extends StatefulWidget {
  const _DialogCard();

  @override
  State<_DialogCard> createState() => _DialogCardState();
}

class _DialogCardState extends State<_DialogCard>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  String? _last;

  Future<void> _show() async {
    final pressed = await showGeneralDialog<String>(
      context: context,
      useRootNavigator: false,
      barrierColor: const Color(0x731F1E5D),
      pageBuilder: (context, _, _) => const _ShowcaseDialog(),
    );
    if (pressed != null && mounted) {
      setState(() => _last = '$pressed pressed');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SampleCard(
      title: 'Dialogs',
      children: [
        const BodyText(
          'Opens a dialog with OK and Cancel. Each press is logged, and the '
          'dialog is a screen of its own while it is up.',
        ),
        ContractButton(
          id: SampleId.btnShowcaseDialog,
          title: 'Show a dialog',
          onTap: _show,
        ),
        if (_last case final last?)
          ContractText(id: SampleId.txtShowcaseDialogResult, text: last),
      ],
    );
  }
}

class _ShowcaseDialog extends StatelessWidget {
  const _ShowcaseDialog();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(32),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: SampleColors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Showcase dialog',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const BodyText('Pick a button — each press is logged.'),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                for (final (label, id) in const [
                  ('Cancel', SampleId.btnShowcaseDialogCancel),
                  ('OK', SampleId.btnShowcaseDialogOk),
                ])
                  Semantics(
                    identifier: id,
                    button: true,
                    container: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(context).pop(label),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 16,
                        ),
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: SampleColors.periwinkle,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
