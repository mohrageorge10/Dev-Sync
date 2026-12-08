<div align="center">
  <table>
    <tr>
      <td align="center" width="200">
        <img src="app/devsync/assets/images/dark_logo.png" alt="DevSync Light Theme Logo" width="130" />
        <br />
        <sub><strong>☀️ Light Theme</strong></sub>
      </td>
      <td align="center" width="200">
        <img src="app/devsync/assets/images/light_logo.png" alt="DevSync Dark Theme Logo" width="130" />
        <br />
        <sub><strong>🌙 Dark Theme</strong></sub>
      </td>
    </tr>
  </table>
</div>

<h1 align="center">DevSync</h1>

<p align="center">
  <strong>AI-Powered Developer Collaboration &amp; Team-Building Platform</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore%20%7C%20FCM-FFCA28?style=flat-square&logo=firebase&logoColor=black" alt="Firebase" />
  <img src="https://img.shields.io/badge/n8n-AI%20%26%20Push%20Workflows-EA4B71?style=flat-square&logo=n8n&logoColor=white" alt="n8n" />
  <img src="https://img.shields.io/badge/Google%20Gemini-3.5%20Flash%20Lite-4285F4?style=flat-square&logo=google&logoColor=white" alt="Gemini" />
  <img src="https://img.shields.io/badge/DEPI-Graduation%20Project-0F766E?style=flat-square" alt="DEPI" />
</p>

---

DevSync is a cross-platform Flutter application built for the **Digital Egypt Pioneers Initiative (DEPI)** graduation project. It helps developers, designers, and engineers discover real-world projects, match with complementary teammates using AI, manage sprint tasks, and collaborate in real time.

---

## Project Roadmap Infographic

<p align="center">
  <img src="docs/DevSync_DEPI_Roadmap_Infographic.png" alt="DevSync DEPI Graduation Project Roadmap Infographic" width="100%" />
</p>

---

## Key Features

- **AI Suite (n8n Cloud + Google Gemini `gemini-3.5-flash-lite`):**
  1. **AI Project Planner** — Generates structured project blueprints (title, description, tags, tracks & seats) from a short idea, with 👍/👎 feedback logging.
  2. **AI Project Matching Engine (Closed-Loop)** — Scores open projects against the user's profile and learns from their last 15 feedback ratings.
  3. **AI Sprint Task Generator** — Creates prioritized, track-assigned Kanban tasks inside Team Workspaces.
  4. **AI Application Pitch Writer** — Drafts tailored project applications highlighting relevant skills.
  5. **AI Bio Enhancer** — Polishes developer profile bios in one tap.
  6. **AI Unread Chat Summary** — Summarizes `10+` unread messages in Team Channels and Track Communities into key points & action items.
  7. **AI Candidate Fit Analyzer** — Evaluates a developer's skills & profile against open project roles (`% Match`, best role, strengths & considerations) and drafts personalized invitations.
- **Real-Time Collaboration:** Direct Messages, Team Channels, and Track Communities with Swipe-to-Reply, multiline input, image/file attachments (Cloudinary), `@mentions` / `@everyone`, and read receipts.
- **Developer Profiles & Portfolios:** GitHub API live repository/commit analysis, Behance portfolio linking, PDF CV viewer, Country (with flags) & Native Language, and 5-factor Developer-to-Developer Compatibility breakdown.
- **Push & In-App Notifications with Deep Linking:** Real-time Firestore feed, Android/iOS local heads-up notifications, and FCM v1 push via n8n that navigate directly to the exact chat, invitation, task board, or community.
- **Free & Pro Subscription System:** Real-time Firestore plan tracking, daily AI quota enforcement (`5/day` Free vs Unlimited Pro), active project limits (`2` Free vs Unlimited Pro), `FREE`/`PRO` badges, Priority Discovery Boost, and interactive Plans & Billing + Demo Checkout.
- **Liquid Glass UI:** Smooth Light & Dark theme interpolation, frosted-glass drawer, shimmer skeletons, and staggered entrance animations.

---

## System Requirements

- **Flutter SDK:** `>= 3.24.0` (Dart SDK `^3.13.2`)
- **Android:** Android Studio + Android SDK 36 (Java 17)
- **iOS (macOS only):** Xcode 15+ & CocoaPods
- **Web:** Google Chrome
- **External Accounts:** Firebase Project (Auth, Firestore, FCM), Cloudinary Account, n8n Cloud (or self-hosted n8n) + Google Gemini API Key

---

## Installation & Configuration

### 1. Clone the Repository
```bash
git clone https://github.com/mohrageorge10/Dev-Sync.git
cd Dev-Sync/app/devsync
```

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Configure Environment Variables (`.env`)
Create a `.env` file in `app/devsync/.env` (excluded from Git):
```env
CLOUDINARY_CLOUD_NAME=your_cloud_name
CLOUDINARY_UPLOAD_PRESET=your_unsigned_preset

N8N_PUSH_WEBHOOK_URL=https://<your-n8n-host>/webhook/devsync-push
N8N_PROJECT_PLANNER_URL=https://<your-n8n-host>/webhook/0e5ae392-07c5-466b-9bae-2912967de207
N8N_AI_MATCH_URL=https://<your-n8n-host>/webhook/7938ffb2-c435-45fa-a25a-390e601e6f51
N8N_WEBHOOK_SECRET=your_optional_shared_secret
```
> **Note:** `N8N_AI_ASSISTANT_URL` (`/webhook/devsync-ai-assistant`) is automatically derived from the configured n8n host.

### 4. Import n8n All-in-One Workflow
Import [`n8n/devsync_all_in_one_workflow.json`](app/devsync/n8n/devsync_all_in_one_workflow.json) into your n8n workspace:
1. Replace `YOUR_GEMINI_API_KEY` in the 3 Gemini HTTP Request nodes.
2. Attach your Firebase Service Account credential to `Send FCM v1 Push`.
3. Click **Publish**.

### 5. Firebase Setup
Ensure `lib/firebase_options.dart` and `android/app/google-services.json` match your Firebase project with Email/Password Auth, Google Sign-In, Cloud Firestore, and Cloud Messaging enabled.

---

## Execution Guide

```bash
# Run on connected Android / iOS device
flutter run

# Run on Chrome (Web)
flutter run -d chrome

# Static analysis
flutter analyze

# Run automated unit & widget tests
flutter test

# Build Android Release APK
flutter build apk --release
```

---

## API & Webhook Documentation

| Endpoint (`POST`) | Purpose | Key Input Fields |
|---|---|---|
| `/webhook/devsync-push` | FCM v1 Push Notifications | `tokens[]`, `title`, `body`, `data{type, targetId, ...}` |
| `/webhook/7938ffb2-c435-45fa-a25a-390e601e6f51` | AI Project Matching | `profile`, `projects[]`, `recentFeedback[]` |
| `/webhook/0e5ae392-07c5-466b-9bae-2912967de207` | AI Project Planner | `idea`, `ownerTrack` |
| `/webhook/devsync-ai-assistant` | Unified AI Assistant (`tasks`, `pitch`, `bio`, `summary`, `candidate_fit`) | `mode`, mode-specific payload |

Every AI call has a built-in **Smart Local Fallback** in `lib/core/services/ai/n8n_ai_service.dart` so features remain responsive even offline.

---

## Documentation Index

- **[Technical Codebase Guide](app/devsync/docs/TECHNICAL_CODEBASE_GUIDE.md)** — Full architecture, ERD, Firestore schema, 12 feature modules & n8n API reference.
- **[Test Plan & Bug Reports](app/devsync/docs/TEST_PLAN_AND_BUG_REPORTS.md)** — Functional/QA test matrix, automated tests & resolved issues log.
- **[User Manual](app/devsync/docs/USER_MANUAL.md)** — Step-by-step end-user guide for developers and project owners.
- **[All-in-One n8n Workflow](app/devsync/n8n/devsync_all_in_one_workflow.json)** — Portable JSON export of all 15 AI & Push nodes.
