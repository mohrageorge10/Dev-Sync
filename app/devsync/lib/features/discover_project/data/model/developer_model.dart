import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:devsync/core/services/firebase/firebase_constants.dart';
import 'package:devsync/core/services/firebase/presence_service.dart';
import 'package:devsync/core/utils/devsync_enums.dart';
import 'package:devsync/features/create_project/data/model/enums.dart';
import 'package:devsync/features/discover_project/data/model/filter_matching.dart';
import 'package:devsync/features/discover_project/data/model/filter_state.dart';
import 'package:devsync/features/discover_project/data/model/portfolio_data.dart';
import 'package:devsync/features/discover_project/data/model/project_model.dart';
import 'package:devsync/features/profile/data/model/behance_profile.dart';
import 'package:devsync/features/profile/data/model/detected_skill.dart';
import 'package:flutter/material.dart';

// Connected social account link item.
class SocialLinkItem {
  const SocialLinkItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.url,
    this.isConnected = false,
    this.trailingIcon = Icons.open_in_new_rounded,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String url;
  final bool isConnected;
  final IconData trailingIcon;
}

// Single factor explaining part of a developer compatibility score.
class MatchReasonItem {
  const MatchReasonItem({
    required this.title,
    required this.detail,
    required this.score,
    required this.maxScore,
  });

  final String title;
  final String detail;
  final int score;
  final int maxScore;
}

// Discoverable developer model mapped from Firestore users collection.
class DeveloperModel {
  const DeveloperModel({
    required this.id,
    required this.name,
    this.publicId,
    this.imageUrl,
    this.hasGithub = false,
    this.isPro = false,
    required this.role,
    required this.level,
    required this.skills,
    required this.bio,
    this.matchPercent = 90,
    this.matchReasons = const [],
    this.repositoriesCount = '14',
    this.commitsCount = '380',
    this.projectsCount = '4',
    this.githubUrl,
    this.portfolioUrl,
    this.linkedinUrl,
    this.cvUrl,
    this.cvFileName,
    this.isOnline = false,
    this.lastSeen,
    this.openToCollaborate = true,
    this.allowDirectMessages = true,
    this.country = '',
    this.nativeLanguage = '',
    this.githubAnalysis,
    this.behanceProfile,
    this.projects = const [],
  });

  // Parse from Firestore user document and compute real compatibility against currentUser.
  factory DeveloperModel.fromFirestore(
    Map<String, dynamic> map, {
    Map<String, dynamic>? currentUser,
  }) {
    final id = (map[FirebaseConstants.fieldUid] ?? map['id'] ?? '').toString();
    final rawTrack = (map[FirebaseConstants.fieldTrack] ?? '').toString().trim();
    final roleLabel = _resolveTrackLabel(rawTrack);

    final rawLevel =
        (map[FirebaseConstants.fieldLevel] ?? 'intermediate').toString().trim();
    final level = UserLevel.values.firstWhere(
      (l) =>
          l.name.toLowerCase() == rawLevel.toLowerCase() ||
          l.label.toLowerCase() == rawLevel.toLowerCase(),
      orElse: () => UserLevel.intermediate,
    );

    final rawSkills = map[FirebaseConstants.fieldSkills];
    final skills = <String>[
      if (rawSkills is Iterable)
        for (final s in rawSkills)
          if (s.toString().trim().isNotEmpty) s.toString().trim(),
    ];

    final photo = map[FirebaseConstants.fieldPhotoUrl]?.toString().trim();
    final bio = (map[FirebaseConstants.fieldBio] ?? '').toString().trim();
    final rawUsername = map['username']?.toString().trim();
    final rawPublicId = map[FirebaseConstants.fieldPublicId]?.toString().trim();
    final handle = (rawUsername != null && rawUsername.isNotEmpty)
        ? rawUsername
        : rawPublicId;
    final hasGithub = map[FirebaseConstants.fieldGithubConnected] == true;
    final ghUser = map[FirebaseConstants.fieldGithubUsername]?.toString().trim();
    final rawGithubUrl = map['githubUrl']?.toString().trim();
    String? githubUrl;
    if (rawGithubUrl != null && rawGithubUrl.isNotEmpty) {
      githubUrl = rawGithubUrl;
    } else if (ghUser != null && ghUser.isNotEmpty) {
      githubUrl = 'https://github.com/${ghUser.replaceAll('@', '')}';
    } else if (hasGithub && handle != null && handle.isNotEmpty) {
      githubUrl = 'https://github.com/${handle.replaceAll('@', '')}';
    }

    final rawCv = map[FirebaseConstants.fieldCvUrl]?.toString().trim();
    final rawCvName = map[FirebaseConstants.fieldCvFileName]?.toString().trim();
    final rawPortfolio = map[FirebaseConstants.fieldPortfolioUrl]
        ?.toString()
        .trim();
    final rawLinkedin = map[FirebaseConstants.fieldLinkedinUrl]
        ?.toString()
        .trim();
    final rawLastSeen = map[FirebaseConstants.fieldLastSeen];
    DateTime? lastSeen;
    if (rawLastSeen is Timestamp) {
      lastSeen = rawLastSeen.toDate();
    } else if (rawLastSeen is String) {
      lastSeen = DateTime.tryParse(rawLastSeen);
    }
    final rawSettings = map['settings'];
    final settingsMap =
        rawSettings is Map ? Map<String, dynamic>.from(rawSettings) : null;
    final showOnline = settingsMap?['showOnlineStatus'] != false;
    final openToCollaborate = settingsMap?['openToCollaborate'] != false;
    final allowDirectMessages = settingsMap?['allowDirectMessages'] != false;
    final isOnline =
        showOnline &&
        PresenceService.isRecentlyOnline(
          map[FirebaseConstants.fieldIsOnline] == true,
          lastSeen,
        );

    final rawGhStats = map['githubStats'] is Map
        ? Map<String, dynamic>.from(map['githubStats'] as Map)
        : const <String, dynamic>{};
    final ghAnalysis = rawGhStats.isNotEmpty
        ? GithubAnalysis.fromFirestoreMap(rawGhStats)
        : null;
    final rawBehance = map['behanceProfile'] is Map
        ? Map<String, dynamic>.from(map['behanceProfile'] as Map)
        : const <String, dynamic>{};
    final parsedBehance = rawBehance.isNotEmpty
        ? BehanceProfile.fromFirestoreMap(rawBehance)
        : null;
    final behance =
        (parsedBehance != null && parsedBehance.username.isNotEmpty)
        ? parsedBehance
        : null;
    final country = (map['country'] ?? '').toString().trim();
    final nativeLanguage = (map['nativeLanguage'] ?? '').toString().trim();

    final compatibility = _computeCompatibility(
      devTrack: roleLabel,
      devLevel: level,
      devSkills: skills,
      devCountry: country,
      devLanguage: nativeLanguage,
      devHasPortfolio: hasGithub || behance != null,
      devHasBio: bio.isNotEmpty,
      devOpenToCollaborate: openToCollaborate,
      currentUser: currentUser,
    );
    final matchPercent = compatibility.score;
    final matchReasons = compatibility.reasons;
    final realRepos = ghAnalysis?.repos ?? 0;
    final realCommits = ghAnalysis?.commits ?? 0;
    final realPrs = ghAnalysis?.prsMerged ?? 0;

    final rawSub = map['subscription'];
    final isPro =
        map['isPro'] == true ||
        (rawSub is Map &&
            (rawSub['plan'] ?? '').toString().toLowerCase() == 'pro');

    return DeveloperModel(
      id: id,
      name: (map[FirebaseConstants.fieldName] ?? 'Developer').toString(),
      publicId: handle,
      imageUrl: (photo != null && photo.isNotEmpty) ? photo : null,
      hasGithub: hasGithub,
      isPro: isPro,
      role: roleLabel,
      level: level.label,
      skills: skills,
      bio: bio,
      matchPercent: matchPercent,
      matchReasons: matchReasons,
      repositoriesCount: '$realRepos',
      commitsCount: '$realCommits',
      projectsCount: '$realPrs',
      githubAnalysis: ghAnalysis,
      behanceProfile: behance,
      githubUrl: githubUrl,
      portfolioUrl: (rawPortfolio != null && rawPortfolio.isNotEmpty)
          ? rawPortfolio
          : null,
      linkedinUrl: (rawLinkedin != null && rawLinkedin.isNotEmpty)
          ? rawLinkedin
          : null,
      cvUrl: (rawCv != null && rawCv.isNotEmpty) ? rawCv : null,
      cvFileName: (rawCvName != null && rawCvName.isNotEmpty)
          ? rawCvName
          : null,
      isOnline: isOnline,
      lastSeen: lastSeen,
      openToCollaborate: openToCollaborate,
      allowDirectMessages: allowDirectMessages,
      country: (map['country'] ?? '').toString().trim(),
      nativeLanguage: (map['nativeLanguage'] ?? '').toString().trim(),
    );
  }

  // Resolve track label from either enum key (e.g. "uiUx") or display label (e.g. "UI/UX").
  static String _resolveTrackLabel(String raw) {
    if (raw.isEmpty) return 'Developer';
    final lower = raw.toLowerCase();
    for (final t in UserTrack.values) {
      if (t.name.toLowerCase() == lower || t.label.toLowerCase() == lower) {
        return t.label;
      }
    }
    return raw;
  }

  final String id;
  final String name;
  final String? publicId;
  final String? imageUrl;
  final bool hasGithub;
  final bool isPro;
  final String role;
  final String country;
  final String nativeLanguage;
  final String level;
  final List<String> skills;
  final String bio;
  final int matchPercent;
  final List<MatchReasonItem> matchReasons;
  final String repositoriesCount;
  final String commitsCount;
  final String projectsCount;
  final String? githubUrl;
  final String? portfolioUrl;
  final String? linkedinUrl;
  final String? cvUrl;
  final String? cvFileName;
  final bool openToCollaborate;
  final bool allowDirectMessages;
  final bool isOnline;
  final DateTime? lastSeen;
  final GithubAnalysis? githubAnalysis;
  final BehanceProfile? behanceProfile;
  final List<PortfolioProjectData> projects;

  bool get hasCv => cvUrl != null && cvUrl!.trim().isNotEmpty;
  String get presenceLabel => PresenceService.formatPresence(isOnline, lastSeen);

  // Normalized @handle for display.
  String get handle {
    final raw = (publicId != null && publicId!.trim().isNotEmpty)
        ? publicId!.trim()
        : name.toLowerCase().replaceAll(' ', '');
    return raw.startsWith('@') ? raw : '@$raw';
  }

  // Raw username without '@'.
  String get username => handle.replaceAll('@', '');

  // Role and level subtitle.
  String get subtitle => '$role • $level';

  // Categorized technical and collaboration skills for profile view.
  Map<String, List<String>> get skillCategories {
    const knownLanguages = {
      'dart',
      'kotlin',
      'swift',
      'python',
      'go',
      'javascript',
      'typescript',
      'java',
      'c++',
      'rust',
      'sql',
    };
    final langs = <String>[];
    final tools = <String>[];

    for (final s in skills) {
      if (knownLanguages.contains(s.toLowerCase())) {
        langs.add(s);
      } else {
        tools.add(s);
      }
    }

    final archLabel = role.length <= 16
        ? '$role Architecture'
        : 'System Architecture';

    return {
      if (langs.isNotEmpty) 'LANGUAGES': langs,
      'FRAMEWORKS & TOOLS': tools.isNotEmpty ? tools : skills,
      'LEADERSHIP & COLLABORATION': [
        archLabel,
        'Agile Sprints',
        if (level.toLowerCase() == 'advanced') 'Team Mentorship',
        'Code Reviews',
      ],
    };
  }

  // Only real social links actually added by the developer (no fabricated URLs).
  List<SocialLinkItem> get socialLinks {
    return [
      if (githubUrl != null && githubUrl!.trim().isNotEmpty)
        SocialLinkItem(
          icon: Icons.code_rounded,
          title: 'GitHub',
          subtitle: githubUrl!.trim(),
          url: githubUrl!.trim(),
          isConnected: hasGithub,
        ),
      if (behanceProfile != null && behanceProfile!.username.isNotEmpty)
        SocialLinkItem(
          icon: Icons.palette_outlined,
          title: 'Behance',
          subtitle: behanceProfile!.profileUrl,
          url: behanceProfile!.profileUrl,
          isConnected: true,
        ),
      if (portfolioUrl != null && portfolioUrl!.trim().isNotEmpty)
        SocialLinkItem(
          icon: Icons.language_rounded,
          title: 'Portfolio',
          subtitle: portfolioUrl!.trim(),
          url: portfolioUrl!.trim(),
          isConnected: true,
          trailingIcon: Icons.north_east_rounded,
        ),
      if (linkedinUrl != null && linkedinUrl!.trim().isNotEmpty)
        SocialLinkItem(
          icon: Icons.work_outline_rounded,
          title: 'LinkedIn',
          subtitle: linkedinUrl!.trim(),
          url: linkedinUrl!.trim(),
          isConnected: true,
          trailingIcon: Icons.north_east_rounded,
        ),
    ];
  }

  // Real portfolio projects attached to this developer (no fabricated fallbacks).
  List<PortfolioProjectData> portfolioFor(List<ProjectModel> allProjects) =>
      projects;

  // Match against active filters.
  bool matches(FilterState f) =>
      matchesAny(f.skills, skills) &&
      textContainsAny(f.tracks, [role]) &&
      matchesAny(f.difficulty, [level]);

  // Match against search query.
  bool matchesQuery(String query) =>
      containsQuery(query, [name, role, bio, ?publicId, ...skills]);

  // Match against a single tech stack chip (used in guest mode).
  bool matchesSkillChip(String selectedSkill) {
    if (selectedSkill == 'All Stacks') return true;
    final wanted = selectedSkill.toLowerCase().split(' ').first;
    return skills.any((s) => s.toLowerCase().contains(wanted)) ||
        role.toLowerCase().contains(wanted);
  }

  // Real developer-to-developer collaboration compatibility score (35..98) and breakdown.
  static ({int score, List<MatchReasonItem> reasons}) _computeCompatibility({
    required String devTrack,
    required UserLevel devLevel,
    required List<String> devSkills,
    required String devCountry,
    required String devLanguage,
    required bool devHasPortfolio,
    required bool devHasBio,
    required bool devOpenToCollaborate,
    Map<String, dynamic>? currentUser,
  }) {
    if (currentUser == null) {
      var guestScore = 62;
      final skillPts = (devSkills.length * 4).clamp(0, 16);
      guestScore += skillPts;
      if (devHasPortfolio) guestScore += 6;
      if (devHasBio) guestScore += 4;
      if (devOpenToCollaborate) guestScore += 4;
      return (
        score: guestScore.clamp(60, 92),
        reasons: [
          MatchReasonItem(
            title: 'Profile Skills',
            detail: devSkills.isNotEmpty
                ? 'Lists ${devSkills.length} skills (${devSkills.take(3).join(', ')})'
                : 'Skills not listed yet',
            score: skillPts,
            maxScore: 16,
          ),
          MatchReasonItem(
            title: 'Collaboration Readiness',
            detail: devOpenToCollaborate
                ? 'Open to collaborate on new projects'
                : 'Currently busy with projects',
            score: (devHasPortfolio ? 6 : 0) +
                (devHasBio ? 4 : 0) +
                (devOpenToCollaborate ? 4 : 0),
            maxScore: 14,
          ),
        ],
      );
    }

    final myTrack = _resolveTrackLabel(
      (currentUser[FirebaseConstants.fieldTrack] ?? '').toString().trim(),
    );
    final myRawLevel =
        (currentUser[FirebaseConstants.fieldLevel] ?? 'intermediate')
            .toString()
            .trim();
    final myLevel = UserLevel.values.firstWhere(
      (l) =>
          l.name.toLowerCase() == myRawLevel.toLowerCase() ||
          l.label.toLowerCase() == myRawLevel.toLowerCase(),
      orElse: () => UserLevel.intermediate,
    );
    final myRawSkills = currentUser[FirebaseConstants.fieldSkills];
    final mySkills = <String>{
      if (myRawSkills is Iterable)
        for (final s in myRawSkills)
          if (s.toString().trim().isNotEmpty) s.toString().trim().toLowerCase(),
    };
    final myCountry = (currentUser['country'] ?? '').toString().trim();
    final myLanguage = (currentUser['nativeLanguage'] ?? '').toString().trim();

    final reasons = <MatchReasonItem>[];
    var score = 0;

    // 1. Track synergy (up to 35 pts).
    final devKey = _normKey(devTrack);
    final myKey = _normKey(myTrack);
    final int trackPts;
    final String trackDetail;
    if (devKey.isNotEmpty && myKey.isNotEmpty) {
      if (_areComplementaryTracks(myKey, devKey)) {
        trackPts = 34;
        trackDetail = 'Complementary tracks: your $myTrack pairs great with $devTrack';
      } else if (myKey != devKey) {
        trackPts = 26;
        trackDetail = 'Cross-functional mix ($myTrack + $devTrack)';
      } else {
        trackPts = 22;
        trackDetail = 'Same track ($devTrack) — great for pairing & code reviews';
      }
    } else {
      trackPts = 24;
      trackDetail = 'Track: $devTrack';
    }
    score += trackPts;
    reasons.add(
      MatchReasonItem(
        title: 'Track Synergy',
        detail: trackDetail,
        score: trackPts,
        maxScore: 35,
      ),
    );

    // 2. Shared stack / skill synergy (up to 25 pts).
    final devSkillLowerMap = {for (final s in devSkills) s.toLowerCase(): s};
    final int skillPts;
    final String skillDetail;
    if (mySkills.isNotEmpty && devSkillLowerMap.isNotEmpty) {
      final sharedKeys = mySkills.intersection(devSkillLowerMap.keys.toSet());
      final sharedLabels = sharedKeys.map((k) => devSkillLowerMap[k]!).toList();
      final base = (sharedLabels.length * 7).clamp(0, 21);
      final depthBonus = devSkills.length >= 3 ? 4 : 0;
      skillPts = base + depthBonus;
      skillDetail = sharedLabels.isNotEmpty
          ? 'Shared skills: ${sharedLabels.take(3).join(', ')}'
          : 'Adds complementary skills (${devSkills.take(3).join(', ')})';
    } else {
      skillPts = (devSkills.length * 3).clamp(4, 14);
      skillDetail = devSkills.isNotEmpty
          ? 'Skilled in ${devSkills.take(3).join(', ')}'
          : 'No skills listed yet';
    }
    score += skillPts;
    reasons.add(
      MatchReasonItem(
        title: 'Skills & Stack',
        detail: skillDetail,
        score: skillPts,
        maxScore: 25,
      ),
    );

    // 3. Experience level proximity (up to 15 pts).
    final levelDiff = (devLevel.index - myLevel.index).abs();
    final levelPts = switch (levelDiff) {
      0 => 15,
      1 => 11,
      _ => 7,
    };
    final levelDetail = switch (levelDiff) {
      0 => 'Same experience level (${devLevel.label})',
      1 => 'Close experience levels (${myLevel.label} & ${devLevel.label})',
      _ => '${devLevel.label} level (great for mentorship)',
    };
    score += levelPts;
    reasons.add(
      MatchReasonItem(
        title: 'Experience Level',
        detail: levelDetail,
        score: levelPts,
        maxScore: 15,
      ),
    );

    // 4. Language & country alignment (up to 15 pts).
    final myLangLower = myLanguage.toLowerCase();
    final devLangLower = devLanguage.toLowerCase();
    final myCountryLower = myCountry.toLowerCase();
    final devCountryLower = devCountry.toLowerCase();
    final commParts = <String>[];
    var commPts = 0;

    if (myLangLower.isNotEmpty && devLangLower.isNotEmpty) {
      if (myLangLower == devLangLower) {
        commPts += 9;
        commParts.add('Same language ($devLanguage)');
      } else {
        commPts += 4;
        commParts.add('Language: $devLanguage');
      }
    } else {
      commPts += 5;
      if (devLanguage.isNotEmpty) commParts.add('Speaks $devLanguage');
    }

    if (myCountryLower.isNotEmpty && devCountryLower.isNotEmpty) {
      if (myCountryLower == devCountryLower) {
        commPts += 6;
        commParts.add('Same country ($devCountry)');
      } else {
        commPts += 2;
        commParts.add('Based in $devCountry');
      }
    } else {
      commPts += 3;
      if (devCountry.isNotEmpty) commParts.add('Based in $devCountry');
    }

    score += commPts;
    reasons.add(
      MatchReasonItem(
        title: 'Language & Location',
        detail: commParts.isNotEmpty
            ? commParts.join(' • ')
            : 'Add country & language in profile for better matching',
        score: commPts,
        maxScore: 15,
      ),
    );

    // 5. Collaboration readiness & profile strength (up to 10 pts).
    var readyPts = 0;
    final readyParts = <String>[];
    if (devOpenToCollaborate) {
      readyPts += 4;
      readyParts.add('Open to collaborate');
    }
    if (devHasPortfolio) {
      readyPts += 3;
      readyParts.add('Verified portfolio');
    }
    if (devHasBio) {
      readyPts += 3;
      readyParts.add('Complete bio');
    }
    score += readyPts;
    reasons.add(
      MatchReasonItem(
        title: 'Readiness',
        detail: readyParts.isNotEmpty
            ? readyParts.join(' • ')
            : 'Profile partially filled',
        score: readyPts,
        maxScore: 10,
      ),
    );

    return (score: score.clamp(35, 98), reasons: reasons);
  }

  static String _normKey(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  static bool _areComplementaryTracks(String a, String b) {
    if (a == b) return false;
    const pairs = <String, Set<String>>{
      'uiux': {'mobile', 'frontend', 'fullstack'},
      'mobile': {'backend', 'uiux', 'aiml', 'qa'},
      'frontend': {'backend', 'uiux', 'aiml', 'qa'},
      'backend': {'mobile', 'frontend', 'devops', 'aiml', 'data'},
      'fullstack': {'uiux', 'devops', 'aiml', 'qa'},
      'aiml': {'backend', 'mobile', 'frontend', 'data'},
      'devops': {'backend', 'fullstack', 'mobile'},
      'data': {'backend', 'aiml', 'frontend'},
      'qa': {'mobile', 'frontend', 'backend', 'fullstack'},
    };
    return (pairs[a]?.contains(b) ?? false) || (pairs[b]?.contains(a) ?? false);
  }
}
