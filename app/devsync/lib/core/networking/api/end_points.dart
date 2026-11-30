import 'package:flutter_dotenv/flutter_dotenv.dart';

class EndPoint {
  static const String baseUrl = '';
  static const String signIn = 'users/signin';
  static const String signUp = 'users/signup';
}

class ApiKey {
  // Throws if key is missing in .env.
  static String get githubKey => _requireEnv('GITHUB_API_KEY');

  // Web OAuth client ID required by Google Sign-In v7 on Android.
  static String get googleServerClientId {
    final envValue = dotenv.env['GOOGLE_SERVER_CLIENT_ID']?.trim();
    if (envValue != null && envValue.isNotEmpty) return envValue;
    return '103839540112-kptlug4sgvqdck1vuggk78mtslmhskj1.apps.googleusercontent.com';
  }

  // Optional n8n webhook URL for background FCM push notifications.
  static String get n8nPushWebhookUrl =>
      dotenv.env['N8N_PUSH_WEBHOOK_URL']?.trim() ?? '';

  // Optional shared secret header sent to n8n webhooks.
  static String get n8nWebhookSecret =>
      dotenv.env['N8N_WEBHOOK_SECRET']?.trim() ?? '';

  // Optional n8n webhook URL for AI Project Planner.
  static String get n8nProjectPlannerUrl =>
      dotenv.env['N8N_PROJECT_PLANNER_URL']?.trim() ?? '';

  // Optional n8n webhook URL for AI Matching Engine.
  static String get n8nAiMatchUrl =>
      dotenv.env['N8N_AI_MATCH_URL']?.trim() ?? '';

  // Unified n8n webhook URL for AI Assistant (tasks, pitch, bio).
  static String get n8nAiAssistantUrl {
    final direct = dotenv.env['N8N_AI_ASSISTANT_URL']?.trim() ?? '';
    if (direct.isNotEmpty) return direct;
    final base = n8nProjectPlannerUrl.isNotEmpty
        ? n8nProjectPlannerUrl
        : n8nAiMatchUrl;
    if (base.isEmpty) return '';
    try {
      return Uri.parse(base).resolve('/webhook/devsync-ai-assistant').toString();
    } catch (_) {
      return '';
    }
  }

  static String _requireEnv(String name) {
    final value = dotenv.env[name];
    if (value == null || value.trim().isEmpty) {
      throw StateError('Missing "$name" in .env file.');
    }
    return value;
  }

  static const String token = 'token';
  static const String status = 'status';
  static const String errorMsg = 'ErrorMessage';
  static const String email = 'email';
  static const String password = 'password';
  static const String id = 'id';
  static const String msg = 'message';
  static const String name = 'name';
  static const String phone = 'phone';
  static const String confirmPassword = 'confirmPassword';
  static const String location = 'location';
  static const String profilePic = 'profilePic';
}
