import 'package:flutter/widgets.dart';

abstract final class SampleColors {
  static const Color violet = Color(0xFF1F1E5D);
  static const Color periwinkle = Color(0xFF706CFF);
  static const Color lightGrey = Color(0xFFEFEFEF);
  static const Color middleGrey = Color(0xFFD0D1D8);
  static const Color darkGrey = Color(0xFF5A5D77);
  static const Color white = Color(0xFFFFFFFF);
}

/// A tappable control that carries contract id [id] on its own semantics node.
class ContractButton extends StatelessWidget {
  const ContractButton({
    super.key,
    required this.id,
    required this.title,
    required this.onTap,
    this.primary = true,
  });

  final String id;
  final String title;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: id,
      container: true,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            color: primary ? SampleColors.periwinkle : SampleColors.white,
            border: Border.all(color: SampleColors.periwinkle),
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              color: primary ? SampleColors.white : SampleColors.periwinkle,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// A line of text that carries contract id [id] on its own semantics node.
class ContractText extends StatelessWidget {
  const ContractText({super.key, required this.id, required this.text});

  final String id;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: id,
      container: true,
      child: Text(text, style: const TextStyle(fontSize: 13)),
    );
  }
}

/// A screen of the sample: its title over a scrolling column of [children].
class SampleScreen extends StatelessWidget {
  const SampleScreen({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: SampleColors.lightGrey,
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            for (final child in children) ...[
              const SizedBox(height: 16),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// A titled white card.
class SampleCard extends StatelessWidget {
  const SampleCard({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SampleColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          for (final child in children) ...[
            const SizedBox(height: 12),
            child,
          ],
        ],
      ),
    );
  }
}

/// Explanatory copy inside a card.
class BodyText extends StatelessWidget {
  const BodyText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 13, color: SampleColors.darkGrey),
    );
  }
}
