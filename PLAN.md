# Memory Atlas Diary (Android + iOS)
A private, beautiful **diary** where entries become an explorable **atlas of moments**. You capture a day (text + mood + photos + tiny symbol/sketch) and the app grows an abstract world that helps you *remember*, not just *record*.

---

## 0) Product Vision (Diary-first)

### What it is
A **diary** you don’t scroll — you **wander**.  
Each diary entry becomes a “memory node” placed into an evolving abstract atlas. Clusters form naturally (themes, moods, recurring people/objects), and the map becomes your personal “memory landscape”.

### Core promise
- **Capture is easy**
- **Browsing is delightful**
- **Your data is safe (backup-first)**
- **Your privacy is respected**
- **Grouping becomes smarter over time (optional AI)**

### What it’s NOT
- Not a social network
- Not a mood tracker that nags you
- Not a “timeline list” as the primary interface (a timeline exists as a secondary view)

---

## 1) MVP Scope (Shippable, Mobile)

### MVP includes
- **Diary Entries**
  - date/time (occurredAt + createdAt)
  - mood (valence + arousal, plus optional label)
  - title (optional)
  - body text (markdown-lite)
  - “objects” / tags (free text + tag chips)
  - symbol: glyph OR doodle
  - **photos** (multiple per entry)
- **Atlas View** (primary)
  - abstract world with nodes (entries)
  - clustering into regions
  - pan/zoom, hover/press preview, tap for details
- **Timeline View** (secondary)
  - chronological list/calendar for quick retrieval
- **Search & Filter**
  - full-text search (title/body/tags)
  - filter by mood area (2D)
  - filter by date range
  - tag filters
- **Backup-first data safety**
  - automatic local backups
  - one-tap export backup file
  - import/restore
  - optional cloud backup (Google Drive / iCloud) if feasible in MVP2
- **AI-powered grouping (optional, privacy-respecting)**
  - semantic clustering / “themes”
  - suggested tags / highlights (opt-in)
- **Beautiful design**
  - curated palettes, gentle motion, high-quality typography, calming UI

### MVP excludes (post-MVP)
- Multi-device live sync (beyond backup/restore)
- Collaboration
- Shared journals
- Heavy AI features (long summaries, “chat with your diary”) unless you explicitly want it

---

## 2) Platform & Tech Stack (Android + iOS)

### Recommended stack: **Flutter**
Why:
- True Android + iOS support with one codebase
- Excellent custom rendering for a beautiful atlas (Canvas / CustomPainter / shaders)
- Great performance for pan/zoom visuals
- Mature ecosystem for local storage, encryption, background tasks, and file export

Core packages (examples; finalize during implementation):
- Local DB: `drift` (SQLite) or `isar` (fast local DB). Prefer **SQLite + drift** for reliability and backup/export clarity.
- Images: `image` (processing), `photo_manager` (gallery access), `path_provider`
- Encryption: `cryptography` (+ secure key storage via `flutter_secure_storage`)
- Backup: `archive` (zip), platform share sheets
- Search: SQLite FTS5 (via drift) or local index
- AI embeddings (optional):
  - On-device: `onnxruntime` (if available) or platform ML (Android NNAPI, iOS CoreML) in MVP2+
  - Or optional remote inference (user-supplied endpoint) with strict opt-in

> If you prefer web tech, React Native can work, but Flutter is generally better for a “beautiful, canvas-driven atlas”.

---

## 3) Data Safety: Backup Mechanism (Non-negotiable)

### Design rule: **Every write is recoverable**
We assume devices can be lost, apps can crash, users can make mistakes.

#### Data storage layout (local)
- SQLite database: `memory_atlas.db`
- Photo originals copied into app-controlled storage:
  - `app_data/photos/<entryId>/<photoId>.jpg`
- Generated thumbnails:
  - `app_data/thumbs/<photoId>.jpg`
- Doodles as SVG:
  - stored in DB as text OR `app_data/doodles/<entryId>.svg`

#### Backup format (single file)
Export a single file, e.g.:
- `MemoryAtlasBackup_YYYY-MM-DD.mab` (a zip archive)
Contains:
- `db.sqlite`
- `photos/` (originals or optionally “optimized originals”)
- `thumbs/` (optional, can be regenerated)
- `manifest.json` (version, counts, checksum list)

#### Automatic backups
- Rolling backups, e.g. keep last 10:
  - `app_data/backups/auto/`
- Trigger:
  - once per day OR after N changes (debounced)
- Backup method:
  - use SQLite safe backup approach:
    - either SQLite online backup API (preferred) or
    - checkpoint WAL + copy consistent snapshot

#### Integrity checks
- Each backup includes SHA-256 checksums for:
  - DB file
  - each photo
- On restore, validate checksums and show a clear report.

#### Restore options
- “Restore replaces current diary” (MVP)
- “Import merges” (MVP2+)

#### Optional safety features (MVP2)
- End-to-end encrypted backups with password:
  - encrypt zip with AES-GCM
  - key derived from user password via PBKDF2/Argon2 (depending on library availability)

#### Optional cloud backup (MVP2)
- Android: Google Drive App Folder
- iOS: iCloud Drive / Files app integration
- Keep the model simple:
  - upload latest `.mab`, keep last N versions

**MVP acceptance criteria for backup**
- User can export a backup and restore it on a fresh install without data loss.
- Backups are versioned and validated.
- The app warns if automatic backup hasn’t run for too long.

---

## 4) Diary Entry Model (Canonical)

### Entry
```json
{
  "id": "uuid",
  "createdAt": "2026-01-22T12:00:00Z",
  "occurredAt": "2026-01-21T18:30:00Z",
  "title": "Snow walk",
  "body": "Nyla laughed at the snow crunch.",
  "mood": { "valence": 0.7, "arousal": 0.3, "label": "Calm" },
  "tags": ["winter", "family"],
  "objects": ["snow", "laughter"],
  "symbol": { "type": "glyph", "glyphId": "spark", "doodleSvg": null },
  "photos": [
    { "id": "uuid", "path": "photos/<entryId>/<photoId>.jpg", "thumbPath": "thumbs/<photoId>.jpg", "width": 3024, "height": 4032 }
  ],
  "atlas": { "x": 123.4, "y": -56.7, "clusterId": "uuid" }
}

Cluster

{
  "id": "uuid",
  "label": "Winter Calm",
  "centroid": { "x": 10, "y": 20 },
  "memberIds": ["entryId1", "entryId2"],
  "style": { "palette": "mist", "regionType": "island" }
}


⸻

5) How memories are grouped (Clustering)

Baseline grouping (non-AI, always available)

We group entries into clusters using a similarity score built from:
	1.	Mood similarity

	•	distance in (valence, arousal)

	2.	Time proximity

	•	entries close in time are more likely to cluster

	3.	Tags/objects overlap

	•	Jaccard similarity on tags + object keywords

Overall similarity:
sim = wMood*(1 - moodDist) + wTags*tagSim + wTime*timeWeight

MVP weights:
	•	wMood = 0.40
	•	wTags = 0.40
	•	wTime = 0.20

Clustering algorithm (MVP, incremental and stable):
	•	When adding/updating an entry:
	1.	compute similarity to nearby clusters (by centroid + tag index)
	2.	assign to best cluster if sim > threshold
	3.	else create a new cluster
	•	Run a local relaxation for that cluster to place nodes nicely.

This ensures:
	•	The map doesn’t reshuffle completely when adding one entry.
	•	Clusters feel consistent and understandable.

⸻

6) AI-powered grouping (cool + optional)

Goal

Make the atlas cluster by meaning, not just tags:
	•	“family trips”
	•	“work stress weeks”
	•	“board game nights”
	•	“quiet mornings”

What AI does (opt-in)
	•	compute embeddings for entry text (title + body + tags)
	•	optionally include image embeddings for photos (post-MVP)
	•	cluster using embedding similarity
	•	suggest cluster labels and tags

Privacy-first modes
	1.	Off (default)
	2.	On-device AI (preferred if feasible)
	3.	Remote AI (explicit opt-in)
	•	user can provide their own endpoint/API key
	•	clear warning: “text may leave device”

MVP AI implementation plan
	•	Start with text embeddings only
	•	Use a compact model (e.g., MiniLM-like) converted to ONNX/CoreML where possible
	•	Store embeddings locally in DB
	•	Recompute embeddings only for changed entries
	•	Clustering:
	•	incremental k-means-like or agglomerative within a window
	•	or DBSCAN on embedding space for organic clusters
	•	Label suggestion (lightweight):
	•	pick top keywords/tags within cluster
	•	optionally LLM (remote-only) for prettier labels

Important UX
	•	The atlas should feel magical but not creepy:
	•	show “Why grouped?”: “Similar mood + similar words: ‘snow’, ‘walk’, ‘family’”
	•	allow manual overrides: move entry to another cluster

⸻

7) Atlas Layout & Visual Metaphor (Beautiful by design)

Visual direction
	•	Calm, dreamy, tactile
	•	Subtle parallax, paper/grain textures, gentle motion
	•	Emphasis on typography and whitespace

Rendering approach (Flutter)
	•	CustomPainter + gesture detectors for pan/zoom
	•	Nodes:
	•	symbol thumbnail (glyph/doodle)
	•	halo ring colored by mood
	•	photo indicator (small stack icon)
	•	Regions:
	•	“islands” as soft blobs around cluster members
	•	blur/feather edges + mild grain
	•	Motion:
	•	gentle drift (optional)
	•	“settle” animation when adding an entry

Mood → palette mapping
	•	valence: hue shift cool→warm
	•	arousal: saturation/brightness
	•	older entries: slightly lower contrast (optional toggle)

Photo support in atlas
	•	Show as:
	•	node includes tiny photo thumbnail ring OR
	•	photo appears in preview tooltip/drawer immediately
	•	Photos never block interaction; thumbnails are cached.

⸻

8) UI/UX (Diary ergonomics)

Primary screens
	1.	Atlas (home)
	2.	Entry Drawer (details)
	3.	New Entry (capture flow)
	4.	Timeline (calendar/list)
	5.	Search & Filters
	6.	Backup & Restore
	7.	Settings (theme, motion, AI)

New Entry flow (designed for daily use)
	•	Start with:
	•	mood pad
	•	title (optional)
	•	body (optional)
	•	add photos
	•	Then:
	•	tags/objects
	•	symbol (glyph/doodle)
	•	“Save” places entry into atlas with a satisfying animation.

Photo handling UX
	•	Add photos from camera or library
	•	On import:
	•	create an optimized copy for app storage
	•	generate thumbnails
	•	keep original orientation, store metadata
	•	In entry:
	•	photo carousel
	•	tap to full-screen view

⸻

9) Implementation Milestones (Mobile-first)

Milestone 1 — Project skeleton + Local DB
	•	Flutter app skeleton
	•	SQLite schema with drift
	•	CRUD entries
	•	photo ingestion pipeline (copy + thumbnail)
Acceptance:
	•	Create/edit/delete entry + add photos; persists.

Milestone 2 — Timeline + Search
	•	timeline list/calendar
	•	full text search (FTS5 if possible)
	•	tag filters
Acceptance:
	•	diary works even without atlas.

Milestone 3 — Atlas rendering (nodes + pan/zoom)
	•	render nodes from stored positions
	•	hover/press preview, tap drawer
Acceptance:
	•	smooth navigation with 200+ entries.

Milestone 4 — Clustering + incremental placement
	•	baseline similarity (mood/tags/time)
	•	assign clusters and compute regions
	•	local relaxation placement
Acceptance:
	•	clusters are stable and feel “right”.

Milestone 5 — Regions (islands) + polish
	•	soft blobs per cluster
	•	palette mapping
	•	add “drift mode” toggle
Acceptance:
	•	atlas looks beautiful and calming.

Milestone 6 — Backup-first system (MVP critical)
	•	automatic local rolling backups
	•	manual export .mab
	•	restore flow with integrity validation
Acceptance:
	•	restore on fresh install works reliably.

Milestone 7 — AI grouping (opt-in)
	•	implement text embeddings (if feasible on-device)
	•	semantic clustering and “why grouped” explanations
	•	manual override: move entry between clusters
Acceptance:
	•	AI mode creates noticeably better clusters and remains private/transparent.

⸻

10) Backup Acceptance Checklist (Must pass)
	•	Automatic backups exist and rotate
	•	Manual export creates a single file with manifest + checksums
	•	Restore validates checksums and reports results
	•	Restore on fresh install reproduces entries + photos correctly
	•	App warns if backups are stale or failing

⸻

11) Post-MVP Ideas (Optional)
	•	Encrypted backups (password)
	•	Optional cloud backups (Drive/iCloud)
	•	Photo semantic clustering (on-device image embeddings)
	•	“Year constellation” view (auto-generated highlight map)
	•	Printable “Atlas poster” export (PDF)

⸻

12) MVP Definition of Done
	•	Diary is pleasant to use daily
	•	Photos are supported robustly
	•	Atlas is the main browsing experience
	•	Backups are reliable and easy
	•	AI grouping is optional and transparent
	•	Design feels intentionally beautiful (not utilitarian)
