import 'package:flutter/material.dart';
import '../theme/zenji_theme.dart';

/// Shared visual identity layer used behind every screen.
/// Keeps the existing product flows intact while giving the whole app a
/// consistent Zanzibar coastal atmosphere.
class BeachAtmosphere extends StatelessWidget {
  final Widget child;
  final bool showImage;
  final double imageOpacity;

  const BeachAtmosphere({
    super.key,
    required this.child,
    this.showImage = true,
    this.imageOpacity = 0.16,
  });

  @override
  Widget build(BuildContext context) {
    final look = ZenjiTheme.of(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: look.paper),
        if (showImage)
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: imageOpacity,
                child: Image.asset(
                  'assets/images/zanzibar_beach_hero.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                  look.card.withValues(alpha: 0.28),
                  Colors.transparent,
                  look.card.withValues(alpha: 0.12),
                ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: -90,
          right: -70,
          child: IgnorePointer(
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: look.action.withValues(alpha: 0.10),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -110,
          left: -80,
          child: IgnorePointer(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF9CA3AF).withValues(alpha: 0.14),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class BeachSectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const BeachSectionTitle({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final look = ZenjiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: look.screenTitle),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: look.meta),
        ],
      ],
    );
  }
}
