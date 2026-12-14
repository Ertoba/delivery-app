import 'package:flutter/material.dart';

/// Reveal the already-open modal instead of pushing a second payment route.
class CashPaymentEntrance extends StatelessWidget {
  static const duration = Duration(milliseconds: 320);

  final double initialHeightFactor;
  final Widget Function(bool showWebContent) builder;

  const CashPaymentEntrance({
    super.key,
    required this.initialHeightFactor,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context) || initialHeightFactor >= 1) {
      return builder(true);
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: initialHeightFactor, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, heightFactor, _) => ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: heightFactor,
          child: builder(heightFactor >= 1),
        ),
      ),
    );
  }
}
