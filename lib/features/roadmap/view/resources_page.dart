import 'package:flutter/material.dart';

import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';
import '../data/lesson_model.dart';
import 'lesson_page.dart';

String _tr(String english, String arabic) => AppSettings.tr(english, arabic);

// Resources & Videos of a lesson:
//   - Arabic and English videos from famous channels (most viewed first)
//   - free courses and docs from learning websites (Udemy, W3Schools, MDN...)
// Every link opens real results, so no link is ever broken.
class ResourcesPage extends StatefulWidget {
  final String title;
  final Lesson lesson;
  final VoidCallback onTakeQuiz;

  const ResourcesPage({
    super.key,
    required this.title,
    required this.lesson,
    required this.onTakeQuiz,
  });

  @override
  State<ResourcesPage> createState() => _ResourcesPageState();
}

class _ResourcesPageState extends State<ResourcesPage> {
  String _filter = 'all'; // 'all', 'arabic', 'english' or 'docs'

  @override
  Widget build(BuildContext context) {
    final arabic = widget.lesson.videos.where((v) => v.isArabic).toList();
    final english = widget.lesson.videos.where((v) => !v.isArabic).toList();
    final docs = widget.lesson.docs;
    final total = arabic.length + english.length + docs.length;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            PfHeader(
              title: _tr('Resources & Videos', 'فيديوهات ومراجع'),
              subtitle: widget.title,
              showBack: true,
              trailing: PfPill(text: '$total ${_tr('Items', 'عناصر')}'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _chip('all', '${_tr('All', 'الكل')} ($total)'),
                      _chip('arabic', '🇪🇬 ${_tr('Arabic', 'عربي')} (${arabic.length})'),
                      _chip('english', '🇬🇧 ${_tr('English', 'إنجليزي')} (${english.length})'),
                      _chip('docs', '${_tr('Courses & Docs', 'كورسات ومراجع')} (${docs.length})'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if ((_filter == 'all' || _filter == 'arabic') && arabic.isNotEmpty)
                    _videoCard(_tr('Arabic Videos', 'فيديوهات عربي'), '🇪🇬', arabic),
                  if ((_filter == 'all' || _filter == 'english') && english.isNotEmpty)
                    _videoCard(_tr('English Videos', 'فيديوهات إنجليزي'), '🇬🇧', english),
                  if ((_filter == 'all' || _filter == 'docs') && docs.isNotEmpty)
                    PfCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.school_outlined,
                                  color: AppColors.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                    _tr('Free Courses & Docs',
                                        'كورسات ومراجع مجانية'),
                                    style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold)),
                              ),
                              PfPill(
                                  text: _tr('Free', 'مجاني'),
                                  icon: Icons.verified,
                                  textColor: AppColors.green,
                                  background: AppColors.soft(
                                      context, AppColors.greenLight)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                              _tr('Opens the page of this topic on each website.',
                                  'بيفتحلك صفحة الموضوع ده على كل موقع.'),
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.grey)),
                          for (final doc in docs) ResourceLinkRow(doc: doc),
                        ],
                      ),
                    ),
                  const SizedBox(height: 6),
                  PfButton(
                    text: _tr('Ready? Take the Quiz', 'جاهز؟ حل الكويز'),
                    arrow: true,
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onTakeQuiz();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _videoCard(String title, String flag, List<LessonLink> videos) {
    return PfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.smart_display, color: AppColors.red),
              const SizedBox(width: 8),
              Expanded(
                child: Text('$flag  $title',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
              ),
              const PfPill(
                  text: 'YouTube',
                  textColor: AppColors.red,
                  background: AppColors.redLight),
            ],
          ),
          const SizedBox(height: 4),
          Text(
              _tr('Sorted by the most viewed, from famous channels.',
                  'مترتبة بالأكتر مشاهدة، من قنوات مشهورة.'),
              style: const TextStyle(fontSize: 12, color: AppColors.grey)),
          for (final video in videos) VideoRow(video: video),
        ],
      ),
    );
  }

  Widget _chip(String value, String label) {
    final selected = _filter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(color: selected ? Colors.white : null),
      shape: const StadiumBorder(),
      onSelected: (_) => setState(() => _filter = value),
    );
  }
}
