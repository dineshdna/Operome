# Operome

Native iOS surgical logbook for neurosurgery residents — SwiftUI, MVVM, SwiftData.

## Open & Run

1. Open `Operome.xcodeproj` in Xcode 16+
2. Select an iPhone simulator (iOS 17+)
3. Press **Run** (⌘R)

Demo cases, procedures, and consultants seed automatically on first launch.

## What’s Included

- **Home dashboard** — OT totals, category mix, role exposure, Charts
- **Add / edit case** — full operative fields, specialty chips, voice-to-text learning notes
- **Quick emergency** — fast trauma entry path
- **Timeline** — chronological OT log with swipe actions
- **Analytics** — heat map, monthly/yearly volume, consultant/procedure/role breakdowns
- **Search & filters** — diagnosis, procedure, consultant, hospital, role, complications
- **Statistics & portfolio** — ACGME-style summaries, consultant signature lines
- **Export** — PDF, CSV, Excel-compatible CSV
- **Backup** — local JSON backup with file protection
- **Notifications** — daily / weekly / monthly reminders
- **Procedure database** — seeded neurosurgical procedures + custom entries

## Architecture

```
Views  →  ViewModels (AppStore / CaseEditor)  →  CaseRepositoryProtocol
                                                    ├─ SwiftDataCaseRepository (local)
                                                    └─ FirebaseCaseRepository (stub)
```

SwiftData models stay behind DTOs so CloudKit or Firebase can plug in later without rewriting UI.

## Requirements

- Xcode 16+
- iOS 17+
- Microphone / Speech / Photos permissions for dictation and attachments
