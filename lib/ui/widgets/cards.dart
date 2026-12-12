import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Weiße, abgerundete Karte mit weichem Schatten; antippbar, wenn [onTap] gesetzt ist.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(20)});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: DecoratedBox(
      decoration: cardDecoration,
      child: Material(
        color: Colors.transparent,
        borderRadius: cardRadius,
        child: InkWell(
          borderRadius: cardRadius,
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    ),
  );
}

/// Leerer Zustand: Symbol im lila Kreis und ein freundlicher Satz.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: const BoxDecoration(color: lavenderSoft, shape: BoxShape.circle),
          child: Icon(icon, size: 40, color: primary),
        ),
        const SizedBox(height: 18),
        Text(text, textAlign: TextAlign.center, style: metaStyle.copyWith(fontSize: 15)),
      ],
    ),
  );
}
