import 'package:devsync/core/networking/api/end_points.dart';
import 'package:devsync/core/services/ai/ai_project_plan.dart';
import 'package:devsync/core/utils/devsync_enums.dart';
import 'package:devsync/features/ai_match/data/models/match_model.dart';
import 'package:dio/dio.dart';

// Generated sprint task draft from AI Sprint Task Generator.
class AiTaskDraft {
  const AiTaskDraft({
    required this.title,
    required this.description,
    required this.priority,
    required this.track,
    required this.criteria,
  });

  final String title;
  final String description;
  final String priority;
  final String track;
  final List<String> criteria;

  factory AiTaskDraft.fromJson(Map<String, dynamic> json) {
    final rawCriteria = json['criteria'];
    return AiTaskDraft(
      title: (json['title'] ?? 'Sprint Task').toString().trim(),
      description: (json['description'] ?? '').toString().trim(),
      priority: (json['priority'] ?? 'medium').toString().trim().toLowerCase(),
      track: (json['track'] ?? 'General').toString().trim(),
      criteria: [
        if (rawCriteria is Iterable)
          for (final c in rawCriteria)
            if (c.toString().trim().isNotEmpty) c.toString().trim(),
      ],
    );
  }
}

// Structured summary of unread chat messages.
class AiChatSummary {
  const AiChatSummary({
    required this.summary,
    required this.keyPoints,
    required this.actionItems,
    required this.fromN8n,
  });

  final String summary;
  final List<String> keyPoints;
  final List<String> actionItems;
  final bool fromN8n;
}

// Structured candidate evaluation returned when inviting a developer.
class AiCandidateFit {
  const AiCandidateFit({
    required this.score,
    required this.recommendedRole,
    required this.summary,
    required this.strengths,
    required this.considerations,
    required this.fromN8n,
  });

  final int score;
  final String recommendedRole;
  final String summary;
  final List<String> strengths;
  final List<String> considerations;
  final bool fromN8n;
}

// Client for DevSync n8n AI workflows (Project Planner, AI Matching & AI Assistant).
class N8nAiService {
  N8nAiService({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Map<String, String> _headers() {
    final secret = ApiKey.n8nWebhookSecret;
    return {
      'Content-Type': 'application/json',
      if (secret.isNotEmpty) 'x-webhook-secret': secret,
    };
  }

  // Generate a structured project plan via n8n webhook with smart local fallback.
  Future<AiProjectPlan> generateProjectPlan({
    required String idea,
    required UserTrack ownerTrack,
  }) async {
    final cleanIdea = idea.trim();
    final url = ApiKey.n8nProjectPlannerUrl;

    if (url.isNotEmpty) {
      try {
        final res = await _dio.post<dynamic>(
          url,
          data: {
            'idea': cleanIdea,
            'ownerTrack': ownerTrack.name,
            'ownerTrackLabel': ownerTrack.name,
          },
          options: Options(
            sendTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 25),
            headers: _headers(),
          ),
        );
        final body = _unwrapMap(res.data);
        if (body != null && (body['title'] ?? '').toString().trim().isNotEmpty) {
          return AiProjectPlan.fromJson(body, fromN8n: true);
        }
      } catch (_) {}
    }

    return _fallbackProjectPlan(cleanIdea, ownerTrack);
  }

  // Score and explain open projects for a developer via n8n AI Matching webhook.
  Future<List<MatchModel>?> generateAiMatches({
    required Map<String, dynamic> developerProfile,
    required List<Map<String, dynamic>> openProjects,
  }) async {
    final url = ApiKey.n8nAiMatchUrl;
    if (url.isEmpty || openProjects.isEmpty) return null;

    try {
      final res = await _dio.post<dynamic>(
        url,
        data: {
          'developer': developerProfile,
          'projects': openProjects,
        },
        options: Options(
          sendTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 30),
          headers: _headers(),
        ),
      );
      final list = _unwrapList(res.data, 'matches');
      if (list == null || list.isEmpty) return null;

      final byId = {
        for (final p in openProjects) (p['id'] ?? '').toString(): p,
      };
      final parsed = <MatchModel>[];
      for (final raw in list) {
        if (raw is! Map) continue;
        final m = Map<String, dynamic>.from(raw);
        final pid = (m['projectId'] ?? m['id'] ?? '').toString().trim();
        final proj = byId[pid];
        if (pid.isEmpty || proj == null) continue;

        final score = ((m['score'] as num?)?.toInt() ?? 70).clamp(0, 100);
        final matched = _stringList(m['matchedSkills']);
        final missing = _stringList(m['missingSkills']);
        final complementary = _stringList(m['complementarySkills']);
        final learnPoints = _stringList(m['learnPoints']);
        final rawTips = m['learningTips'];
        final tips = <LearningTip>[
          if (rawTips is Iterable)
            for (final t in rawTips)
              if (LearningTip.fromDynamic(t) != null)
                LearningTip.fromDynamic(t)!,
        ];
        final rawDetails = m['skillDetails'];
        final skillDetails = <SkillDetail>[
          if (rawDetails is Iterable)
            for (final d in rawDetails)
              if (SkillDetail.fromDynamic(d) != null)
                SkillDetail.fromDynamic(d)!,
        ];
        final rawHighlights = m['highlights'];
        final highlights = <MatchHighlight>[
          if (rawHighlights is Iterable)
            for (final h in rawHighlights)
              if (MatchHighlight.fromDynamic(h) != null)
                MatchHighlight.fromDynamic(h)!,
        ];

        parsed.add(
          MatchModel(
            projectId: pid,
            projectTitle: (proj['title'] ?? 'Project').toString(),
            projectDescription: (proj['description'] ?? '').toString(),
            score: score,
            purpose: (proj['purpose'] ?? '').toString().contains('real')
                ? ProjectPurpose.real
                : ProjectPurpose.learning,
            leadMaintainer: (proj['ownerName'] ?? 'Project Lead').toString(),
            sprintLabel: (m['sprintLabel'] ?? '').toString(),
            matchedSkills: matched,
            missingSkills: missing,
            complementarySkills: complementary,
            learnPoints: learnPoints,
            skillDetails: skillDetails,
            highlights: highlights,
            learningTips: tips,
            matchedTrack: (m['matchedTrack'] ?? '').toString(),
            explanation: (m['explanation'] ?? '').toString(),
            source: MatchSource.llm,
            createdAt: DateTime.now(),
          ),
        );
      }
      parsed.sort((a, b) => b.score.compareTo(a.score));
      return parsed.isEmpty ? null : parsed;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic>? _unwrapMap(dynamic data) {
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is List && data.isNotEmpty && data.first is Map) {
      return Map<String, dynamic>.from(data.first as Map);
    }
    return null;
  }

  List<dynamic>? _unwrapList(dynamic data, String key) {
    if (data is List) return data;
    if (data is Map) {
      final inner = data[key] ?? data['data'] ?? data['items'];
      if (inner is List) return inner;
    }
    return null;
  }

  List<String> _stringList(dynamic raw) {
    if (raw is! Iterable) return const [];
    return [
      for (final x in raw)
        if (x.toString().trim().isNotEmpty) x.toString().trim(),
    ];
  }

  // Deterministic smart fallback when n8n webhook URL is not configured yet.
  AiProjectPlan _fallbackProjectPlan(String idea, UserTrack ownerTrack) {
    final lower = idea.toLowerCase();
    final title = _suggestSmartTitle(lower);

    final tracks = <AiTrackSuggestion>[];
    void addTrack(UserTrack t, List<String> skills) {
      if (t == ownerTrack || tracks.any((e) => e.trackId == t.name)) return;
      tracks.add(AiTrackSuggestion(trackId: t.name, people: 1, skills: skills));
    }

    if (lower.contains('ai') || lower.contains('ml') || lower.contains('chat') || lower.contains('smart')) {
      addTrack(UserTrack.ai, ['Python', 'LLMs', 'Prompt Engineering']);
    }
    if (lower.contains('mobile') || lower.contains('app') || lower.contains('flutter')) {
      addTrack(UserTrack.mobile, ['Flutter', 'Dart', 'Firebase']);
    }
    if (lower.contains('web') || lower.contains('dashboard') || lower.contains('portal')) {
      addTrack(UserTrack.web, ['React', 'TypeScript', 'Tailwind']);
    }
    addTrack(UserTrack.backend, ['Node.js', 'REST APIs', 'PostgreSQL']);
    addTrack(UserTrack.uiux, ['Figma', 'Design Systems', 'Prototyping']);

    return AiProjectPlan(
      title: title,
      description:
          'Collaborative build focused on $idea. Designed with clean architecture, real-time sync, and clear team milestones.',
      purpose: ProjectPurpose.real,
      difficulty: ProjectDifficulty.intermediate,
      estimatedDays: 45,
      tracks: tracks.take(3).toList(),
      starterTasks: const [
        'Finalize wireframes & component design system',
        'Set up repository, database schema & auth flow',
        'Build core user journey and API integrations',
        'End-to-end testing and production polish',
      ],
      fromN8n: false,
    );
  }

  String _suggestSmartTitle(String lower) {
    if (lower.contains('to do') || lower.contains('todo') || lower.contains('task')) {
      return 'TaskFlow — Smart To-Do App';
    }
    if (lower.contains('fitness') || lower.contains('workout') || lower.contains('health')) {
      return 'FitPulse — Health & Workout Tracker';
    }
    if (lower.contains('study') || lower.contains('learn') || lower.contains('course')) {
      return 'StudySync — Collaborative Learning Hub';
    }
    if (lower.contains('shop') || lower.contains('store') || lower.contains('commerce')) {
      return 'ShopWave — Modern Commerce Platform';
    }
    if (lower.contains('chat') || lower.contains('social') || lower.contains('community')) {
      return 'PulseChat — Real-Time Community App';
    }
    if (lower.contains('ai') || lower.contains('bot') || lower.contains('assistant')) {
      return 'NovaAI — Intelligent Assistant';
    }
    return 'SyncBuild — Smart App Platform';
  }

  // Generate 4-5 actionable sprint tasks for a team via n8n Gemini with smart fallback.
  Future<({List<AiTaskDraft> tasks, bool fromN8n})> generateSprintTasks({
    required String teamName,
    required String projectDescription,
    required List<String> tracks,
  }) async {
    final url = ApiKey.n8nAiAssistantUrl;
    if (url.isNotEmpty) {
      try {
        final res = await _dio.post<dynamic>(
          url,
          data: {
            'mode': 'tasks',
            'teamName': teamName,
            'projectDescription': projectDescription,
            'tracks': tracks,
          },
          options: Options(
            sendTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 25),
            headers: _headers(),
          ),
        );
        final list = _unwrapList(res.data, 'tasks');
        if (list != null && list.isNotEmpty) {
          final parsed = [
            for (final raw in list)
              if (raw is Map)
                AiTaskDraft.fromJson(Map<String, dynamic>.from(raw)),
          ];
          if (parsed.isNotEmpty) return (tasks: parsed, fromN8n: true);
        }
      } catch (_) {}
    }

    final primaryTrack = tracks.isNotEmpty ? tracks.first : 'General';
    return (
      tasks: [
        AiTaskDraft(
          title: 'Define core screens & user flow for $teamName',
          description: 'Align on key user journeys and component layout before implementation.',
          priority: 'high',
          track: primaryTrack,
          criteria: const ['Wireframes reviewed by team', 'Shared tokens confirmed'],
        ),
        AiTaskDraft(
          title: 'Set up data models & API integration',
          description: 'Create clean repository contracts and wire live state management.',
          priority: 'high',
          track: tracks.length > 1 ? tracks[1] : primaryTrack,
          criteria: const ['Models documented', 'Error & loading states handled'],
        ),
        AiTaskDraft(
          title: 'Implement core feature module & tests',
          description: 'Build the main interactive workflow and verify edge cases.',
          priority: 'medium',
          track: primaryTrack,
          criteria: const ['Happy path passes', 'PR reviewed and merged'],
        ),
      ],
      fromN8n: false,
    );
  }

  // Write a tailored join-request pitch for a project via n8n Gemini with fallback.
  Future<String> generateApplicationPitch({
    required Map<String, dynamic> developer,
    required Map<String, dynamic> project,
  }) async {
    final url = ApiKey.n8nAiAssistantUrl;
    if (url.isNotEmpty) {
      try {
        final res = await _dio.post<dynamic>(
          url,
          data: {'mode': 'pitch', 'developer': developer, 'project': project},
          options: Options(
            sendTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 20),
            headers: _headers(),
          ),
        );
        final body = _unwrapMap(res.data);
        final pitch = (body?['pitch'] ?? '').toString().trim();
        if (pitch.isNotEmpty) return pitch;
      } catch (_) {}
    }

    final title = (project['title'] ?? 'this project').toString();
    final track = (developer['track'] ?? 'developer').toString();
    final skills = _stringList(developer['skills']).take(3).join(', ');
    return 'Hi! I\'d love to join $title as a $track contributor${skills.isNotEmpty ? ' bringing hands-on experience in $skills' : ''}. Excited to collaborate and ship high-quality features with the team!';
  }

  // Polish a developer's short profile bio via n8n Gemini with fallback.
  Future<String> enhanceProfileBio({
    required Map<String, dynamic> profile,
  }) async {
    final url = ApiKey.n8nAiAssistantUrl;
    if (url.isNotEmpty) {
      try {
        final res = await _dio.post<dynamic>(
          url,
          data: {'mode': 'bio', 'profile': profile},
          options: Options(
            sendTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 20),
            headers: _headers(),
          ),
        );
        final body = _unwrapMap(res.data);
        final bio = (body?['bio'] ?? '').toString().trim();
        if (bio.isNotEmpty) return bio;
      } catch (_) {}
    }

    final track = (profile['track'] ?? 'Software').toString();
    final level = (profile['level'] ?? '').toString();
    final skills = _stringList(profile['skills']).take(4).join(', ');
    return '${level.isNotEmpty ? '$level ' : ''}$track builder passionate about shipping clean, user-centered products${skills.isNotEmpty ? ' with $skills' : ''}. Always excited to collaborate on impactful team builds.';
  }

  // Summarize unread chat messages via n8n Gemini with smart fallback.
  Future<AiChatSummary> summarizeUnreadMessages({
    required String roomName,
    required List<Map<String, String>> messages,
  }) async {
    final url = ApiKey.n8nAiAssistantUrl;
    if (url.isNotEmpty && messages.isNotEmpty) {
      try {
        final res = await _dio.post<dynamic>(
          url,
          data: {
            'mode': 'summary',
            'roomName': roomName,
            'messages': messages.take(40).toList(),
          },
          options: Options(
            sendTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 25),
            headers: _headers(),
          ),
        );
        final body = _unwrapMap(res.data);
        final summary = (body?['summary'] ?? '').toString().trim();
        if (summary.isNotEmpty) {
          return AiChatSummary(
            summary: summary,
            keyPoints: _stringList(body?['keyPoints']),
            actionItems: _stringList(body?['actionItems']),
            fromN8n: true,
          );
        }
      } catch (_) {}
    }

    final senders = {
      for (final m in messages)
        if ((m['sender'] ?? '').trim().isNotEmpty) m['sender']!.trim(),
    }.toList();
    return AiChatSummary(
      summary:
          '${messages.length} unread messages in $roomName from ${senders.take(3).join(', ')}.',
      keyPoints: [
        for (final m in messages.reversed.take(3))
          '${m['sender'] ?? 'Member'}: ${m['text'] ?? ''}',
      ],
      actionItems: const [],
      fromN8n: false,
    );
  }

  // Analyze how well a developer fits an owned project when inviting them.
  Future<AiCandidateFit> analyzeCandidateFit({
    required Map<String, dynamic> developer,
    required Map<String, dynamic> project,
  }) async {
    final url = ApiKey.n8nAiAssistantUrl;
    if (url.isNotEmpty) {
      try {
        final res = await _dio.post<dynamic>(
          url,
          data: {
            'mode': 'candidate_fit',
            'developer': developer,
            'project': project,
          },
          options: Options(
            sendTimeout: const Duration(seconds: 18),
            receiveTimeout: const Duration(seconds: 25),
            headers: _headers(),
          ),
        );
        final body = _unwrapMap(res.data);
        final summary = (body?['summary'] ?? '').toString().trim();
        if (summary.isNotEmpty) {
          return AiCandidateFit(
            score: ((body?['score'] as num?)?.toInt() ?? 80).clamp(0, 100),
            recommendedRole:
                (body?['recommendedRole'] ?? developer['role'] ?? 'Contributor')
                    .toString()
                    .trim(),
            summary: summary,
            strengths: _stringList(body?['strengths']),
            considerations: _stringList(body?['considerations']),
            fromN8n: true,
          );
        }
      } catch (_) {}
    }

    final devSkills = _stringList(developer['skills']);
    final projTags = _stringList(project['tags']);
    final matched = devSkills
        .where(
          (s) => projTags.any((t) => t.toLowerCase() == s.toLowerCase()),
        )
        .toList();
    final ratio = projTags.isEmpty ? 0.65 : matched.length / projTags.length;
    final score = (58 + (ratio * 37)).round().clamp(55, 96);
    final role = (developer['role'] ?? 'Contributor').toString();

    return AiCandidateFit(
      score: score,
      recommendedRole: role,
      summary:
          '${developer['name'] ?? 'This developer'} is a $score% fit for ${project['title'] ?? 'this project'} in the $role slot${matched.isNotEmpty ? ' with direct overlap in ${matched.take(3).join(', ')}' : ''}.',
      strengths: [
        if (matched.isNotEmpty) 'Matches core stack: ${matched.take(3).join(', ')}',
        'Experience level: ${developer['level'] ?? 'Intermediate'}',
      ],
      considerations: const [],
      fromN8n: false,
    );
  }
}
