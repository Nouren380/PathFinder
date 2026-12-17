import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../shared/app_colors.dart';
import '../../../../shared/app_settings.dart';
import '../../../../shared/widgets/pf_widgets.dart';
import '../../data/study_repository.dart';
import '../leaderboard_page.dart';

// "Weekly Friends Leaderboard": the top 3 students from Firestore.
// Each finished lesson gives 100 XP.
class LeaderboardCard extends StatefulWidget {
  final bool bigTitle; // the Profile page uses a capital label

  const LeaderboardCard({super.key, this.bigTitle = false});

  @override
  State<LeaderboardCard> createState() => _LeaderboardCardState();
}

class _LeaderboardCardState extends State<LeaderboardCard> {
  final StudyRepository _repository = StudyRepository();
  List<Map<String, dynamic>> _students = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() async {
    try {
      final students = await _repository.getLeaderboard();
      setState(() {
        _students = students.take(3).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = FirebaseAuth.instance.currentUser?.uid;
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events, color: AppColors.orange),
              const SizedBox(width: 8),
              Expanded(
                child: widget.bigTitle
                    ? PfLabel(AppSettings.tr('Weekly Friends Leaderboard', 'المتصدرين'),
                        color: AppColors.grey)
                    : Text(AppSettings.tr('Weekly Friends Leaderboard', 'المتصدرين'),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const LeaderboardPage()),
                ),
                child: Text(AppSettings.tr('View all', 'شوف الكل')),
              ),
            ],
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator()),
            ),
          for (int i = 0; i < _students.length; i++)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _students[i]['id'] == myId
                    ? AppColors.soft(context, AppColors.primaryLight)
                    : Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(14),
                border: _students[i]['id'] == myId
                    ? Border.all(color: AppColors.primary)
                    : null,
              ),
              child: Row(
                children: [
                  Text('${i + 1}',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: i == 0 ? AppColors.orange : AppColors.grey)),
                  const SizedBox(width: 12),
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: AppColors.primary,
                    child: Text(
                      '${_students[i]['name']}'.isEmpty
                          ? '?'
                          : '${_students[i]['name']}'[0].toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _students[i]['id'] == myId
                          ? '${_students[i]['name']} (${AppSettings.tr('You', 'إنت')})'
                          : '${_students[i]['name']}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text('${(_students[i]['topicsDone'] ?? 0) * 100} XP',
                      style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontFamily: monoFont)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
