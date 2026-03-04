# MindPen

An iPad journaling app built for Apple Pencil that combines freeform handwriting with AI-powered CBT (Cognitive Behavioral Therapy) feedback.

## Overview

MindPen reads handwritten entries via on-device OCR, tracks emotional patterns and cognitive distortions over time, and delivers weekly and on-demand therapeutic insights through a direct, caring therapist persona powered by Claude.

## Requirements

- **Device:** iPad with Apple Pencil
- **OS:** iPadOS 17.0+
- **Xcode:** 15.0+
- **Swift:** 5.9+
- **Claude API Key** (stored securely in iOS Keychain)

## Architecture

```
Apple Pencil → PencilKit Canvas → PKDrawing (stored in SwiftData)
                                        ↓
                                VisionKit OCR (on-device)
                                        ↓
                                Transcribed text (stored locally)
                                        ↓
                     ┌────────────────────────────────┐
                     │  Claude API (claude-sonnet-4-5) │
                     │  - Weekly analysis (Sunday PM)  │
                     │  - On-demand "Ask Therapist"    │
                     └────────────────────────────────┘
                                        ↓
                                Insights stored locally
```

## Project Structure

```
MindPen/
├── App/
│   ├── MindPenApp.swift          # App entry point, SwiftData container setup
│   └── ContentView.swift         # Root view with navigation logic
├── Models/
│   ├── JournalEntry.swift        # SwiftData model for journal entries
│   ├── TherapistInsight.swift    # SwiftData model for AI insights
│   ├── ActionItem.swift          # SwiftData model for action items
│   └── CognitiveDistortion.swift # Enum of CBT cognitive distortions
├── Views/
│   ├── Canvas/
│   │   ├── CanvasView.swift      # PencilKit UIViewRepresentable wrapper
│   │   ├── PaperTextureView.swift # Warm paper background with ruling lines
│   │   └── ToolbarView.swift     # Floating tool palette
│   ├── Timeline/
│   │   ├── TimelineView.swift    # Archive grid with mood trend strip
│   │   ├── EntryThumbnail.swift  # PKDrawing thumbnail cell
│   │   └── SearchBarView.swift   # Full-text search input
│   ├── Therapist/
│   │   ├── TherapistView.swift   # AI therapist response view
│   │   ├── InsightCardView.swift # Compact insight card for history
│   │   └── ActionItemList.swift  # Checklist with completion tracking
│   └── Insights/
│       ├── InsightsDashboard.swift # Stats overview sheet
│       ├── MoodChartView.swift   # 30/90 day mood line chart
│       └── DistortionChart.swift # Cognitive pattern frequency bars
├── Services/
│   ├── OCRService.swift          # VisionKit + Google Cloud Vision fallback
│   ├── ClaudeAPIService.swift    # Claude API calls + Keychain key management
│   ├── AnalysisScheduler.swift   # BGTask weekly analysis (Sunday 8 PM)
│   └── SearchService.swift       # Full-text search + auto-tagging
├── Resources/
│   └── Assets.xcassets
└── Utilities/
    ├── Extensions.swift          # Date, Color, View, String helpers
    └── Constants.swift           # App-wide constants and configuration
```

## Setup

### 1. Open in Xcode
```bash
open MindPen.xcodeproj
```

### 2. Configure Signing
- Select the MindPen target
- Under Signing & Capabilities, select your development team
- Set a unique bundle identifier if needed

### 3. Add Required Capabilities
In Xcode's Signing & Capabilities tab, add:
- **Background Modes** → Background fetch, Background processing
- **Keychain Sharing** (optional, for API key storage)

The `BGTaskSchedulerPermittedIdentifiers` key (`com.mindpen.weekly-analysis`) is already configured in the build settings.

### 4. Add Your Claude API Key

On first launch, use the Keychain to store your API key. In the app or via a settings screen (to be added), call:

```swift
ClaudeAPIService().saveAPIKey("your-claude-api-key-here")
```

For development, you can temporarily hardcode this in `ClaudeAPIService.loadAPIKey()`.

### 5. Register Background Tasks
In `MindPenApp.swift`, the `AnalysisScheduler.shared.registerBackgroundTask()` is called at launch. To schedule the weekly analysis:

```swift
AnalysisScheduler.shared.scheduleWeeklyAnalysis()
```

### 6. Build and Run on iPad
Select an iPad target (not Simulator — PencilKit requires a real device with Apple Pencil for full functionality).

## Key Technical Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Storage | SwiftData (on-device only) | Privacy-first; no cloud sync |
| OCR | VisionKit primary, Cloud Vision fallback | On-device first; cloud for confidence < 0.7 |
| AI | Claude API (`claude-sonnet-4-5-20250929`) | Best-in-class instruction following for CBT |
| API Key | iOS Keychain | Secure storage; no key in binary |
| Background Analysis | BGProcessingTask | Energy-efficient Sunday night analysis |

## Privacy

All journal data (drawings, transcriptions, insights) is stored exclusively in SwiftData on-device. The only data that leaves the device is transcribed text sent to the Claude API for analysis. No analytics, no cloud sync, no telemetry.

## Implementation Phases

- [x] **Phase 1 — Canvas & Storage:** SwiftData models, PencilKit canvas, day navigation, auto-save
- [x] **Phase 2 — Handwriting Recognition:** VisionKit OCR, debounced processing, cloud fallback
- [x] **Phase 3 — Search & Timeline:** Archive grid view, full-text search, mood trend strip
- [x] **Phase 4 — Claude Integration:** API service, system prompt, on-demand + weekly analysis
- [x] **Phase 5 — Therapist UI:** Letter-style response view, distortion highlighting, action items, connections
- [ ] **Phase 6 — Polish & Testing:** Animations, edge cases, TestFlight build, performance optimization

## Open Questions

1. **Handwriting confidence threshold** — Currently set to 0.7; adjust based on testing
2. **Entry length limits** — Very long entries are truncated at 600 chars for API context; consider smarter summarization
3. **Mood inference** — Currently AI-only; could add optional manual check-in
4. **Notification strategy** — Not implemented yet; consider daily writing reminders
5. **Export** — Future: PDF export of entries and insights
6. **API Key UI** — Need a settings screen for users to enter their Claude API key
