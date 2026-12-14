// Material's TextField only: the plugin lays out text input from TextField
// and TextFormField alone. material.dart is deprecated from Flutter 3.47.
// ignore: deprecated_member_use
import 'package:flutter/material.dart'
    show InputDecoration, Material, MaterialType, OutlineInputBorder, TextField;
import 'package:flutter/widgets.dart';

import 'contract.dart';
import 'widgets.dart';

/// The address the masking cards show; the email pattern of the sample's
/// `MaskValueList` matches it.
const String maskedAddress = 'analyticsp2@test.com';

/// The masking-rules card's password, filled in from the start.
const String maskRulesPassword = 'sample-pass-42';

/// A [SampleCard] that the screen's lazy list keeps when it scrolls far off,
/// so what was typed or revealed in it survives the E2E suite's swipes.
class _KeptAliveCard extends StatefulWidget {
  const _KeptAliveCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  State<_KeptAliveCard> createState() => _KeptAliveCardState();
}

class _KeptAliveCardState extends State<_KeptAliveCard>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SampleCard(title: widget.title, children: widget.children);
  }
}

/// A labelled text field that carries contract id [id] on the field's own
/// semantics node, where the E2E suite types into it.
class SampleTextField extends StatelessWidget {
  const SampleTextField({
    super.key,
    required this.id,
    required this.label,
    this.placeholder,
    this.controller,
    this.focusNode,
    this.obscureText = false,
  });

  final String id;
  final String label;
  final String? placeholder;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: MergeSemantics(
        child: Semantics(
          identifier: id,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            obscureText: obscureText,
            style: const TextStyle(color: SampleColors.violet, fontSize: 15),
            decoration: InputDecoration(
              labelText: label,
              hintText: placeholder,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Counts the field under test's focus, blur and end-of-editing events. A
/// Flutter field ends editing when it loses focus, so blur and end editing
/// count together.
class FocusEventsCard extends StatefulWidget {
  const FocusEventsCard({super.key});

  @override
  State<FocusEventsCard> createState() => _FocusEventsCardState();
}

class _FocusEventsCardState extends State<FocusEventsCard> {
  final FocusNode _probe = FocusNode();
  final FocusNode _other = FocusNode();
  int _focus = 0;
  int _blur = 0;
  int _endEditing = 0;

  @override
  void initState() {
    super.initState();
    _probe.addListener(() {
      if (!mounted) {
        return;
      }
      setState(() {
        if (_probe.hasFocus) {
          _focus++;
        } else {
          _blur++;
          _endEditing++;
        }
      });
    });
  }

  @override
  void dispose() {
    _probe.dispose();
    _other.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _KeptAliveCard(
      title: 'Text field focus events',
      children: [
        ContractText(
          id: SampleId.txtFocusEvents,
          text: 'focus $_focus, blur $_blur, end editing $_endEditing',
        ),
        ContractButton(
          id: SampleId.btnFocusOther,
          title: 'Focus the other field',
          primary: false,
          onTap: _other.requestFocus,
        ),
        SampleTextField(
          id: SampleId.focusProbeField,
          label: 'Field under test',
          placeholder: 'Tap here',
          focusNode: _probe,
        ),
        SampleTextField(
          id: 'focus_other_field',
          label: 'Other field',
          placeholder: 'The button focuses this field',
          focusNode: _other,
        ),
      ],
    );
  }
}

/// A field whose typed value the layout config's `SECRET-` rule masks.
class MaskedFieldCard extends StatelessWidget {
  const MaskedFieldCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const _KeptAliveCard(
      title: 'Layout config applied',
      children: [
        SampleTextField(
          id: SampleId.fieldMasked,
          label: 'Masked field',
          placeholder: 'Type here',
        ),
        BodyText(
          'Type a value starting with SECRET-. In the layout message it '
          'should be masked per the Sensitive rules — capitals to X, '
          'lowercase to x, digits to 9 — not the text you typed.',
        ),
      ],
    );
  }
}

/// A row of a masking card: what it tests over the text it shows, which
/// carries contract id [id] and, when given, the accessibility [label] and
/// [value] instead of its own text.
class _MaskRow extends StatelessWidget {
  const _MaskRow({
    required this.caption,
    required this.id,
    required this.text,
    this.label,
    this.value,
  });

  final String caption;
  final String id;
  final String text;
  final String? label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BodyText(caption),
        const SizedBox(height: 4),
        if (label == null)
          ContractText(id: id, text: text)
        else
          Semantics(
            identifier: id,
            container: true,
            label: label,
            value: value,
            excludeSemantics: true,
            child: Text(text, style: const TextStyle(fontSize: 13)),
          ),
      ],
    );
  }
}

/// Masked text in the captured accessibility label: a row without a label of
/// its own, one with an explicit label, and one with a label and a value.
class AccessibilityMaskCard extends StatelessWidget {
  const AccessibilityMaskCard({super.key});

  @override
  Widget build(BuildContext context) {
    return _KeptAliveCard(
      title: 'Accessibility label masking',
      children: [
        _MaskRow(
          caption: '1 · no explicit label',
          id: SampleId.accessibilityMaskRows[0],
          text: maskedAddress,
        ),
        _MaskRow(
          caption: '2 · explicit label',
          id: SampleId.accessibilityMaskRows[1],
          text: maskedAddress,
          label: 'Email address',
        ),
        _MaskRow(
          caption: '3 · label + value',
          id: SampleId.accessibilityMaskRows[2],
          text: maskedAddress,
          label: 'Email address',
          value: maskedAddress,
        ),
        const BodyText(
          "In each row's accessibility object the label should be masked per "
          'the Sensitive rules, or absent.',
        ),
        const SampleTextField(
          id: 'a11y_field',
          label: 'Masked input (for comparison)',
          placeholder: 'Type here',
        ),
      ],
    );
  }
}

/// Value, id and password rules over every captured surface: rows, fields,
/// the send button's title and the screenshot that comes with its tap.
class MaskingRulesCard extends StatefulWidget {
  const MaskingRulesCard({super.key});

  @override
  State<MaskingRulesCard> createState() => _MaskingRulesCardState();
}

class _MaskingRulesCardState extends State<MaskingRulesCard> {
  final TextEditingController _email = TextEditingController(
    text: maskedAddress,
  );
  final TextEditingController _password = TextEditingController(
    text: maskRulesPassword,
  );
  bool _revealed = false;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _KeptAliveCard(
      title: 'Masking rules',
      children: [
        const _MaskRow(
          caption: '1 · value rule, with a label',
          id: SampleId.maskRulesLabelled,
          text: maskedAddress,
          label: 'Contact email',
        ),
        const _MaskRow(
          caption: '2 · value rule, no label',
          id: SampleId.maskRulesUnlabelled,
          text: maskedAddress,
        ),
        const _MaskRow(
          caption:
              '3 · id rule — not applied in Flutter: MaskIdList matches '
              'widget paths, not ids',
          id: SampleId.maskRulesCard,
          text: '4111 1111 1111 1111',
          label: 'Card number',
        ),
        SampleTextField(
          id: SampleId.maskRulesEmailField,
          label: 'Email field',
          controller: _email,
        ),
        SampleTextField(
          id: SampleId.maskRulesPassword,
          label: 'Password',
          controller: _password,
          obscureText: !_revealed,
        ),
        ContractButton(
          id: SampleId.btnMaskRulesReveal,
          title: _revealed ? 'Hide password' : 'Show password',
          primary: false,
          onTap: () => setState(() => _revealed = !_revealed),
        ),
        const SampleTextField(
          id: SampleId.maskRulesTyped,
          label: 'Typed value',
          placeholder: 'Type here',
        ),
        ContractButton(
          id: SampleId.btnMaskRulesSend,
          title: 'Send to $maskedAddress',
          onTap: () => setState(() => _sent = true),
        ),
        if (_sent)
          const ContractText(
            id: SampleId.txtMaskRulesResult,
            text:
                'Tap sent. Its screenshot should obscure every masked row '
                'above, the typed one included.',
          ),
      ],
    );
  }
}

/// Runtime capture control. The plugin has no `disable` or `enable`, so each
/// button reports that instead of calling one.
class CaptureControlCard extends StatefulWidget {
  const CaptureControlCard({super.key});

  @override
  State<CaptureControlCard> createState() => _CaptureControlCardState();
}

class _CaptureControlCardState extends State<CaptureControlCard> {
  String? _state;

  @override
  Widget build(BuildContext context) {
    return _KeptAliveCard(
      title: 'Runtime capture control',
      children: [
        const BodyText(
          'disable() should stop capture until enable(). The Flutter plugin '
          'has neither yet.',
        ),
        ContractButton(
          id: SampleId.btnCaptureDisable,
          title: 'Disable SDK',
          onTap: () => setState(
            () => _state =
                'disable() unavailable — the Flutter plugin has no disable '
                'API; capture continues',
          ),
        ),
        ContractButton(
          id: SampleId.btnCaptureEnable,
          title: 'Re-enable SDK',
          onTap: () => setState(
            () => _state =
                'enable() unavailable — the Flutter plugin has no enable API',
          ),
        ),
        if (_state case final state?)
          ContractText(id: SampleId.txtCaptureState, text: state),
      ],
    );
  }
}
