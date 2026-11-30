# DevSync — Test Plan, Test Cases & Bug Reports

## 1. Testing Strategy

DevSync uses a layered Quality Assurance approach combining:
- **Static Analysis:** `flutter analyze` enforced at **0 errors, 0 warnings** across all 378 Dart files.
- **Automated Unit & Widget Tests (`test/`):** Core validators, Firestore mappers, Free/Pro subscription quota logic, and developer compatibility scoring.
- **Manual End-to-End (E2E) Verification:** Tested on Android Emulator/Device and Chrome Web across Light & Dark Liquid Glass themes.

---

## 2. Functional Test Cases Matrix

| ID | Module | Test Scenario | Expected Outcome | Status |
|---|---|---|---|---|
| **TC-01** | Auth | Sign up with Email/Password & Google Sign-In | User created in Firebase Auth + `users/{uid}` initialized; routes to profile setup/home | Pass |
| **TC-02** | Profile | Set Country (`Egypt`), Native Language (`Arabic`), Bio + `Improve with AI` | Flag icon displays next to `Egypt`; AI polishes bio and saves to Firestore | Pass |
| **TC-03** | Profile | Connect GitHub & Behance + upload CV PDF | Live GitHub repo/commit metrics populate; CV opens in `CvViewerScreen` | Pass |
| **TC-04** | Discover | Tap `% Match` badge on a Recommended Developer card | Bottom sheet opens showing 5-factor breakdown (Track, Skills, Level, Language/Location, Readiness) | Pass |
| **TC-05** | Discover | Join a project team via invitation acceptance | Joined project immediately disappears from `Recommended for you` (real-time `joinedProjectIds`) | Pass |
| **TC-06** | Create Project | Use `Plan with AI` on an idea + rate 👍/👎 | Blueprint auto-fills title, description, tags & open roles; feedback saved to `feedback` collection | Pass |
| **TC-07** | My Projects | Open `Invite Developer` screen & switch project dropdown | AI Fit Analysis runs automatically (`% Match`, best role highlight, strengths); `Draft with AI` fills message | Pass |
| **TC-08** | My Projects | Open incoming Invitation Details | Displays real inviter avatar/name, DM button, project description & Accept/Decline actions | Pass |
| **TC-09** | My Teams | Open Task Board → `AI Tasks` → select & add tasks | Generates track-aligned sprint tasks and persists them to `teams/{id}/tasks` | Pass |
| **TC-10** | Chat & Communities | Press Enter in chat input; swipe-to-reply; `@everyone`; summarize `≥10` unread | Enter inserts newline; swipe quotes message; AI Summary disabled `<10` unread and works `≥10` | Pass |
| **TC-11** | Notifications | Tap an in-app or system push notification | `NotificationNavigator` deep-links directly to exact Chat, Invitation, Task Board, or Community | Pass |
| **TC-12** | Subscription | Exhaust 5 free daily AI credits or attempt 3rd active project; upgrade via Demo Checkout | Opens `Plans & Billing`; activating Pro updates badge to `PRO` and unlocks unlimited AI/projects in real time | Pass |

---

## 3. Automated Test Suite (`test/`)

| Test File | Coverage |
|---|---|
| `test/core/validators_test.dart` | Email, password, username & form validators |
| `test/create_project/mappers_test.dart` | Track enum parsing & project mappers |
| `test/create_project/project_firestore_mapper_test.dart` | Project Firestore serialization & round-trip mapping |
| `test/subscription/subscription_model_test.dart` | Free daily AI quota reset, Pro expiration, active project limits & serialization |
| `test/discover/developer_compatibility_test.dart` | 5-factor compatibility scoring, complementary track synergy & match reasons generation |
| `test/widget_test.dart` | App widget smoke verification |

---

## 4. Resolved Bug Reports Log

| Bug ID | Severity | Issue Description | Root Cause | Resolution |
|---|---|---|---|---|
| **BUG-01** | High | Android build failed after adding `flutter_local_notifications` v23 | v23 required `compileSdk 37` while project targets SDK 36 | Pinned `flutter_local_notifications: ^22.0.0` (resolved `22.3.3`) |
| **BUG-02** | High | Android heads-up notifications silently suppressed | `DrawableResourceAndroidBitmap('@mipmap/ic_launcher')` rejected `@mipmap/` prefix | Copied icon to `res/drawable/devsync_logo_notif.png` and added fallback without `largeIcon` |
| **BUG-03** | High | n8n Gemini HTTP nodes returned 404/503 | `gemini-2.5-flash-lite` deprecated for new accounts | Upgraded all 3 Gemini nodes to `gemini-3.5-flash-lite` with `retryOnFail: true` |
| **BUG-04** | Medium | `ListTile background color or ink splashes may be invisible` in Profile Drawer | `ListTile` inside `DecoratedBox` without intermediate `Material` ancestor | Wrapped drawer body in `Material(type: MaterialType.transparency)` |
| **BUG-05** | Medium | Joined projects still appeared in `Recommended for you` with `Apply` button | `DiscoverState.canApplyTo` only excluded `ownerId`, not team memberships | Added real-time `watchJoinedProjectIds()` stream on `teams` (`memberIds arrayContains uid`) |
| **BUG-06** | Medium | `Create Project` defaulted `UI/UX` owners to `Mobile` | `UserTrackX.fromName` did not strip `/` punctuation | Normalized track strings (`replaceAll(RegExp(r'[^a-z0-9]'), '')`) before matching |
| **BUG-07** | Low | Pressing Enter in chat submitted message instead of inserting a new line | `ChatInputBar` used `TextInputAction.send` and `onSubmitted` | Switched to `TextInputType.multiline` and `TextInputAction.newline` |
| **BUG-08** | Low | Android launcher/splash icon appeared horizontally stretched | Source logo was rectangular (`863×556`) | Generated centered `1024×1024` `app_launcher_icon.png` and regenerated launcher assets |
