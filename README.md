# JOBFLUX

**Run your job search like a pipeline.**

![Flutter](https://img.shields.io/badge/Flutter-3.27-1B2033) ![Dart](https://img.shields.io/badge/Dart-3.6-1B2033) ![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web-FF7A4D)

## Overview

JOBFLUX is a Flutter application that brings the working method of a sales team to a personal job search. You find the right people, companies and jobs, write to them on a schedule, and follow every application from the first save to the signed offer.

The workflow is inspired by the public product pages of [Apollo.io](https://www.apollo.io/), a sales platform. JOBFLUX applies that idea to a different purpose. Its name, mark, palette, wording and code are original, and the project is not affiliated with Apollo.io.

> **What is real and what is sample data.** The built-in directory (12 companies, 40 people and 30 jobs) is invented, so every screen can be tried safely. Its email addresses use the reserved `.example` domain. Contacts and applications that you add are your own data. The assistant and the email drafts are made by written rules, not by a language model, and the app never sends a message by itself.

## Project Objectives

- Replace scattered notes and spreadsheets with one clear view of a job search.
- Turn "I should follow up" into a dated task that appears on the right day.
- Explain every match score, so the user can judge it and change it.
- Keep the person in charge: nothing is sent, called or posted without them.
- Let people recolour the whole application while text always stays readable.
- Keep the rules of the product free of interface code, so they can be tested and replaced.

## Features

### Find

| Feature | Description |
| --- | --- |
| Search | People, companies and jobs in one place, with filters, sorting and saved searches |
| Match score | A score from 0 to 100, with the reasons behind it |
| Match settings | Field, level, places, skills, lowest pay, and how much each reason counts |
| Contact details | Emails and phone numbers stay hidden until opened, within a monthly budget you set |
| Lists | Group people, companies or jobs, and act on several results at once |
| Contacts | Add your own, or import them from CSV or rows pasted from a spreadsheet |

### Reach out

| Feature | Description |
| --- | --- |
| Sequences | Ordered email, call, LinkedIn and to-do steps, with a waiting time before each one |
| Task queue | Works through the tasks of the day one card at a time |
| Email writer | Five purposes and two tones. Unfilled gaps must be completed before the email can leave |
| Calls | Opens the phone app, then records the length, the outcome and a note |
| Replies | Marking a reply stops the sequence for that person |

### Follow through

| Feature | Description |
| --- | --- |
| Pipeline | Six stages: Saved, Applied, Screening, Interview, Offer and Accepted. Hold and drag a card to move it |
| Applications | History, notes, next step and contact for each application, including jobs found elsewhere |
| Interviews | Date, type, preparation checklist and notes |
| Automations | Five triggers and three effects, such as "when an application reaches Interview, create a to-do" |
| Analytics | Activity over time, progress by stage and results by sequence |
| Undo | The latest change can be reversed |

### Around the app

- **Assistant:** understands requests such as "remote Flutter jobs over 50k", "write to Lina" or "remind me to call tomorrow".
- **Colour studio:** a colour wheel, hex input, six ready-made palettes, and light, dark or automatic mode.
- **Export:** saved contacts as CSV, or the full workspace as JSON.
- **Example activity:** start with a pipeline in motion or an empty workspace. The example can be removed in Settings.

## Technologies Used

| Technology | Role |
| --- | --- |
| [Flutter](https://flutter.dev) 3.27 and Dart 3.6 | Application framework and language |
| [`provider`](https://pub.dev/packages/provider) | State management |
| [`go_router`](https://pub.dev/packages/go_router) | Navigation, deep links and page transitions |
| [`shared_preferences`](https://pub.dev/packages/shared_preferences) | Storage on the device |
| [`url_launcher`](https://pub.dev/packages/url_launcher) | Opens the mail and phone apps |
| [`share_plus`](https://pub.dev/packages/share_plus) | Shares exported files |
| `CustomPainter` | Logo, pipeline band, charts, company marks and colour wheel |
| `flutter_test`, `flutter_lints` | Automated tests and static analysis |

## UI/UX Design

**The idea.** A job search is many lines running side by side, each stopping at a different point. The logo shows three lines bending together into a J. The home page repeats the shape at full size: one line for each application, turning down at the stage it has reached.

**Three colours.** The whole interface is worked out from three choices.

| Role | Default | Used for |
| --- | --- | --- |
| Ink | `#1B2033` | Headers, dark panels and text |
| Flare | `#FF7A4D` | Buttons, scores and highlights |
| Mist | `#DCE3EE` | Page background and soft fills |

The other ready-made palettes are Harbour, Orchard, Fig, Saffron and Lapis. A new colour appears on every screen at once and is remembered. Text colours are darkened or lightened automatically to reach a contrast ratio of at least 4.5:1.

**Typography.** Funnel Display for headings and Funnel Sans for text, both under the SIL Open Font License and bundled with the app.

**Motion.** Lines draw themselves in, cards lift while dragged, and pages fade between tabs. The app respects the system setting for reduced motion.

## Project Architecture

The code is separated into layers, and the product rules do not depend on the interface.

```mermaid
flowchart TD
    F["features/ (screens)"] --> S["state/ (workspace, theme, search)"]
    F --> W["widgets/ (shared components)"]
    S --> D["domain/ (models and rules)"]
    S --> A["data/ (directory, sample, storage)"]
    A --> D
    F --> C["core/ (palette, theme, formats)"]
    W --> C
```

| Layer | Responsibility |
| --- | --- |
| `domain` | Models, match scores, search, email drafts, CSV, reports and the assistant's rules |
| `data` | Sample directory, example activity and the storage interface |
| `state` | `Workspace` holds the user's work, `ThemeController` the colours, `SearchState` the search |
| `features` | One file for each screen or sheet |
| `widgets` | Components shared between screens |
| `core` | Palette, theme and formatting |

`WorkspaceStore` is an interface with one local implementation. It is the place to connect a server later. The clock is passed in from outside, so rules that depend on dates can be tested on a fixed day.

## Installation

### Requirements

- Flutter 3.27 or later, with Dart 3.6 or later
- Android Studio or the Android SDK, to build for Android
- macOS with Xcode, to build for iOS
- Python 3, only for the optional scripts in `tool/`

### Steps

Open a terminal in the project folder and install the packages:

```bash
flutter pub get
```

Check that the environment is ready:

```bash
flutter doctor
```

## Getting Started

Run on a connected device or emulator:

```bash
flutter run
```

Run in Chrome:

```bash
flutter run -d chrome --web-port 5390
```

Build a release:

| Target | Command | Output |
| --- | --- | --- |
| Android | `flutter build apk --release` | `build/app/outputs/flutter-apk/app-release.apk` |
| Web | `flutter build web --release --no-web-resources-cdn` | `build/web` |
| iOS | `flutter build ios --release` | Requires macOS and a signing team |

Serve the finished web build at `http://localhost:5390`:

```bash
python tool/serve_web.py
```

Check the code and run the tests:

```bash
flutter analyze
flutter test
```

**A first tour**

1. Choose your field, level and skills, then start with the example activity.
2. Open **Search**, choose **Jobs** and add one to your pipeline.
3. Open **Pipeline**, then hold and drag a card to its next stage.
4. Open **Tasks** and work through the queue.
5. Open **Colours** from the menu and turn the wheel.

## Project Structure

```text
jobflux/
├── android/  ios/  web/     Platform projects
├── assets/fonts/            Funnel Display, Funnel Sans and their licence
├── docs/screenshots/        Images used in this file
├── lib/
│   ├── main.dart            Entry point
│   ├── app.dart             Providers and theme
│   ├── router.dart          Routes
│   ├── core/                Palette, theme, formats
│   ├── data/                Directory, example activity, storage
│   ├── domain/              Models and product rules
│   ├── features/            Screens and sheets
│   ├── state/               Workspace, theme, search
│   └── widgets/             Shared components
├── test/                    Rules, user flows and layouts
└── tool/                    Fonts, icons, screenshots, local web server
```

## Configuration

The app needs no keys, accounts or environment files.

**Inside the app**

| Setting | Where |
| --- | --- |
| Name used to sign emails | Settings |
| Match score and its weights | Settings, Match score |
| Colours and light or dark mode | Colours |
| Monthly contact budget (50 by default; an email uses 1, a phone number 2) | Settings |

**In the code**

| What | File |
| --- | --- |
| Default palette and ready-made sets | `lib/core/palette.dart` |
| Companies, people and jobs | `lib/data/directory.dart` |
| Example activity | `lib/data/sample_workspace.dart` |
| Email drafts | `lib/domain/writer.dart` |
| Score rules | `lib/domain/scoring.dart` |
| Android application ID and signing | `android/app/build.gradle` |

> The Android release build is signed with the debug key. Add your own signing key before publishing to a store.

## Screenshots & Preview

These images are drawn from the application's own widgets by `tool/screens_test.dart`, using the example activity.

| Welcome | Home | Search |
| --- | --- | --- |
| <img src="docs/screenshots/welcome.png" width="240" alt="Welcome page with the JOBFLUX mark"> | <img src="docs/screenshots/home.png" width="240" alt="Home page with the pipeline band and today's tasks"> | <img src="docs/screenshots/search.png" width="240" alt="Search results with match scores"> |

| Person | Pipeline | Sequence |
| --- | --- | --- |
| <img src="docs/screenshots/person.png" width="240" alt="A contact page"> | <img src="docs/screenshots/pipeline.png" width="240" alt="The pipeline board"> | <img src="docs/screenshots/sequence.png" width="240" alt="The steps of a sequence"> |

| Task queue | Email writer | Call |
| --- | --- | --- |
| <img src="docs/screenshots/queue.png" width="240" alt="One task card in the queue"> | <img src="docs/screenshots/write.png" width="240" alt="The email writer"> | <img src="docs/screenshots/call.png" width="240" alt="The call page"> |

| Interview | Analytics | Assistant |
| --- | --- | --- |
| <img src="docs/screenshots/interview.png" width="240" alt="An interview with its preparation list"> | <img src="docs/screenshots/analytics.png" width="240" alt="Activity and progress"> | <img src="docs/screenshots/ask_answer.png" width="240" alt="An answer from the assistant"> |

**Colour studio, two other palettes and dark mode**

| Colours | Fig | Harbour | Dark |
| --- | --- | --- | --- |
| <img src="docs/screenshots/colours.png" width="190" alt="The colour wheel"> | <img src="docs/screenshots/fig_home.png" width="190" alt="Home page in the Fig palette"> | <img src="docs/screenshots/harbour_home.png" width="190" alt="Home page in the Harbour palette"> | <img src="docs/screenshots/dark_home.png" width="190" alt="Home page in dark mode"> |

**Wide layout**

<img src="docs/screenshots/wide_home.png" alt="Home page on a wide screen with a side menu">

To draw the images again:

```bash
flutter test tool/screens_test.dart
python tool/readme_shots.py
```

The second command needs the Pillow package (`pip install pillow`).

## Video Presentation

No video presentation is included in the project yet.

## Performance & Optimization

- **Scores are remembered** and worked out again only when the data behind them changes.
- **Long search results are built as they scroll** into view.
- **Drawings are code, not images.** The logo, marks, charts and band are painted and stay sharp at any size.
- **Colour changes are saved once**, when the drag ends, while the preview follows the finger.
- **Fonts are cut down** to the characters needed, and unused icons are removed from release builds.
- **Few dependencies:** five packages besides Flutter itself.

## Responsive Design

| Width | Layout |
| --- | --- |
| Below 900 px | One column, bottom navigation and a menu |
| 900 px and above | Side menu and multi-column pages |

The screens are tested automatically for overflow at four sizes, each with the example activity and with an empty workspace:

| Test | Size | Text scale |
| --- | --- | --- |
| Small phone | 320 × 640 | 160% |
| Phone | 390 × 844 | 100% |
| Tablet | 820 × 1180 | 130% |
| Desktop | 1280 × 800 | 100% |

## Security

- **Local by design.** There is no account, server, analytics or advertising. Work is kept on the device.
- **No internet permission** is requested by the Android release build.
- **Nothing leaves by itself.** Emails open in the user's own mail app, and calls in the phone app.
- **Hidden details stay hidden.** CSV exports leave out emails and phone numbers that were never opened.
- **Safe exports.** CSV cells that could run as spreadsheet formulas are neutralised.
- **Damaged storage is kept aside.** If saved data cannot be read, the app starts fresh and keeps a copy of the original text.

**Known limits.** Data is stored without encryption, so its protection depends on the device. The web version may download Flutter's default fallback font from Google Fonts.

## Future Improvements

- Connect a real source of companies and jobs.
- Add optional sync between devices through `WorkspaceStore`.
- Encrypt the local data.
- Send notifications for tasks and interviews.
- Restore a workspace from its JSON export.
- Translate the interface into other languages.
- Verify the iOS version on Apple hardware.

## Author

Dhia Eddine Saied - Full Stack Developer and UI/UX Designer

* GitHub: [@dhiasaied](https://github.com/dhiasaied)
* LinkedIn: [saied-dhia](https://www.linkedin.com/in/saied-dhia)
* TikTok: [@devdhia](https://www.tiktok.com/@devdhia)

## License

© Dhia Eddine Saied — All Rights Reserved.
