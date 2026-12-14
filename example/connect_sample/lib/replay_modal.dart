import 'package:flutter/widgets.dart';

import 'contract.dart';
import 'verification_cards.dart';
import 'widgets.dart';

/// Opens a replay modal: a route of its own on the tab's navigator, logged as
/// [ScreenName.replayModal]. The transparent one leaves the screen beneath
/// visible through a dimmed backdrop.
class ReplayModalCard extends StatelessWidget {
  const ReplayModalCard({super.key, this.transparent = false});

  final bool transparent;

  @override
  Widget build(BuildContext context) {
    return SampleCard(
      title: transparent ? 'Modal (transparent)' : 'Modal (opaque)',
      children: [
        const BodyText(
          'Opens a modal route. Every element inside it should be selectable '
          'in session replay, not just visible in the screenshot.',
        ),
        ContractButton(
          id: transparent
              ? SampleId.btnOpenReplayModalTransparent
              : SampleId.btnOpenReplayModalOpaque,
          title: 'Open modal',
          onTap: () => Navigator.of(context).push(
            PageRouteBuilder<void>(
              settings: const RouteSettings(name: ScreenName.replayModal),
              opaque: !transparent,
              pageBuilder: (context, _, _) =>
                  _ReplayModal(transparent: transparent),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReplayModal extends StatefulWidget {
  const _ReplayModal({required this.transparent});

  final bool transparent;

  @override
  State<_ReplayModal> createState() => _ReplayModalState();
}

class _ReplayModalState extends State<_ReplayModal> {
  final TextEditingController _note = TextEditingController();
  int _actionCount = 0;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: widget.transparent
          ? const Color(0x731F1E5D)
          : SampleColors.lightGrey,
      child: SafeArea(
        // WidgetsApp has no Scaffold to lift the content above the keyboard.
        minimum: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: SampleCard(
              title: 'Modal content',
              children: [
                const BodyText(
                  'Text, an input, and buttons — each should appear as its '
                  'own control in the captured layout.',
                ),
                SampleTextField(
                  id: SampleId.fieldReplayModalNote,
                  label: 'Note',
                  controller: _note,
                ),
                ContractButton(
                  id: SampleId.btnReplayModalAction,
                  title: 'Primary action',
                  onTap: () => setState(() => _actionCount++),
                ),
                ContractButton(
                  id: SampleId.btnCloseReplayModal,
                  title: 'Close',
                  primary: false,
                  onTap: () => Navigator.of(context).pop(),
                ),
                ListenableBuilder(
                  listenable: _note,
                  builder: (context, _) => ContractText(
                    id: SampleId.txtReplayModalResult,
                    text:
                        'Note: ${_note.text.isEmpty ? '—' : _note.text} · '
                        'Primary action taps: $_actionCount',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
