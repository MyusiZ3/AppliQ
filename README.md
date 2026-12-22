# AppliQ — Job Application Tracker & Career Management System

AppliQ is a mobile application built with Flutter and Supabase designed to help job seekers systematically track, organize, and manage their recruitment pipelines, interview schedules, and career records.

<p align="center">
  <img src="docs/images/appliq_mobile_mockup.jpg" alt="AppliQ Mobile Overview" width="850">
</p>

---

## Key Features

- **Interactive Kanban Pipeline & Tracking**: Manage recruitment workflows with drag-and-drop Kanban boards, stage duration indicators, and instant status updates (`Applied`, `Interview`, `Offering`, `Accepted`, `Rejected`, `No Response`).
- **Instant ATS Resume / CV PDF Builder**: Create industry-standard ATS-friendly CVs with contact details, education, work experience, certifications, and skills, rendered and exported directly to PDF.
- **Customizable Cover Letter Generator**: Generate formal job application letters (Indonesian & English) with real-time recipient customization, dynamic attachment lists, and digital signature integration.
- **Calendar & Reminder Synchronization**: Sync interview schedules directly to device calendars and Google Calendar, accompanied by timely local push notification alerts.
- **Cloud Synchronization & Row-Level Security**: Fully backed by Supabase PostgreSQL with strict Row Level Security (RLS) policies ensuring complete data privacy and isolation.
- **Google Authentication & Drive Integration**: Seamless authentication via Google OAuth 2.0 with optional dedicated Google Drive folder backup.
- **Multi-Language Support**: Complete localization covering Indonesian (🇮🇩), English (🇬🇧), Japanese (🇯🇵), and Korean (🇰🇷).
- **Professional HR Templates**: Ready-to-copy communication templates for follow-ups, interview confirmations, salary negotiations, and thank-you notes.
- **Career Analytics & Metrics**: Visual dashboards displaying application pipelines, conversion rates, and work system breakdowns.
- **Adaptive Theme System**: Modern light and dark modes with customizable monochrome and accent palettes.

---

## Architecture Overview

The codebase is organized following clean architectural principles:

```
lib/
├── core/
│   ├── config/          # Environment variables and runtime configuration
│   └── constants/       # Color tokens, typography, themes, and enum definitions
├── data/
│   ├── models/          # Entity data structures (JobApplication, UserProfile, etc.)
│   └── repositories/    # Repository interfaces and Supabase data sources
├── presentation/
│   ├── screens/         # Feature screens (Auth, Home, Applications, Schedule, Dashboard, Profile)
│   └── widgets/         # Reusable UI components and modal sheets
├── services/            # Notification, Google Drive, and platform service handlers
└── utils/               # Formatters, UI helpers, and theme managers
```

---

## Technical Stack

- **Framework**: Flutter SDK (`^3.6.0`)
- **Programming Language**: Dart
- **Backend & Database**: Supabase (PostgreSQL 15+, GoTrue OAuth 2.0, PostgREST)
- **Security**: PostgreSQL Row Level Security (RLS)
- **External APIs**: Google Sign-In, Google Drive API v3
- **Local Notifications**: `flutter_local_notifications`, `timezone`
- **Document Rendering**: `pdf`, `printing`

---

## Getting Started

### Prerequisites

- Flutter SDK (version 3.24.0 or higher)
- Android SDK / Android Studio for mobile builds
- Active Supabase project
- Google Cloud Console project with OAuth credentials configured

### Environment Configuration

Use a local `.env` file containing only the following public client settings. Keep privileged keys and service credentials on the server.

```env
SUPABASE_URL=https://your-project-id.supabase.co
SUPABASE_ANON_KEY=your-supabase-anon-key
GOOGLE_WEB_CLIENT_ID=your-google-oauth-web-client-id.apps.googleusercontent.com
```

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/MyusiZ3/AppliQ.git
   cd AppliQ
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run the application:
   ```bash
   flutter run --dart-define-from-file=.env
   ```

---

## Testing & Quality Assurance

Run all unit and widget tests:

```bash
flutter test
```

---

## Build and Release

To compile a release APK for Android with code obfuscation:

```bash
flutter build apk --release --obfuscate --split-debug-info=build/app/outputs/symbols
```

The compiled binary will be located at:
`build/app/outputs/flutter-apk/app-release.apk` (packaged as `AppliQ-v<version>-release.apk` for release)

---

## Documentation

Detailed design specifications, database migration scripts, and architecture requirements are available in the `docs/` folder:

- [docs/PROJECT_CONTEXT.md](docs/PROJECT_CONTEXT.md): Complete Architecture, Database Schema, and Context Guide
- [docs/PRD.md](docs/PRD.md): Product Requirements Document
- [docs/SRS.md](docs/SRS.md): Software Requirements Specification
- [docs/DATABASE_DESIGN.md](docs/DATABASE_DESIGN.md): PostgreSQL Schema, DDL Scripts, and RLS Policies
- [docs/PASTEL_COLOR_SYSTEM.md](docs/PASTEL_COLOR_SYSTEM.md): Neo-Pastel Design System & Color Tokens
- [docs/DESIGN_THINKING.md](docs/DESIGN_THINKING.md): Persona Analysis and Design Guidelines

---

## License

This project is licensed under the terms of the GNU General Public License v3.0 (GPL-3.0). See the [LICENSE](LICENSE) file for the full license text.

Copyright (C) 2026 Muhamad Sidik ([@MyusiZ3](https://github.com/MyusiZ3)).

### Android release signing

AppliQ uses Android APK signing rotation for direct downloads. Android 13
and newer use the new release certificate. Android 12L and older continue
using the certificate from v2.1.3. The application ID stays `com.arch.appliq`.

Keep both keystores outside the repository. Configure the ignored files under
`android/` with one `name=value` per line and forward slashes in file paths.

| File | Entries |
| --- | --- |
| `key.properties` | Legacy `storeFile`, `storePassword`, `keyAlias`, `keyPassword`, and `certificateSha256` |
| `rotation.properties` | Release `storeFile`, `storePassword`, `keyAlias`, `keyPassword`, `certificateSha256`, and `lineageFile` |

Back up both keystores, their credentials, and the lineage file in private
storage. Keep the same lineage for future releases. Create it once with
`apksigner rotate --out <lineage> --old-signer --ks <legacy-keystore> --new-signer --ks <release-keystore>`.
Without password flags, the tool prompts for passwords.

Run `./deploy_app.ps1 -Bump patch` in PowerShell for the first rotated
release. Android SDK Build Tools 33.0.1 or newer are required. If
`APPLIQ_RELEASE_CERT_SHA256` is set, it must match the new certificate.
The script builds an APK, signs it using both keys and the lineage, then
checks the expected certificate on each Android range before publishing.
The versioned APK and `app-release-rotated.apk` are the rotated outputs.

Register the new certificate's SHA-1 with the Android OAuth client for
`com.arch.appliq` and keep the legacy registration for older devices.
For a manual update check, install the versioned APK over v2.1.3 on an
Android 13+ device and an older supported device. Check that local data
remains available and Google Sign-In works on both.
