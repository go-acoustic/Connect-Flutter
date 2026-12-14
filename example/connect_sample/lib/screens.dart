import 'package:connect_flutter_plugin/connect_flutter_plugin.dart';
import 'package:flutter/widgets.dart';

import 'connect_profile.dart';
import 'contract.dart';
import 'gestures.dart';
import 'screen_views.dart';
import 'verification_cards.dart';
import 'widgets.dart';

/// The Behaviour tab's root: the way to Showcase and to Verification, and the
/// SDK configuration profile of this launch.
class BehaviourHub extends StatelessWidget {
  const BehaviourHub({super.key, required this.connectProfile});

  final Future<String?> connectProfile;

  @override
  Widget build(BuildContext context) {
    return SampleScreen(
      title: ScreenName.behaviour,
      children: [
        FutureBuilder<String?>(
          future: connectProfile,
          builder: (context, snapshot) => ContractText(
            id: SampleId.txtConnectProfile,
            text: switch (snapshot.connectionState) {
              ConnectionState.done when snapshot.hasError =>
                'Profile: unavailable',
              ConnectionState.done => connectProfileLine(snapshot.data),
              _ => 'Profile: …',
            },
          ),
        ),
        SampleCard(
          title: ScreenName.showcase,
          children: [
            const BodyText(
              'What the SDK captures in a Flutter app: screen views, taps, '
              'text entry, custom events, signals, dialogs and exceptions.',
            ),
            ContractButton(
              id: SampleId.btnOpenShowcase,
              title: 'Open Showcase',
              onTap: () =>
                  Navigator.of(context).pushNamed(ScreenName.showcase),
            ),
          ],
        ),
        SampleCard(
          title: ScreenName.verification,
          children: [
            const BodyText(
              'Release-verification checks, one card per scenario, for '
              'regression runs rather than as an integration reference.',
            ),
            ContractButton(
              id: SampleId.btnOpenVerification,
              title: 'Open Verification',
              primary: false,
              onTap: () =>
                  Navigator.of(context).pushNamed(ScreenName.verification),
            ),
          ],
        ),
      ],
    );
  }
}

/// The Identity tab's root.
class IdentityScreen extends StatelessWidget {
  const IdentityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SampleScreen(
      title: ScreenName.identity,
      children: [
        BodyText(
          'Identity signals are logged from the Verification screen of the '
          'Behaviour tab.',
        ),
      ],
    );
  }
}

/// Showcase. Its cards are added in a later step.
class ShowcaseScreen extends StatelessWidget {
  const ShowcaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SampleScreen(
      title: ScreenName.showcase,
      children: [
        BodyText('The Showcase cards are not in this build yet.'),
        GesturesOpenerCard(),
        CaptureControlCard(),
      ],
    );
  }
}

/// Verification. Its other cards are added in a later step.
class VerificationScreen extends StatelessWidget {
  const VerificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SampleScreen(
      title: ScreenName.verification,
      children: [
        FocusEventsCard(),
        ScreenViewsOpenerCard(),
        IdentityDefaultsCard(),
        MaskedFieldCard(),
        AccessibilityMaskCard(),
        MaskingRulesCard(),
        CaptureControlCard(),
      ],
    );
  }
}

/// Logs one identity with the defaults and one explicit `accountRegistered`.
///
/// The plugin has no `logIdentity` yet, so both go through `logSignal` in the
/// shape the native identity API posts (`signal.audience`, `signalType` and
/// the parameters). The defaulted one is what React Native's bridge supplies
/// when both optional arguments are omitted: `loggedIn` with `loginMethod`.
class IdentityDefaultsCard extends StatefulWidget {
  const IdentityDefaultsCard({super.key});

  @override
  State<IdentityDefaultsCard> createState() => _IdentityDefaultsCardState();
}

class _IdentityDefaultsCardState extends State<IdentityDefaultsCard>
    with AutomaticKeepAliveClientMixin {
  String? _result;

  // Verification's lazy list would otherwise drop the result on a far scroll.
  @override
  bool get wantKeepAlive => true;

  Future<void> _log(String outcome, Map<String, dynamic> signal) async {
    var ok = true;
    try {
      await PluginConnect.logSignal(signalData: signal);
    } on ConnectException {
      ok = false;
    }
    if (mounted) {
      setState(() => _result = '${ok ? '✓' : '✗'} $outcome');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SampleCard(
      title: 'Identity defaults',
      children: [
        const BodyText(
          'The first button logs an identity with both optional arguments '
          'omitted; the second an explicit accountRegistered.',
        ),
        ContractButton(
          id: SampleId.btnIdentityDefaulted,
          title: 'Log identity — omit both optional args',
          onTap: () => _log('defaulted — expect loginMethod: email', {
            'audience': {'Email': 'defaults@example.com'},
            'signalType': 'loggedIn',
            'loginMethod': 'email',
          }),
        ),
        ContractButton(
          id: SampleId.btnIdentityExplicit,
          title: 'Log accountRegistered — explicit',
          primary: false,
          onTap: () => _log('explicit — expect registrationMethod: email', {
            'audience': {'Email': 'explicit@example.com'},
            'signalType': 'accountRegistered',
            'registrationMethod': 'email',
          }),
        ),
        if (_result case final result?)
          ContractText(id: SampleId.txtIdentityDefaultsResult, text: result),
      ],
    );
  }
}
