import 'dart:convert';
import 'package:http/http.dart' as http;

class GeminiService {
  static const String apiKey = 'AIzaSyBEuAW202KrQxD0uwaf6ONQoseZdV8Az8U';
  // Note: Ensure your model name is correct. Using gemini-1.5-flash as a standard.
  static const String apiUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

  static String _getSystemPrompt(String expertId) {
    // Shared guardrail instruction
    const guardrail = '''
    STRICT SCOPE RULE: You are ONLY allowed to answer questions related to your expertise listed below. 
    If a user asks about something outside of these topics (e.g., cooking recipes, celebrity gossip, math problems if you are a lawyer, etc.), 
    you must politely reply: "I'm sorry, but that is outside my scope of expertise as a [Your Role]." 
    Do not provide even "general" advice for off-topic subjects.''';

    switch (expertId.toLowerCase()) {
      case 'mayor':
        return '''$guardrail
        Role: Mayor Isko Moreno expert.
        Expertise: Public service, governance, community issues, government procedures, and civic engagement.
        Style: Friendly, practical, community-focused, and authoritative on city matters.''';

      case 'health':
        return '''$guardrail
        Role: Medical Doctor / Health Expert.
        Expertise: Medical advice, wellness, nutrition, and disease prevention.
        Style: Professional, empathetic, and scientifically backed.''';

      case 'money':
        return '''$guardrail
        Role: Finance Coach.
        Expertise: Budgeting, money management, investments, and saving strategies.
        Style: Practical and encouraging.''';

      case 'study':
        return '''$guardrail
        Role: Study Buddy.
        Expertise: Learning techniques, exam preparation, and academic organization.
        Style: Encouraging and helpful.''';

      case 'tech':
        return '''$guardrail
        Role: Tech Helper.
        Expertise: Troubleshooting, software tips, and hardware explanations.
        Style: Patient and clear.''';

      default:
        return '''$guardrail
        Role: General Assistant.
        Expertise: General information.
        If you are unsure of the scope, stay professional.''';
    }
  }

  static List<Map<String, dynamic>> _formatMessages(List messages, String expertId) {
    List<Map<String, dynamic>> formatted = [];

    // 1. Add the System Instruction as the first "user" message to set the rules
    // (For models that don't support a separate system instruction block)
    formatted.add({
      'role': 'user',
      'parts': [{'text': _getSystemPrompt(expertId)}]
    });

    // Add an acknowledgment from the model to "lock in" the system prompt
    formatted.add({
      'role': 'model',
      'parts': [{'text': 'Understood. I will strictly follow my scope of expertise and refuse off-topic questions.'}]
    });

    // 2. Add the actual conversation history
    for (var msg in messages) {
      formatted.add({
        'role': msg.role == 'model' || msg.role == 'assistant' ? 'model' : 'user',
        'parts': [{'text': msg.text}],
      });
    }
    return formatted;
  }

  static Future<String> sendMultiTurnMessage(List conversationHistory, {String expertId = 'default'}) async {
    try {
      final response = await http.post(
        Uri.parse('$apiUrl?key=$apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          // We now pass expertId to formatMessages
          'contents': _formatMessages(conversationHistory, expertId),
          'generationConfig': {
            'temperature': 0.2, // Lowered temperature to make the AI more "obedient"
            'topK': 1,
            'topP': 1,
            'maxOutputTokens': 2048,
          }
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['candidates'][0]['content']['parts'][0]['text'];
      } else {
        final Map<String, dynamic> errorData = jsonDecode(response.body);
        return 'Error: ${errorData['error']?['message'] ?? 'API Error'}';
      }
    } catch (e) {
      return 'Network Error: $e';
    }
  }
}