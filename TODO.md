# TODO — Memory Atlas Diary Implementation

This checklist tracks implementation progress. Each milestone must be completed in order.
See `PLAN.md` for product vision and `CLAUDE.md` for architecture rules.

---

## Milestone 1 — Project Skeleton + Local DB ✅ COMPLETE

### 1.1 Flutter Project Setup
- [x] Create Flutter project (`flutter create --org com.memoryatlas diary_atlas`)
- [x] Configure `pubspec.yaml` with core dependencies:
  - [x] `drift` + `drift_dev` + `sqlite3_flutter_libs` (SQLite)
  - [x] `uuid` (ID generation)
  - [x] `path_provider` (file paths)
  - [x] `image` (photo processing)
  - [x] `photo_manager` (gallery access)
  - [x] `archive` (ZIP for backups)
  - [x] `crypto` (checksums)
- [x] Set up folder structure per CLAUDE.md:
  ```
  lib/
    data/
    domain/
    atlas/
    ai/
    backup/
    ui/
  ```
- [x] Configure analysis_options.yaml (strict mode)
- [x] Add .gitignore for Flutter

### 1.2 Domain Layer (No Flutter imports)
- [x] Create `lib/domain/entry.dart`
  - [x] Entry class (immutable)
  - [x] Mood value object (valence, arousal, label)
  - [x] Photo value object (id, path, thumbPath, dimensions)
  - [x] Symbol value object (type: glyph | doodle, data)
- [x] Create `lib/domain/cluster.dart`
  - [x] Cluster class (immutable)
  - [x] ClusterStyle value object (palette, regionType)

### 1.3 Database Layer (drift + SQLite)
- [x] Create `lib/data/db.dart`
  - [x] Define drift database class
  - [x] Enable WAL mode
  - [x] Configure FTS5 for full-text search
- [x] Create `lib/data/tables/entries_table.dart`
- [x] Create `lib/data/tables/photos_table.dart`
- [x] Create `lib/data/tables/clusters_table.dart`
- [x] Create `lib/data/migrations/` structure
  - [x] Initial schema migration (v1)
- [x] Create `lib/data/repositories/entry_repository.dart`
  - [x] create(Entry)
  - [x] update(Entry)
  - [x] delete(id)
  - [x] getById(id)
  - [x] getAll()
  - [x] watchAll() (stream)

### 1.4 Photo Pipeline
- [x] Create `lib/data/services/photo_service.dart`
  - [x] copyPhotoToAppStorage(sourcePath) → storedPath
  - [x] generateThumbnail(originalPath) → thumbPath
  - [x] deletePhoto(id) (removes original + thumb)
- [x] Set up directory structure on first run:
  - [x] `app_data/photos/`
  - [x] `app_data/thumbs/`
  - [x] `app_data/doodles/`
  - [x] `app_data/backups/auto/`
  - [x] `app_data/backups/manual/`

### 1.5 Basic App Shell
- [x] Create `lib/main.dart` with database initialization
- [x] Create placeholder screens:
  - [x] `lib/ui/diary/diary_screen.dart` (entry list)
  - [x] `lib/ui/diary/entry_editor_screen.dart`
  - [x] `lib/ui/atlas/atlas_screen.dart` (placeholder)
  - [x] `lib/ui/settings/settings_screen.dart` (placeholder)
- [x] Set up basic navigation (bottom nav or drawer)

**Acceptance:** Create/edit/delete entry with photos; data persists across app restart.

---

## Milestone 2 — Timeline + Search ✅ COMPLETE

### 2.1 Timeline View
- [x] Create `lib/ui/diary/timeline_screen.dart`
  - [x] Chronological list view (newest first)
  - [x] Group by date headers
  - [x] Entry card component (title, mood indicator, photo count, tags)
- [x] Create `lib/ui/diary/calendar_view.dart`
  - [x] Month grid with entry indicators
  - [x] Tap date to filter list
- [x] Add toggle between list/calendar views

### 2.2 Full-Text Search (FTS5)
- [x] Add FTS5 virtual table in drift schema
  - [x] Index: title, body, tags
- [x] Search integrated into entry_repository.dart
  - [x] search(query) → List<Entry>
  - [x] getFiltered(FilterCriteria) → List<Entry>
- [x] Create `lib/ui/diary/search_screen.dart`
  - [x] Search input with debounce
  - [x] Results list with highlighted matches
  - [x] Empty state / no results state

### 2.3 Filters
- [x] Create `lib/domain/filter.dart`
  - [x] FilterCriteria class (dateRange, moodArea, tags)
  - [x] DateRange with presets (today, week, month)
  - [x] MoodArea with quadrants (happy, calm, sad, anxious)
- [x] Add filter UI to timeline:
  - [x] Date range picker (presets + custom)
  - [x] Mood area selector (quadrant picker)
  - [x] Tag multi-select
- [x] Update repository to accept FilterCriteria
- [x] Filter chips with clear functionality

**Acceptance:** Diary is fully usable without atlas. Search and filters work correctly.

---

## Milestone 3 — Atlas Rendering (Nodes + Pan/Zoom) ✅ COMPLETE

### 3.1 Atlas Data Layer
- [x] Add atlas fields to Entry: x, y, clusterId (already in schema)
- [x] Create `lib/atlas/atlas_state.dart`
  - [x] AtlasState (entries with positions, clusters, viewport)
  - [x] AtlasViewport (center, zoom, bounds)
  - [x] AtlasNode (extracted node data for rendering)

### 3.2 Atlas Renderer
- [x] Create `lib/atlas/renderer.dart`
  - [x] AtlasPainter extends CustomPainter
  - [x] Render nodes at (x, y) positions
  - [x] Node visual: emoji + mood halo + photo indicator
- [x] Implement viewport transforms (world ↔ screen coordinates)
- [x] Optimize paint loop (pre-allocated paints, static helpers)

### 3.3 Gesture Handling
- [x] Create `lib/ui/atlas/atlas_view.dart`
  - [x] Pan gesture → viewport translation
  - [x] Pinch zoom → viewport scale
  - [x] Tap detection → node hit testing
  - [x] Long press → preview tooltip
- [x] Implement momentum/deceleration animation
- [x] Clamp zoom to reasonable bounds (0.1x - 5.0x)

### 3.4 Node Interaction
- [x] Create `lib/ui/atlas/entry_drawer.dart`
  - [x] Slide-up drawer with entry details
  - [x] Photo carousel (placeholder)
  - [x] Edit button
  - [x] Mood visualization map
- [x] Tap node → open drawer
- [x] Zoom controls in app bar

### 3.5 Performance
- [x] Implement spatial index (`lib/atlas/spatial_index.dart`)
  - [x] Grid-based spatial partitioning
  - [x] O(visible cells) visibility queries
- [x] Level-of-detail rendering:
  - [x] Full detail (zoom > 0.4): emoji, halo, photo indicator
  - [x] Simplified (zoom > 0.15): colored circles with border
  - [x] Dots (zoom > 0.05): tiny colored dots
  - [x] Hidden (zoom < 0.05): zoom hint message

**Acceptance:** Smooth pan/zoom navigation with 200+ nodes. Tap to view details works.

---

## Milestone 4 — Clustering + Incremental Placement ✅ COMPLETE

### 4.1 Similarity Computation
- [x] Create `lib/atlas/similarity.dart`
  - [x] moodDistance(m1, m2) → [0, 1]
  - [x] tagSimilarity(t1, t2) → Jaccard coefficient
  - [x] timeProximity(d1, d2) → exponential decay (14-day half-life)
  - [x] combinedSimilarity(e1, e2) → weighted sum (60% tags, 25% mood, 15% time)
  - [x] Tag overlap bonus (1.3x multiplier)

### 4.2 Baseline Clustering Algorithm
- [x] Create `lib/atlas/clustering.dart`
  - [x] assignToCluster(newEntry, existingClusters)
  - [x] Assign to best cluster if sim > 0.55 threshold
  - [x] Create new cluster if no good match
  - [x] Update cluster centroid on assignment
- [x] Ensure determinism (seeded RNG with entry ID hash)
- [x] Ensure stability (incremental, no full reshuffle)

### 4.3 Layout Algorithm
- [x] Create `lib/atlas/layout.dart`
  - [x] placeNewEntry(entry, cluster) → (x, y)
  - [x] Place near cluster centroid with spacing (60px min)
  - [x] Avoid overlap with existing nodes
  - [x] Golden ratio spiral fallback
- [x] Implement local relaxation (force-directed within cluster)
- [x] Store computed positions in database via PlacementService

### 4.4 Cluster Management
- [x] Create `lib/data/repositories/cluster_repository.dart`
  - [x] CRUD for clusters
  - [x] findClusterForEntry(entryId)
  - [x] rebuildAllClusters() via PlacementService
- [x] Add cluster label generation (most common tag among members)

**Acceptance:** New entries are placed into sensible clusters. Clusters are stable across edits.

---

## Milestone 5 — Regions (Islands) + Visual Polish ✅ COMPLETE

### 5.1 Region Rendering
- [x] Create `lib/atlas/regions.dart`
  - [x] computeRegionPath(cluster) → Path
  - [x] Convex hull with organic blob smoothing
  - [x] Super-smooth cubic bezier curves for soft edges
- [x] Add region layer to AtlasPainter (draw behind nodes)
- [x] Region fills with soft glow effect

### 5.2 Mood → Palette Mapping
- [x] Create `lib/atlas/palettes.dart`
  - [x] AtlasPalette.fromMood(valence, arousal) → warm color scheme
  - [x] Valence: lavender (negative) → coral/gold (positive)
  - [x] Arousal: desaturated/soft → saturated/vibrant
- [x] Apply palette to node halos and fills
- [x] Apply palette to region rendering
- [x] Mood-based node coloring at all zoom levels

### 5.3 Visual Polish
- [x] Multi-layer parallax background (gradient, caustics, particles, vignette)
- [x] Node shadows (soft glassmorphism style)
- [x] Entry age → patina effect (warmer, softer colors)
- [x] Node size variation based on content (photos, body length)
- [x] Light rays effect for atmospheric warmth
- [x] Custom typography (Playfair Display, Lora, DM Sans)
- [x] Warm amber/coral color palette

### 5.4 Motion & Animation
- [x] Caustic light animation in background
- [x] Floating particles with parallax
- [x] Smooth momentum/deceleration on pan
- [x] flyTo() animation for centering on nodes
- [ ] Gentle ambient drift (optional) - not implemented
- [ ] "Reduce motion" preference toggle - not implemented

### 5.5 Accessibility
- [ ] Detect system "reduce motion" setting - not implemented
- [ ] Disable drift/animations when enabled - not implemented
- [x] Ensure color palettes remain legible (warm palette)
- [x] Add semantic labels for screen readers (in atlas_view.dart)

**Acceptance:** Atlas looks beautiful and calming. Animations are smooth and optional.

---

## Milestone 6 — Backup System (MVP Critical) ✅ COMPLETE

### 6.1 Backup Core
- [x] Create `lib/backup/exporter.dart`
  - [x] exportBackup() → File (.mab)
  - [x] Checkpoint WAL before export
  - [x] Copy db.sqlite, photos/, thumbs/, doodles/
  - [x] Generate manifest.json with checksums
  - [x] Create ZIP archive
- [x] Create `lib/backup/integrity.dart`
  - [x] computeChecksum(file) → SHA-256
  - [x] validateManifest(manifest, files) → ValidationResult

### 6.2 Automatic Backups
- [x] Create `lib/backup/backup_service.dart`
  - [x] Schedule: once per 24h OR after N changes (10 changes, 5min debounce)
  - [x] Store in `backups/auto/`
  - [x] Rolling retention: keep last 10
  - [x] Delete oldest when limit exceeded
- [x] Track "changes since last backup" counter
- [x] Run backup on app start via checkAndBackup()
- [x] Entry repository wired to recordChange() on create/update/delete

### 6.3 Manual Export
- [x] Backup UI integrated into `lib/ui/settings/settings_screen.dart`
  - [x] "Export Backup" button
  - [x] Progress indicator during export
  - [x] Share sheet to save file
- [x] Generate filename: `MemoryAtlasBackup_YYYY-MM-DD_HHMM.mab`

### 6.4 Restore Flow
- [x] Create `lib/backup/importer.dart`
  - [x] restoreBackup(file) → RestoreResult
  - [x] Validate checksums before restore
  - [x] Replace current database and files
  - [x] Report: success / partial / failed
- [x] Create restore UI:
  - [x] File picker for .mab
  - [x] Checksum validation status
  - [x] Confirmation dialog (destructive action)
  - [x] Restore progress
  - [x] Result report dialog

### 6.5 Safety & Monitoring
- [x] Backup monitoring in `lib/backup/backup_service.dart`
  - [x] Track last successful backup time
  - [x] areBackupsStale() warns if backup is >7 days old
- [x] Add backup status to settings screen (last backup time)
- [x] Stale backup warning banner with "Backup now" button

**Acceptance:**
- [x] Export creates valid .mab file
- [x] Restore on fresh install reproduces all entries + photos
- [x] Automatic backups run and rotate correctly
- [x] App warns if backups are stale

---

## Milestone 7 — AI Grouping (Opt-in) ✅ COMPLETE

### 7.1 Settings & Privacy
- [x] Add AI toggle to settings (default: off)
- [x] Add AI mode selector:
  - [x] Off (baseline clustering only)
  - [x] On-device (if available)
  - [x] Remote (explicit opt-in with warning)
- [x] Store preference securely (SharedPreferences)
- [x] Consent dialog for remote mode
- [x] OpenAI API key configuration UI

### 7.2 Text Embeddings
- [x] Create `lib/ai/embeddings.dart`
  - [x] computeEmbedding(text) → List<double>
  - [x] On-device: TF-IDF based embeddings (128-dim)
  - [x] Remote: OpenAI text-embedding-3-small (1536-dim)
- [x] Store embeddings in database (entry.embedding field)
- [x] Recompute only for changed entries (via ai_clustering.dart computeMissingEmbeddings)

### 7.3 AI Clustering
- [x] Create `lib/ai/ai_clustering.dart`
  - [x] AiClusterResult with confidence, explanation
  - [x] Cosine similarity for embedding comparison
  - [x] Integration with PlacementService (baseline clustering always active)
- [x] Baseline clustering works standalone; AI enhances when enabled

### 7.4 Explainability
- [x] Store "why grouped" data per entry (GroupingExplanation in Entry model):
  - [x] Similar entries
  - [x] Common themes
  - [x] Reason text
- [x] Create `lib/ui/atlas/why_grouped_sheet.dart`
  - [x] Show explanation when user asks
  - [x] "Similar entries: X, Y, Z"
  - [x] "Common themes: winter, family"

### 7.5 Manual Override
- [x] manualClusterOverride flag in Entry model
- [x] Add "Move to cluster" action in entry drawer
- [x] Show available clusters + "Create new"
- [x] Persist override; don't auto-reassign (via setManualClusterOverride)

**Acceptance:**
- [x] Baseline clustering works well; AI enhancement is opt-in
- [x] User can understand why entries are grouped (WhyGroupedSheet)
- [x] Manual override always wins (manualClusterOverride flag)
- [x] AI can be completely disabled (settings work)

---

## Post-MVP (Future)

- [x] "Year constellation" highlight view (spiral galaxy layout, mood-colored stars, twinkle animation)
- [x] Printable atlas poster export (PDF) - spiral layout, multiple styles (colorful/minimal/warm), paper sizes
- [x] Import/merge mode (vs replace-only)
- [x] Personal entries flag - mark entries as personal to hide from widgets
- [x] Widget for home screen (Android complete, iOS requires Xcode widget extension setup)
- [ ] Nicer design

---

## Quality Checklist (Before Release)

### Data Safety
- [ ] Kill app mid-entry → no corruption
- [ ] Restore backup on fresh install → all data intact
- [ ] Large entries with many photos don't freeze UI
- [ ] Backup checksums are validated on restore

### Performance
- [ ] 60fps atlas navigation with 500+ entries
- [ ] Search responds in <200ms
- [ ] Photo thumbnails load progressively
- [ ] Cold start <2s

### Design
- [ ] Follows calm, beautiful aesthetic
- [ ] Reduce motion setting respected
- [ ] Color palettes remain legible
- [ ] Typography is consistent

### Testing
- [ ] Backup → restore roundtrip passes
- [ ] Clustering is deterministic
- [ ] DB migration forward works
- [ ] All CRUD operations tested
