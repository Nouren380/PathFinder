import 'package:firebase_ai/firebase_ai.dart';

class AIService {
  // Initialize GenerativeModel instance using FirebaseAI entry point
  final GenerativeModel _model = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-3.5-flash-lite',
  );

  // Method to request AI text response
  Future<String> askAI(String userPrompt) async {
    try {
      final response = await _model.generateContent([
        Content.text(userPrompt),
      ]);
      return response.text ?? 'No response generated.';
    } catch (e) {
      return 'Failed to connect to AI: $e';
    }
  }
}
