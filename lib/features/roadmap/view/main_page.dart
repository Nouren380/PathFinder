import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_nav.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/theme_cubit.dart';
import '../../profile/view/profile_page.dart';
import '../cubit/roadmaps_cubit.dart';
import 'ai_advisor_page.dart';
import 'home_page.dart';
import 'my_roadmap_page.dart';
import 'progress_page.dart';
import 'tracks_page.dart';

// Bottom navigation like the design:
// Home, Track Path, Roadmap, AI Advisor (big purple button), Progress, Profile.
// The pages open INSIDE this page (its own Navigator), so the bottom bar
// stays on every screen: lessons, quizzes, exams, everything.
class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _currentIndex = 0;
  final List<int> _history = []; // the tabs opened before, for "back"
  GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    // Load the user's saved roadmaps from Firestore.
    context.read<RoadmapsCubit>().loadRoadmaps();
    // Load the saved dark mode choice.
    context.read<ThemeCubit>().loadSaved();

    AppNav.openTabCallback = _openTab;
    AppNav.previousTabCallback = _previousTab;
    AppNav.hasPreviousTab = () => _history.isNotEmpty;
    // When the language changes, translate the saved roadmaps too.
    AppSettings.onLanguageChanged =
        context.read<RoadmapsCubit>().translateRoadmaps;
  }

  void _openTab(int index) {
    if (index == _currentIndex) {
      // Same tab: go back to its first page.
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() {
      _history.add(_currentIndex);
      _currentIndex = index;
      _navigatorKey = GlobalKey<NavigatorState>(); // fresh page stack
    });
  }

  void _previousTab() {
    if (_history.isEmpty) return;
    setState(() {
      _currentIndex = _history.removeLast();
      _navigatorKey = GlobalKey<NavigatorState>();
    });
  }

  // The phone's back button: back one page, then back one tab.
  void _onSystemBack() {
    final navigator = _navigatorKey.currentState;
    if (navigator != null && navigator.canPop()) {
      navigator.pop();
    } else if (_history.isNotEmpty) {
      _previousTab();
    } else {
      SystemNavigator.pop(); // close the app
    }
  }

  Widget _tabPage(int index) {
    switch (index) {
      case 1:
        return TracksPage(onOpenTab: _openTab);
      case 2:
        return MyRoadmapPage(onOpenTab: _openTab);
      case 3:
        return const AiAdvisorPage();
      case 4:
        return const ProgressPage();
      case 5:
        return const ProfilePage();
      default:
        return HomePage(onOpenTab: _openTab);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _onSystemBack();
      },
      child: Scaffold(
        body: SafeArea(
          child: Navigator(
            key: _navigatorKey,
            onGenerateRoute: (settings) => MaterialPageRoute(
              builder: (context) => _tabPage(_currentIndex),
            ),
          ),
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.card(context),
            border: Border(top: BorderSide(color: AppColors.line(context))),
          ),
          child: SafeArea(
            child: SizedBox(
              height: 64,
              child: Row(
                children: [
                  _navItem(0, Icons.home_outlined,
                      AppSettings.tr('Home', 'الرئيسية')),
                  _navItem(1, Icons.alt_route,
                      AppSettings.tr('Track Path', 'التراكات')),
                  _navItem(2, Icons.route_outlined,
                      AppSettings.tr('Roadmap', 'خريطتي')),
                  _aiButton(),
                  _navItem(4, Icons.donut_large,
                      AppSettings.tr('Progress', 'تقدّمي')),
                  _navItem(5, Icons.account_circle_outlined,
                      AppSettings.tr('Profile', 'حسابي')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    final selected = _currentIndex == index;
    final color = selected ? AppColors.primary : AppColors.grey;
    return Expanded(
      child: InkWell(
        onTap: () => _openTab(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: color,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // The round purple "AI Advisor" button in the middle.
  Widget _aiButton() {
    final selected = _currentIndex == 3;
    return Expanded(
      child: InkWell(
        onTap: () => _openTab(3),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child:
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 2),
            Text(
              AppSettings.tr('AI Advisor', 'المساعد'),
              maxLines: 1,
              style: TextStyle(
                fontSize: 10,
                color: selected ? AppColors.primary : AppColors.grey,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
