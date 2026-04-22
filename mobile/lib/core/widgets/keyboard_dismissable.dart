import 'package:flutter/material.dart';

/// Wrap any screen (or subtree) with this widget so that tapping
/// anywhere outside a focused text field automatically dismisses
/// the soft keyboard — no manual GestureDetector needed per page.
class KeyboardDismissable extends StatelessWidget {
  final Widget child;
  const KeyboardDismissable({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // HitTestBehavior.translucent lets taps fall through to children,
      // so buttons / list items still work normally.
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: child,
    );
  }
}
