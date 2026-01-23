# CLAUDE.md — Memory Atlas Diary (Android + iOS, Flutter)

You are implementing **Memory Atlas Diary**, a private, local-first **diary** where entries (text + mood + photos + symbols) become an explorable **atlas of memories**.

This file defines:
- architectural decisions
- coding standards
- safety & backup rules
- how to extend the system without breaking trust or beauty

This document is a **source of truth**. If something conflicts with ad-hoc ideas, this wins.

---

## 1) Core Principles (Non-Negotiable)

### 1.1 Diary first, Atlas second
- This is a **diary**.
- The atlas is how memories are *explored*, not how they are *entered*.
- The diary must be usable even if the atlas rendering breaks.

### 1.2 Local-first, backup-first
- Data loss is unacceptable.
- Every write must be recoverable.
- Backups are **automatic**, **versioned**, and **verifiable**.

### 1.3 Beauty over efficiency
- Gentle motion, spacing, typography, and color matter.
- Never add UI just because “it’s useful” if it harms calmness.

### 1.4 AI is optional and explainable
- AI features are **opt-in**.
- Users can always understand *why* memories are grouped.
- Manual override always wins over AI decisions.

---

## 2) Platform & Stack

### App framework
- **Flutter** (Android + iOS)
- One shared codebase, platform-specific integrations only where required.

### Local storage
- SQLite via **drift**
- WAL mode enabled
- FTS5 for full-text search (title/body/tags)

### Filesystem layout (app sandbox)

app_data/
memory_atlas.db
photos/
/.jpg
thumbs/
.jpg
doodles/
.svg
backups/
auto/
manual/

### Rendering
- Atlas: CustomPainter + Canvas
- Pan/zoom via gesture detectors
- No heavy widget trees for the atlas itself

---

## 3) Data Safety & Backup Rules (CRITICAL)

### 3.1 Golden rules
- **Never mutate data without a recovery path**
- **Never delete originals implicitly**
- **Never overwrite backups**

### 3.2 Automatic backups
- Triggered:
  - at most once per 24h
  - OR after N structural changes (debounced)
- Keep last **10** backups (rolling)
- Stored in `backups/auto/`

### 3.3 Backup format
Single file export:  
`MemoryAtlasBackup_YYYY-MM-DD.mab` (ZIP)

Contents:

manifest.json
db.sqlite
photos/
thumbs/
doodles/

`manifest.json` includes:
- app version
- schema version
- counts (entries, photos)
- SHA-256 checksums for every file

### 3.4 Restore behavior
- MVP: **restore replaces current diary**
- Validate checksums before restore
- Show a clear restore report (success / partial / failed)

### 3.5 SQLite safety
- Use SQLite online backup API if possible
- Otherwise:
  - checkpoint WAL
  - copy consistent snapshot
- Never back up a live, uncheckpointed WAL database

---

## 4) Canonical Domain Model

### Entry (Diary Entry)
Required for diary usability even without atlas:
- id
- occurredAt
- createdAt
- title (optional)
- body (optional)
- mood (valence/arousal)
- tags / objects
- photos (0..n)

Atlas-specific fields must be **derived**, not authoritative:
- x, y
- clusterId

### Cluster
- Exists only to support atlas rendering
- Can be regenerated
- Must not own the meaning of an entry

**Rule:** Deleting all clusters must NOT lose diary content.

---

## 5) Atlas & Clustering Architecture

### 5.1 Separation of concerns
- **Diary layer**: entries, photos, text, mood
- **Atlas layer**: positions, clusters, regions
- **AI layer**: suggestions only

No layer may directly mutate another without a clear API boundary.

### 5.2 Baseline clustering (always available)
Used when AI is off.

Similarity sources:
- mood distance
- tag/object overlap
- time proximity

Clustering rules:
- incremental
- stable (no full reshuffle)
- deterministic given same data

### 5.3 AI clustering (opt-in)
- Produces:
  - suggested cluster assignment
  - suggested cluster label
- Must store:
  - explanation data (“similar words: X, Y”)
- Must allow:
  - manual reassignment
  - “ignore AI for this entry”

AI results are **hints**, never truth.

---

## 6) Photos (Diary-grade handling)

### Import rules
- Always copy photos into app storage
- Never rely on external gallery paths
- Generate thumbnails immediately

### Storage
- Originals preserved unless user opts into “optimize storage”
- Thumbnails regenerated if missing

### UI rules
- Photos load progressively
- Atlas never blocks on full-res photos
- Fullscreen photo viewer is isolated from atlas rendering

---

## 7) Atlas Rendering Rules

### Performance
- Target 60fps pan/zoom
- Avoid allocations in paint loop
- Cache layout computations

### Visual language
- Nodes = moments
- Regions = themes
- Motion = subtle, optional

### Accessibility
- “Reduce motion” disables drift/animations
- Color palettes must remain legible

---

## 8) File & Folder Responsibilities

lib/
data/
db.dart
migrations/
domain/
entry.dart
cluster.dart
atlas/
layout.dart
clustering.dart
renderer.dart
ai/
embeddings.dart
ai_clustering.dart
backup/
exporter.dart
importer.dart
integrity.dart
ui/
atlas/
diary/
settings/

Rules:
- `domain/` has **no Flutter imports**
- `atlas/` never touches persistence directly
- `ai/` must be completely disable-able

---

## 9) Coding Standards

### Dart / Flutter
- Prefer immutability for domain objects
- Use explicit types (avoid `dynamic`)
- No business logic in widgets

### Database
- All schema changes require migrations
- Never delete columns in MVP; deprecate instead

### Error handling
- Errors must be user-visible when data safety is involved
- Silent failure is unacceptable for backups/restores

---

## 10) Testing Strategy (Pragmatic)

### Must-have tests
- Backup → restore roundtrip
- Photo import + restore
- Clustering stability (same input → same clusters)
- DB migration forward

### Manual testing checklist
- Kill app mid-entry → no corruption
- Restore backup on fresh install
- Large photo entries don’t freeze UI

---

## 11) How Claude Should Work on This Project

When implementing features:
1. Identify which layer it belongs to:
   - diary
   - atlas
   - AI
   - backup
2. Do **not** mix layers in one change.
3. Prefer additive changes over refactors.
4. If uncertain, choose the **safer**, more boring option.

When adding AI:
- Make it optional
- Make it explainable
- Make it removable

When touching backups:
- Be paranoid
- Add logging
- Test restore immediately

---

## 11.1) CRITICAL: Installing the App (NEVER USE flutter install)

**⚠️ NEVER use `flutter install` - it DELETES ALL USER DATA!**

`flutter install` uninstalls the old app first, which **permanently deletes**:
- The diary database
- All photos
- All internal backups
- All user settings

### Safe install command (ALWAYS USE THIS):

```bash
# Build the APK
flutter build apk --release

# Install WITHOUT deleting data (use adb install -r)
~/Library/Android/sdk/platform-tools/adb install -r build/app/outputs/flutter-apk/app-release.apk
```

The `-r` flag means "replace" - it updates the app while **preserving all user data**.

### Before ANY install, remind the user:
1. Ensure Live Backup is enabled and pointing to an EXTERNAL folder (not app sandbox)
2. Consider creating a manual backup first
3. Verify the backup file exists in the external location

---

## 12) Definition of Done (MVP)

A feature is “done” only if:
- It does not risk diary data
- It works offline
- It respects backup guarantees
- It does not degrade the calm aesthetic
- It can be explained to a non-technical user

---

## 13) Philosophy Reminder

This app is not about data.
It is about **memory, safety, and reflection**.

If a feature makes the diary feel:
- stressful
- loud
- fragile
- or “techy”

…it does not belong here.
