import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../data/roadmap_model.dart';

// Shown when a roadmap reaches 100%.
class CertificatePage extends StatelessWidget {
  final Roadmap roadmap;

  const CertificatePage({super.key, required this.roadmap});

  @override
  Widget build(BuildContext context) {
    final name = FirebaseAuth.instance.currentUser?.displayName ?? 'Student';
    final now = DateTime.now();
    final date = '${now.day}/${now.month}/${now.year}';

    return Scaffold(
      appBar: pfBar(AppSettings.tr('Certificate', 'الشهادة')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.card(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary, width: 4),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.workspace_premium,
                    color: AppColors.orange, size: 70),
                const SizedBox(height: 8),
                Text(
                  AppSettings.tr('CERTIFICATE OF COMPLETION', 'شهادة إتمام'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 20),
                Text(AppSettings.tr('This certifies that', 'دي شهادة بإن'),
                    style: const TextStyle(color: AppColors.grey)),
                const SizedBox(height: 8),
                Text(name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 26, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(AppSettings.tr('has completed the roadmap', 'خلّص الخريطة دي'),
                    style: const TextStyle(color: AppColors.grey)),
                const SizedBox(height: 8),
                Text(roadmap.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary)),
                const SizedBox(height: 8),
                Text(
                    AppSettings.tr(
                        '${roadmap.totalModules} topics  •  ${roadmap.level}  •  every topic passed with a quiz',
                        '${roadmap.totalModules} موضوع  •  ${roadmap.level}  •  كل موضوع نجح فيه بكويز'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12)),
                const Divider(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${AppSettings.tr('Date', 'التاريخ')}: $date',
                        style: const TextStyle(fontSize: 12)),
                    const Text('PathFinder',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
