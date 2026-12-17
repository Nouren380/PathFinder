import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../features/roadmap/data/study_repository.dart';
import '../app_colors.dart';
import '../app_nav.dart';
import '../app_settings.dart';
import 'app_logo.dart';

// Small widgets used by many screens, so every screen looks like the design.

const String monoFont = 'monospace';

// A white card with round corners and a thin border.
class PfCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final double borderWidth;

  const PfCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
    this.onTap,
    this.borderWidth = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: color ?? AppColors.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: borderColor ?? AppColors.line(context),
          width: borderWidth,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

// A small rounded label, e.g. "Passed", "Beginner", "Coming Soon".
class PfPill extends StatelessWidget {
  final String text;
  final Color textColor;
  final Color? background;
  final Color? borderColor;
  final IconData? icon;
  final bool mono;

  const PfPill({
    super.key,
    required this.text,
    this.textColor = AppColors.primary,
    this.background,
    this.borderColor,
    this.icon,
    this.mono = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background ?? AppColors.soft(context, AppColors.primaryLight),
        borderRadius: BorderRadius.circular(20),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) Icon(icon, size: 14, color: textColor),
          if (icon != null) const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFamily: mono ? monoFont : null,
            ),
          ),
        ],
      ),
    );
  }
}

// Purple capital label above a title, e.g. "PART 01 • THE CORE IDEA".
class PfLabel extends StatelessWidget {
  final String text;
  final Color color;

  const PfLabel(this.text, {super.key, this.color = AppColors.primary});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        color: color,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }
}

// Text where `code` is purple monospace and **bold** is bold.
// Gemini writes the lessons with these marks.
class RichLine extends StatelessWidget {
  final String text;
  final double fontSize;

  const RichLine(this.text, {super.key, this.fontSize = 15});

  @override
  Widget build(BuildContext context) {
    final spans = <TextSpan>[];
    // Split by ` first: odd parts are code.
    final codeParts = text.split('`');
    for (int i = 0; i < codeParts.length; i++) {
      if (i.isOdd) {
        spans.add(TextSpan(
          text: codeParts[i],
          style: const TextStyle(color: AppColors.primary, fontFamily: monoFont),
        ));
        continue;
      }
      // Then split by **: odd parts are bold.
      final boldParts = codeParts[i].split('**');
      for (int j = 0; j < boldParts.length; j++) {
        spans.add(TextSpan(
          text: boldParts[j],
          style: j.isOdd ? const TextStyle(fontWeight: FontWeight.bold) : null,
        ));
      }
    }
    return Text.rich(
      TextSpan(
        children: spans,
        style: TextStyle(
          fontSize: fontSize,
          height: 1.5,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      textDirection: AppSettings.textDirection,
    );
  }
}

// The circle with the user's initials (top right of the screens).
class ProfileCircle extends StatelessWidget {
  final double size;

  const ProfileCircle({super.key, this.size = 40});

  static String initials() {
    final name = FirebaseAuth.instance.currentUser?.displayName ?? '';
    final words = name.trim().split(' ').where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) return words[0][0].toUpperCase();
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.card(context),
        border: Border.all(color: AppColors.primary, width: 1.5),
      ),
      child: Text(
        initials(),
        style: TextStyle(
          color: AppColors.primary,
          fontWeight: FontWeight.bold,
          fontSize: size * 0.35,
        ),
      ),
    );
  }
}

// The "عربي / EN" switch. It changes the language of Gemini's content.
class LanguagePill extends StatefulWidget {
  final VoidCallback? onChanged;

  const LanguagePill({super.key, this.onChanged});

  @override
  State<LanguagePill> createState() => _LanguagePillState();
}

class _LanguagePillState extends State<LanguagePill> {
  Future<void> _toggle() async {
    final newLanguage =
        AppSettings.language == 'Arabic' ? 'English' : 'Arabic';
    setState(() {
      AppSettings.language = newLanguage;
    });
    // Show every open screen in the new language.
    AppSettings.refreshScreens();
    await StudyRepository().saveLanguage(newLanguage);
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = AppSettings.language == 'Arabic';
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: _toggle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.card(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.translate, size: 15, color: AppColors.primary),
            const SizedBox(width: 4),
            Text(isArabic ? 'عربي' : 'EN',
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.bold)),
            Text(isArabic ? ' / EN' : ' / عربي',
                style: const TextStyle(fontSize: 12, color: AppColors.grey)),
          ],
        ),
      ),
    );
  }
}

// The profile icon at the top: opens the Profile tab.
class ProfileButton extends StatelessWidget {
  const ProfileButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: AppSettings.tr('Profile', 'حسابي'),
      icon: const Icon(Icons.account_circle_outlined, size: 26),
      onPressed: AppNav.openProfile,
    );
  }
}

// A top bar for pages that use Scaffold(appBar: ...).
PreferredSizeWidget pfBar(String title) {
  return PreferredSize(
    preferredSize: const Size.fromHeight(66),
    child: SafeArea(child: PfHeader(title: title, showBack: true)),
  );
}

// The top bar of the screens: back arrow, title, language, profile.
// The back arrow shows on every page that has a page (or a tab) before it.
class PfHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String smallLabel; // purple label above the title
  final bool showBack;
  final Widget? trailing; // replaces the language + profile buttons
  final VoidCallback? onLanguageChanged;
  final bool logo; // show the PathFinder logo instead of the title
  final EdgeInsets padding;

  const PfHeader({
    super.key,
    this.title = '',
    this.logo = false,
    this.subtitle = '',
    this.smallLabel = '',
    this.showBack = false,
    this.trailing,
    this.onLanguageChanged,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 8),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          if (showBack || AppNav.canGoBack(context))
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => AppNav.goBack(context),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.card(context),
                    border: Border.all(color: AppColors.line(context)),
                  ),
                  child: const Icon(Icons.arrow_back, size: 20),
                ),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (smallLabel.isNotEmpty) PfLabel(smallLabel),
                // On small phones the logo gets smaller instead of hiding.
                if (logo)
                  const FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: AppLogo(),
                  ),
                if (!logo)
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 21, fontWeight: FontWeight.bold),
                ),
                if (subtitle.isNotEmpty)
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.grey)),
              ],
            ),
          ),
          if (trailing != null) ...[
            trailing!,
            const ProfileButton(),
          ] else ...[
            LanguagePill(onChanged: onLanguageChanged),
            const ProfileButton(),
          ],
        ],
      ),
    );
  }
}

// A big purple button with round corners, e.g. "Take Topic Quiz →".
class PfButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon; // shown before the text
  final bool arrow; // shows → after the text
  final Color color;

  const PfButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.arrow = false,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30)),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) Icon(icon, size: 18),
            if (icon != null) const SizedBox(width: 8),
            // Long text becomes a bit smaller instead of being cut.
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(text,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
            if (arrow) const SizedBox(width: 8),
            if (arrow) const Icon(Icons.arrow_forward, size: 18),
          ],
        ),
      ),
    );
  }
}

// A white button with a border, e.g. "Regenerate", "Ask AI".
class PfOutlineButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;

  const PfOutlineButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          backgroundColor: AppColors.card(context),
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          side: BorderSide(color: AppColors.line(context)),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30)),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) Icon(icon, size: 18),
            if (icon != null) const SizedBox(width: 6),
            Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
