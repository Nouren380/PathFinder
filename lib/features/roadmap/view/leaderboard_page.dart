import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../data/study_repository.dart';

// Top 10 students by topics finished (from Firestore: leaderboard).
class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  final StudyRepository _repository = StudyRepository();
  List<Map<String, dynamic>> _students = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLeaderboard();
  }

  void _loadLeaderboard() async {
    try {
      final students = await _repository.getLeaderboard();
      setState(() {
        _students = students;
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

    return Scaffold(
      appBar: pfBar(AppSettings.tr('Leaderboard', 'المتصدرين')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  AppSettings.tr('Students who finished the most topics (each one passed with a quiz).',
                      'الطلبة اللي خلصوا أكتر مواضيع (كل موضوع نجحوا فيه بكويز).'),
                  style: const TextStyle(color: AppColors.grey),
                ),
                const SizedBox(height: 12),
                for (int i = 0; i < _students.length; i++)
                  Card(
                    color: _students[i]['id'] == myId
                        ? AppColors.soft(context, AppColors.primaryLight)
                        : AppColors.card(context),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            i < 3 ? AppColors.orange : AppColors.border,
                        child: Text('${i + 1}',
                            style: const TextStyle(color: Colors.white)),
                      ),
                      title: Text(_students[i]['id'] == myId
                          ? '${_students[i]['name']} (${AppSettings.tr('you', 'إنت')})'
                          : '${_students[i]['name']}'),
                      trailing: Text('${_students[i]['topicsDone']} ${AppSettings.tr('topics', 'مواضيع')}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
              ],
            ),
    );
  }
}
