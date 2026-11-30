# DevSync — Comprehensive Technical Codebase Guide

> **Platform:** Flutter (Android, iOS, Web, Desktop)  
> **Architecture:** Feature-First Clean Architecture + BLoC/Cubit + GetIt DI  
> **Backend & Services:** Firebase (Auth, Cloud Firestore, Cloud Messaging), Cloudinary, GitHub API, Behance, n8n Cloud + Google Gemini (`gemini-3.5-flash-lite`)  
> **Scale:** 378 Dart files across 12 feature modules and 11 core modules (average 168 lines/file, 0 analyzer errors/warnings)

---

## 1. System Architecture

DevSync follows a **Feature-First Modular Architecture** where each domain feature owns its `data` (models + repositories) and `presentation` (cubits/controllers + screens + widgets) layers, while shared cross-cutting concerns live in `lib/core/`.

```mermaid
flowchart LR
    UI["Flutter UI Layer\n(Screens & Widgets)"] --> State["State Management\n(BLoC / Cubit / ChangeNotifier)"]
    State --> DI["GetIt Service Locator\n(setup_locator.dart)"]
    DI --> Repos["Feature Repositories"]
    Repos --> FB["Firebase\n(Auth, Firestore, FCM)"]
    Repos --> Cloud["Cloudinary\n(Images, CVs, Chat Files)"]
    Repos --> Ext["External APIs\n(GitHub API, Behance, FlagCDN)"]
    Repos --> N8N["n8n Cloud Orchestrator\n(4 Live Webhooks)"]
    N8N --> Gemini["Google Gemini\n(gemini-3.5-flash-lite)"]
    N8N --> FCM["Firebase Cloud Messaging v1\n(Push Notifications)"]
```

### Bootstrap Lifecycle (`lib/main.dart` & `lib/app_bootstrap.dart`)
1. `WidgetsFlutterBinding.ensureInitialized()` prepares the Flutter engine.
2. `dotenv.load(fileName: '.env')` loads runtime secrets and webhook URLs without hardcoding credentials in source control.
3. `Firebase.initializeApp(...)` initializes Firebase and registers the background FCM handler (`PushNotificationsService.registerBackgroundHandler()`).
4. `CacheHelper.init()` and `ThemeController.instance.load()` restore local preferences and Liquid Glass Light/Dark mode.
5. `setupLocator()` registers all singletons and factories in `GetIt`.
6. `DevSyncApp` mounts `MaterialApp` with `appNavigatorKey` (enabling notification deep linking from anywhere in the app) and `AppRouter().generateRoute`.

---

## 2. Technology Stack & Dependencies (`pubspec.yaml`)

| Category | Packages | Purpose |
|---|---|---|
| **Framework & SDK** | Flutter, Dart `^3.13.2` | Cross-platform UI & business logic |
| **State Management** | `flutter_bloc ^9.1.1`, `equatable ^3.0.0` | Predictable state transitions across features |
| **Dependency Injection** | `get_it ^9.3.0` | Centralized lazy-singleton & factory registration |
| **Backend & Real-time** | `firebase_core ^5.1.0`, `firebase_auth ^7.0.0`, `cloud_firestore ^7.0.0`, `google_sign_in ^7.2.0` | Auth, NoSQL real-time streams, user presence |
| **Notifications** | `firebase_messaging ^17.0.0`, `flutter_local_notifications ^22.0.0`, `permission_handler ^12.0.1` | FCM background push + foreground heads-up notifications |
| **Networking & AI** | `dio ^5.11.1`, `pretty_dio_logger ^1.4.0` | HTTP client for n8n AI webhooks, GitHub API & Cloudinary |
| **Media & Files** | `image_picker ^1.2.4`, `file_selector ^1.0.3`, `flutter_svg ^2.3.0`, `syncfusion_flutter_pdfviewer ^35.2.12` | Avatars, chat images/files, SVG icons, in-app CV PDF viewer |
| **Local Storage & Security** | `shared_preferences ^2.5.6`, `flutter_secure_storage ^11.2.0`, `flutter_dotenv ^6.0.1` | Theme/onboarding cache, secure storage, `.env` secret isolation |
| **External Links** | `url_launcher ^6.3.3` | Opening GitHub repos, Behance portfolios, LinkedIn & product URLs |

---

## 3. Core Infrastructure (`lib/core/` — 66 files)

| Module | Files | Responsibility |
|---|---|---|
| `animations/` | 5 | `AppPageRoute` (smooth transitions), `AppFadeSlide` (staggered entrance), `AppShimmer` (loading skeletons for chat, projects & developers) |
| `constants/` | 4 | Centralized strings (`AppStrings`), assets, and layout constants |
| `database/` | 2 | `CacheHelper` wrapper around `SharedPreferences` |
| `di/` | 2 | `ServiceLocator` wrapper and `setupLocator()` DI graph |
| `networking/` | 6 | `DioConsumer`, `ApiConsumer`, `EndPoints`/`ApiKey` (reads `.env` & auto-derives `n8nAiAssistantUrl`), `FirebaseErrorHandler` |
| `routing/` | 2 | `AppRoutes` (50+ named routes) and `AppRouter` (`onGenerateRoute` + typed argument guards) |
| `services/` | 10 | `FirebaseAuthService`, `FirestoreService`, `PresenceService`, `LocalNotificationsService`, `PushNotificationsService`, `CloudinaryService`, `N8nAiService`, `AiProjectPlan` |
| `shared/` | 21 | Reusable UI primitives: `CustomAppBar`, `GlassContainer`, `GlassScaffoldBackground`, `AppPrimaryButton`, `AppSecondaryButton`, `AppInputField`, `AppDropdownField`, `AppFeedback`, `AppBadge`, `AppLevelBadge`, `DeveloperProfileCard` |
| `static/` | 7 | Splash screen, onboarding flow, legal pages (Terms & Privacy) |
| `theme/` | 4 | `AppColors` (`context.colors`), `AppStyles`, `AppTheme` (Light & Dark), `ThemeController` |
| `utils/` | 3 | `DevSyncEnums` (`UserTrack`, `UserLevel`, `ProjectStatus`), validators, formatters |

---

## 4. Firestore Database Schema & ERD

```mermaid
erDiagram
    USERS ||--o{ PROJECTS : owns
    USERS ||--o{ REQUESTS : submits
    USERS ||--o{ INVITATIONS : receives
    USERS ||--o{ NOTIFICATIONS : receives
    USERS ||--o{ SAVED : bookmarks
    USERS ||--o{ FEEDBACK : rates
    PROJECTS ||--|| TEAMS : has
    TEAMS ||--o{ TEAM_MEMBERS : contains
    TEAMS ||--o{ TASKS : tracks
    TEAMS ||--o{ CHANNELS : organizes
    CHANNELS ||--o{ MESSAGES : holds
    CONVERSATIONS ||--o{ DM_MESSAGES : holds
    COMMUNITIES ||--o{ COMMUNITY_MESSAGES : holds
```

### Core Collections Summary

| Collection Path | Key Fields | Purpose |
|---|---|---|
| `users/{uid}` | `uid`, `name`, `username`, `email`, `photoUrl`, `track`, `subTrack`, `secondaryTracks`, `experienceLevel`, `skills`, `bio`, `country`, `nativeLanguage`, `githubConnected`, `githubStats`, `behanceProfile`, `cvUrl`, `isOnline`, `lastSeen`, `fcmTokens`, `settings`, `isPro`, `subscription` | Full developer profile, presence, preferences, push tokens & Free/Pro plan state |
| `users/{uid}/notifications/{id}` | `type`, `title`, `body`, `read`, `createdAt`, `targetId`, `projectId`, `teamId`, `channelId`, `conversationId`, `communityId` | Real-time in-app notification feed with deep-link metadata |
| `users/{uid}/saved/{itemId}` | `type`, `savedAt` | Bookmarked projects and developers |
| `projects/{projectId}` | `ownerId`, `name`, `description`, `status` (`open`/`draft`/`completed`/`shipped`/`archived`), `purpose`, `openRoles`, `tags`, `membersCount`, `totalSeats`, `repoUrl`, `gitRules`, `outcome`, `productLogoUrl`, `productUrl`, `awards`, `completionSummary` | Project listings, open roles, Git workflow rules & completed showcase metadata |
| `teams/{projectId}` | `projectId`, `name`, `memberIds[]`, `ownerId`, `projectTracks` | Team workspace root (queried by `memberIds arrayContains uid`) |
| `teams/{projectId}/members/{uid}` | `uid`, `name`, `username`, `track`, `teamRole` (`owner`/`leader`/`member`), `joinedAt` | Role-based team roster |
| `teams/{projectId}/tasks/{taskId}` | `title`, `description`, `status` (`todo`/`inProgress`/`done`), `priority`, `track`, `assigneeId`, `criteria[]` | Kanban sprint board tasks |
| `teams/{projectId}/channels/{channelId}/messages/{msgId}` | `senderId`, `senderName`, `text`, `attachment`, `replyTo`, `mentions[]`, `readBy[]`, `createdAt`, `editedAt`, `isDeleted` | Real-time team channel messaging |
| `requests/{reqId}` | `projectId`, `applicantId`, `ownerId`, `track`, `message`, `status` (`pending`/`accepted`/`declined`) | Join applications with AI-assisted pitch |
| `invitations/{invId}` | `projectId`, `developerId`, `ownerId`, `role`, `message`, `status` (`pending`/`accepted`/`declined`) | Project owner invitations to developers |
| `conversations/{convId}/messages/{msgId}` | `participantIds[]`, `lastMessage`, `unreadCount`, message payload | 1-to-1 Direct Messages |
| `communities/{trackId}/messages/{msgId}` | `track`, `senderId`, `text`, `mentions[]`, `readBy[]` | Track-wide developer communities |
| `matches/{uid}/items/{projectId}` | `score`, `reason`, `complementarySkills`, `learnPoints`, `highlights`, `learningTips` | Cached AI project recommendations |
| `feedback/{id}` | `uid`, `kind` (`match`/`planner`), `helpful`, `projectId`/`idea`, `createdAt` | Closed-loop AI feedback for improving future recommendations |

---

## 5. Feature Modules Breakdown (`lib/features/` — 12 Modules)

### 5.1 `auth` (22 files)
- Email/password sign-up, login, forgot password email reset, and **Google Sign-In**.
- Persists authenticated user documents in `users/{uid}` and automatically initializes `PresenceService`, `PushNotificationsService`, and `SubscriptionCubit`.

### 5.2 `profile` (50 files)
- **Multi-step Profile Setup & Editing:** Basic Info (display name, live `@username` availability check, **Country with real FlagCDN icons**, **Native Language**, bio with **AI Bio Enhancer**), Technical Track & Sub-track, Skills & Frameworks, Connect Work (GitHub, Behance, Portfolio, LinkedIn, PDF CV upload via Cloudinary + in-app `CvViewerScreen`).
- **GitHub Live Analysis:** Calls GitHub REST API to fetch real public repositories, languages, stars, commits, and PR counts.
- **Behance Portfolio Integration:** Fetches and displays Behance portfolio metadata and projects.
- **Profile Snapshot & Frosted Glass Drawer (`ProfileMenuDrawer`):** Shows live `FREE` / `PRO` `PlanBadge`, Current Plan & AI quota card, grouped `WORKSPACE` & `PREFERENCES` cards, instant Dark/Light toggle, and Sign Out. Hides the Profile Completeness bar once completion reaches `≥ 70%`.

### 5.3 `discover_project` (61 files)
- **Real-time Discovery Home:** Streams open projects and available developers from Firestore (with Guest Mode preview).
- **Joined-Project Exclusion:** Real-time stream of `joinedProjectIds` (`teams` where `memberIds` contains `uid`) automatically hides already-joined and owned projects from `Recommended for you` and `Open Builds`.
- **Real 5-Factor Developer-to-Developer Compatibility (`DeveloperModel._computeCompatibility`):**
  - Track Synergy (35 pts — complementary pairs like `UI/UX ↔ Mobile/Frontend` score highest)
  - Shared Skills & Stack (25 pts)
  - Experience Level Proximity (15 pts)
  - Native Language & Country Alignment (15 pts)
  - Collaboration Readiness & Portfolio Strength (10 pts)
  - Tapping the `% Match` pill opens a **Match Reasons Bottom Sheet** showing the exact score breakdown per factor.
- **Priority Pro Boost:** Pro developers are prioritized at the top of developer discovery lists and display the gradient `PRO` badge.
- **AI Application Pitch (`ApplyProjectSheet`):** Generates a personalized project application note via n8n Gemini AI before submitting to `requests/{id}`.
- **AI Candidate Fit Picker (`InviteProjectPickerSheet`):** Lets owners evaluate a developer from their Public Profile against each owned project before inviting.

### 5.4 `create_project` (41 files)
- Multi-step project creation wizard (`ProjectDetails`, team seat allocation per track, Git workflow rules, draft saving).
- **Track Parser (`UserTrackX.fromName`):** Accurately normalizes tracks such as `UI/UX`, `AI & ML`, `Mobile`, `Backend`, etc.
- **AI Project Planner (`AiProjectPlannerSheet`):** Turns a short project idea into a complete blueprint (brandable title, description, tags, recommended tracks & seats) via n8n Gemini AI, auto-fills `DraftCubit` & `TeamCubit`, and collects 👍/👎 feedback into Firestore `feedback`.

### 5.5 `my_projects` (48 files)
- 5-tab hub: **Ongoing**, **Applied**, **Invited**, **Drafted**, and **Previous** (Completed / Shipped / Archived).
- **Project Completion Showcase:** Owners can mark a project as Completed/Shipped with a product logo, live URL, awards, and completion summary (displayed on contributors' public portfolios).
- **Rich Invitation Details (`InvitationHeaderCard`):** Hydrates real project description, member counts, and inviter avatar/profile with clickable profile & direct DM button.
- **Invite Developer Screen (`InviteDeveloperScreen` + `AiCandidateFitCard`):** Automatically fetches the candidate's full Firestore profile, runs **AI Candidate Fit Analysis** against the selected project (match %, progress bar, best open role with sparkle highlight, strengths & considerations), formats role pills cleanly, and offers **`Draft with AI`** for the personal invitation message.

### 5.6 `my_teams` (21 files)
- Real-time team workspace with Overview, Members roster (Owner / Track Leader / Member permissions), Git Workflow Rules, Team Settings, and Kanban **Task Board** (`To Do`, `In Progress`, `Done`).
- **AI Sprint Task Generator (`AiTaskGeneratorSheet`):** Generates actionable sprint tasks tailored to the team's description and active tracks, with multi-select one-tap creation onto the board.

### 5.7 `ai_match` (31 files)
- **AI Matching Engine with Closed-Loop Learning (`FirestoreMatchRepo`):** Loads the user's last 15 `feedback` documents and sends them as `recentFeedback` alongside profile & open projects to n8n Gemini AI, returning rich match explanations (`complementarySkills`, `learnPoints`, `skillDetails`, `highlights`, `learningTips`).
- Includes **Why This Match**, **Skill Gap Analysis**, **Match History**, and **Rate Recommendation** feedback sheet.

### 5.8 `chat` (13 files) & `community` (6 files)
- Real-time **Direct Messages**, **Team Channels**, and **Track Communities** built on shared `ChatRepository`, `ChatInputBar`, and `ChatMessageBubble`.
- Features: WhatsApp-style **Swipe-to-Reply**, **multiline Enter composer** (`TextInputType.multiline` + `TextInputAction.newline`), image & file attachments via Cloudinary, read receipts (gray → blue ticks), message edit/delete, `@mentions` + `@everyone`, and **Community Members Sheet**.
- **AI Unread Chat Summary (`AiChatSummarySheet`):** Captures unread messages before marking read; activates when `≥ 10` unread messages exist and summarizes key points & action items via n8n Gemini AI.

### 5.9 `notifications` (5 files)
- Real-time in-app notification list + **Android/iOS Local Heads-Up Notifications** (`flutter_local_notifications` with monochrome status icon `ic_stat_devsync.xml`) + **FCM Push** via n8n (`DevSync Push Webhook`).
- **Deep Linking (`NotificationNavigator`):** Tapping any in-app or system push notification navigates directly to the exact destination (`DirectChatScreen`, `InvitationDetailsScreen`, `IncomingRequestsScreen`, `TaskBoardScreen`, `TeamWorkspace`, or `CommunityChatScreen`).

### 5.10 `settings` (4 files)
- Liquid Glass Light/Dark toggle, **Subscription & Plan** card, Account & Security (password reset), Privacy controls (`openToCollaborate`, `showOnlineStatus`, `allowDirectMessages`), Notification toggles, and Legal docs.

### 5.11 `subscription` (7 files — Free vs Pro)
- **Real-time Plan Sync:** `SubscriptionCubit` listens to `users/{uid}.subscription` in Firestore.
- **Tier Limits & Perks:**
  - **Free Plan:** Up to **2 active owned projects**, **5 AI credits/day** (auto-resets daily by `YYYY-MM-DD`), standard discovery order, `FREE` badge.
  - **DevSync Pro (`$9/mo` or `$79/yr` — Save 27%):** **Unlimited active projects**, **Unlimited AI** across all 7 AI tools, **Priority Discovery Boost**, and gradient **`PRO`** badge everywhere.
- **Guards:** `guardAiFeature()` and `guardCreateProject()` enforce limits seamlessly and open `UpgradeProScreen` (Plans & Billing + `DemoCheckoutSheet` with instant activation & `Switch to Free Plan` toggle for demos).

---

## 6. AI & Automation Layer (`n8n/` & `N8nAiService`)

All n8n workflows are consolidated in a single sanitized, portable export: [`n8n/devsync_all_in_one_workflow.json`](../n8n/devsync_all_in_one_workflow.json) (15 nodes, 4 active webhook triggers, Gemini `gemini-3.5-flash-lite` with `retryOnFail: true`).

| # | Webhook Endpoint (`POST`) | Used By | Request Payload Summary | Response Schema |
|---|---|---|---|---|
| 1 | `/webhook/devsync-push` | `NotificationsRepository` | `tokens[]`, `title`, `body`, `data{type, targetId, ...}` | Dispatches FCM v1 push to each device token |
| 2 | `/webhook/7938ffb2-c435-45fa-a25a-390e601e6f51` | `FirestoreMatchRepo` | `profile`, `projects[]`, `recentFeedback[]` | `{ matches: [{ projectId, score, reason, complementarySkills, learnPoints, highlights, learningTips }] }` |
| 3 | `/webhook/0e5ae392-07c5-466b-9bae-2912967de207` | `AiProjectPlannerSheet` | `idea`, `ownerTrack`, `ownerTrackLabel` | `{ title, description, purpose, tags[], tracks[{ track, seats, reason }] }` |
| 4 | `/webhook/devsync-ai-assistant` | `N8nAiService` | `mode` (`tasks` \| `pitch` \| `bio` \| `summary` \| `candidate_fit`) + mode payload | Mode-specific structured JSON (`tasks[]`, `pitch`, `bio`, `summary/keyPoints/actionItems`, or `score/recommendedRole/summary/strengths/considerations`) |

> **Resilience Guarantee:** Every `N8nAiService` method includes a **Smart Local Fallback** so the app never crashes or blocks the user even if offline or if an AI quota/network error occurs.

---

## 7. Security, Error Handling & Testing

- **Secret Protection:** `.env` holds all webhook URLs and Cloudinary config and is excluded via `.gitignore`. All exported n8n JSON files contain sanitized placeholders (`YOUR_GEMINI_API_KEY`).
- **Centralized Error Handling:** `FirebaseErrorHandler` translates raw Firebase Auth/Firestore exceptions into clean user-facing `AppFeedback.show(...)` messages.
- **Automated Tests (`test/`):**
  - `test/core/validators_test.dart` — input validation rules
  - `test/create_project/mappers_test.dart` — project enum & track mappers
  - `test/create_project/project_firestore_mapper_test.dart` — Firestore serialization/deserialization
  - `test/widget_test.dart` — core widget smoke tests
- **Git Workflow:** Feature branching off `develop` with `--no-ff` merges (`feature/realtime-streams`, `feature/project-completion`, `feature/github-api`, `feature/behance-profile`, `feature/chat`, `feature/track-communities`, `feature/app-settings`, `feature/notifications`, `feature/ai-n8n`, `feature/pro-subscription`).
