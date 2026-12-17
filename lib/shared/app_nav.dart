import 'package:flutter/material.dart';

// Moving between the screens from anywhere in the app.
// MainPage fills these in, so every page can:
//   - open a tab of the bottom bar (e.g. the profile icon opens "Profile")
//   - go back to the page or the tab the student was on before.
class AppNav {
  static void Function(int index)? openTabCallback;
  static VoidCallback? previousTabCallback;
  static bool Function()? hasPreviousTab;

  // Tabs: 0 Home, 1 Track Path, 2 Roadmap, 3 AI Advisor, 4 Progress, 5 Profile
  static void openTab(int index) => openTabCallback?.call(index);

  static void openProfile() => openTab(5);

  // Is there a page (or a tab) to go back to?
  static bool canGoBack(BuildContext context) =>
      Navigator.of(context).canPop() || (hasPreviousTab?.call() ?? false);

  // Back to the page before, or to the tab before.
  static void goBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.pop(context);
    } else {
      previousTabCallback?.call();
    }
  }
}
