import 'package:flutter/material.dart';

import '../../../ai_service.dart';
import '../../../shared/app_colors.dart';
import '../../../shared/app_settings.dart';
import '../../../shared/widgets/pf_widgets.dart';

// "Ask AI" screen: same idea as ai_assistant_screen from the lecture.
// TextField + ElevatedButton + Card, with _isLoading and setState.
class ExplainPage extends StatefulWidget {
  final String question;

  const ExplainPage({super.key, required this.question});

  @override
  State<ExplainPage> createState() => _ExplainPageState();
}

class _ExplainPageState extends State<ExplainPage> {
  late final TextEditingController _promptController =
      TextEditingController(text: widget.question);
  final AIService _aiService = AIService();
  String _aiResponse = AppSettings.tr('Ask me anything!', 'اسألني أي حاجة!');
  bool _isLoading = false;

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  void _handleAskAI() async {
    if (_promptController.text.trim().isEmpty) return;

    setState(() {
      _isLoading = true; // Show loading spinner
    });

    // Call AIService async method
    final result = await _aiService.askAI(
        '${_promptController.text}\n${AppSettings.languageNote}');

    setState(() {
      _aiResponse = result; // Update screen with response
      _isLoading = false; // Hide loading spinner
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: pfBar(AppSettings.tr('Ask AI', 'اسأل AI')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: _promptController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: AppSettings.tr('Ask about this topic...', 'اسأل عن الموضوع ده...'),
                border: OutlineInputBorder(),
                filled: true,
                fillColor: AppColors.card(context),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: _isLoading ? null : _handleAskAI,
                child: Text(AppSettings.tr('Ask AI', 'اسأل AI')),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : SingleChildScrollView(
                          child: Text(_aiResponse,
                              textDirection: AppSettings.textDirection)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
