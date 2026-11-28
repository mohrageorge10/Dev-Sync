import 'package:devsync/core/utils/devsync_enums.dart';
import 'package:flutter/material.dart';

// Definition of a developer track community room.
class TrackCommunity {
  const TrackCommunity({
    required this.id,
    required this.name,
    required this.shortLabel,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.keywords,
  });

  final String id;
  final String name;
  final String shortLabel;
  final String description;
  final IconData icon;
  final Color accentColor;
  final List<String> keywords;

  static const List<TrackCommunity> all = [
    TrackCommunity(
      id: 'mobile',
      name: 'Mobile Developers',
      shortLabel: 'Mobile',
      description: 'Flutter, Dart, React Native, Swift, Kotlin & mobile architecture',
      icon: Icons.smartphone_rounded,
      accentColor: Color(0xFF2563EB),
      keywords: ['mobile', 'flutter', 'dart', 'ios', 'android', 'swift', 'kotlin', 'react native'],
    ),
    TrackCommunity(
      id: 'web',
      name: 'Web & Frontend',
      shortLabel: 'Web',
      description: 'React, Next.js, Angular, Vue, TypeScript & modern web UI',
      icon: Icons.language_rounded,
      accentColor: Color(0xFF0EA5E9),
      keywords: ['web', 'frontend', 'react', 'next', 'vue', 'angular', 'typescript', 'javascript', 'css'],
    ),
    TrackCommunity(
      id: 'backend',
      name: 'Backend Engineers',
      shortLabel: 'Backend',
      description: 'Node.js, Python, Go, Java, APIs, databases & distributed systems',
      icon: Icons.dns_rounded,
      accentColor: Color(0xFF10B981),
      keywords: ['backend', 'node', 'django', 'spring', 'go', 'dotnet', 'api', 'sql', 'postgres', 'firebase'],
    ),
    TrackCommunity(
      id: 'uiux',
      name: 'UI/UX Designers',
      shortLabel: 'UI/UX',
      description: 'Figma, design systems, prototyping, user research & visual craft',
      icon: Icons.palette_outlined,
      accentColor: Color(0xFFEC4899),
      keywords: ['ui', 'ux', 'uiux', 'design', 'figma', 'prototype', 'behance', 'wireframe'],
    ),
    TrackCommunity(
      id: 'ai',
      name: 'AI & Machine Learning',
      shortLabel: 'AI / ML',
      description: 'LLMs, PyTorch, TensorFlow, computer vision, RAG & AI agents',
      icon: Icons.auto_awesome_rounded,
      accentColor: Color(0xFF8B5CF6),
      keywords: ['ai', 'ml', 'machine learning', 'deep learning', 'llm', 'python', 'pytorch', 'nlp'],
    ),
    TrackCommunity(
      id: 'data',
      name: 'Data Science & Analytics',
      shortLabel: 'Data',
      description: 'Data pipelines, SQL, Power BI, Pandas, analytics & visualization',
      icon: Icons.bar_chart_rounded,
      accentColor: Color(0xFFF59E0B),
      keywords: ['data', 'analytics', 'sql', 'pandas', 'power bi', 'tableau', 'etl', 'bigquery'],
    ),
    TrackCommunity(
      id: 'devops',
      name: 'DevOps & Cloud',
      shortLabel: 'DevOps',
      description: 'Docker, Kubernetes, CI/CD, AWS, GCP, Terraform & Linux',
      icon: Icons.cloud_outlined,
      accentColor: Color(0xFF06B6D4),
      keywords: ['devops', 'cloud', 'docker', 'kubernetes', 'aws', 'gcp', 'ci/cd', 'linux'],
    ),
    TrackCommunity(
      id: 'qa',
      name: 'QA & Testing',
      shortLabel: 'QA',
      description: 'Automation testing, Cypress, Playwright, Selenium & quality engineering',
      icon: Icons.verified_outlined,
      accentColor: Color(0xFF14B8A6),
      keywords: ['qa', 'testing', 'automation', 'cypress', 'selenium', 'playwright', 'bug'],
    ),
  ];

  // Resolve any Firestore track string (enum name or label) to a TrackCommunity.
  static TrackCommunity fromTrackName(String raw) {
    final clean = raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    if (clean.isEmpty) return all.first;
    for (final c in all) {
      if (c.id == clean) return c;
    }
    if (clean.contains('mobile') || clean.contains('flutter') || clean.contains('android') || clean.contains('ios')) {
      return byId('mobile');
    }
    if (clean.contains('ui') || clean.contains('ux') || clean.contains('design')) {
      return byId('uiux');
    }
    if (clean.contains('front') || clean.contains('web')) {
      return byId('web');
    }
    if (clean.contains('back') || clean.contains('server')) {
      return byId('backend');
    }
    if (clean.contains('ai') || clean.contains('ml') || clean.contains('machine')) {
      return byId('ai');
    }
    if (clean.contains('data')) {
      return byId('data');
    }
    if (clean.contains('devops') || clean.contains('cloud')) {
      return byId('devops');
    }
    if (clean.contains('qa') || clean.contains('test')) {
      return byId('qa');
    }
    final parsed = UserTrack.values.where((t) => t.name == clean).firstOrNull;
    if (parsed != null) return byId(parsed.name);
    return all.first;
  }

  static TrackCommunity byId(String id) =>
      all.firstWhere((c) => c.id == id, orElse: () => all.first);

  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        shortLabel.toLowerCase().contains(q) ||
        description.toLowerCase().contains(q) ||
        keywords.any((k) => k.contains(q));
  }
}

// Lightweight member entry for community roster, online status, and @mentions.
class CommunityMember {
  const CommunityMember({
    required this.id,
    required this.name,
    required this.handle,
    required this.track,
    required this.photoUrl,
    required this.isOnline,
  });

  final String id;
  final String name;
  final String handle;
  final String track;
  final String photoUrl;
  final bool isOnline;
}
