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

## Milestone 4 — Clustering + Incremental Placement

### 4.1 Similarity Computation
- [ ] Create `lib/atlas/similarity.dart`
  - [ ] moodDistance(m1, m2) → [0, 1]
  - [ ] tagSimilarity(t1, t2) → Jaccard coefficient
  - [ ] timeProximity(d1, d2) → decay function
  - [ ] combinedSimilarity(e1, e2) → weighted sum

### 4.2 Baseline Clustering Algorithm
- [ ] Create `lib/atlas/clustering.dart`
  - [ ] incrementalCluster(newEntry, existingClusters)
  - [ ] Assign to best cluster if sim > threshold
  - [ ] Create new cluster if no good match
  - [ ] Update cluster centroid on assignment
- [ ] Ensure determinism (same input → same clusters)
- [ ] Ensure stability (adding one entry doesn't reshuffle all)

### 4.3 Layout Algorithm
- [ ] Create `lib/atlas/layout.dart`
  - [ ] placeNewEntry(entry, cluster) → (x, y)
  - [ ] Place near cluster centroid with spacing
  - [ ] Avoid overlap with existing nodes
- [ ] Implement local relaxation (force-directed within cluster)
- [ ] Store computed positions in database

### 4.4 Cluster Management
- [ ] Create `lib/data/repositories/cluster_repository.dart`
  - [ ] CRUD for clusters
  - [ ] getClusterMembers(clusterId)
  - [ ] rebuildAllClusters() (for recovery)
- [ ] Add cluster label generation (top tags)

**Acceptance:** New entries are placed into sensible clusters. Clusters are stable across edits.

---

## Milestone 5 — Regions (Islands) + Visual Polish

### 5.1 Region Rendering
- [ ] Create `lib/atlas/regions.dart`
  - [ ] computeRegionBoundary(cluster) → Path
  - [ ] Convex hull or blob algorithm
  - [ ] Smooth/feather edges
- [ ] Add region layer to AtlasPainter (draw behind nodes)
- [ ] Region fills with cluster palette

### 5.2 Mood → Palette Mapping
- [ ] Create `lib/atlas/palettes.dart`
  - [ ] moodToPalette(valence, arousal) → ColorScheme
  - [ ] Valence: cool → warm hue
  - [ ] Arousal: saturation/brightness
- [ ] Apply palette to node halos
- [ ] Apply palette to region fills

### 5.3 Visual Polish
- [ ] Add grain/paper texture overlay (subtle)
- [ ] Node shadows (soft, subtle)
- [ ] Entry age → slight desaturation (optional toggle)
- [ ] Animate node "settle" on entry creation

### 5.4 Motion & Animation
- [ ] Create `lib/atlas/drift.dart`
  - [ ] Gentle ambient drift (optional)
  - [ ] Respects "reduce motion" preference
- [ ] Smooth transitions when viewport changes
- [ ] "Fly to cluster" animation

### 5.5 Accessibility
- [ ] Detect system "reduce motion" setting
- [ ] Disable drift/animations when enabled
- [ ] Ensure color palettes remain legible
- [ ] Add semantic labels for screen readers

**Acceptance:** Atlas looks beautiful and calming. Animations are smooth and optional.

---

## Milestone 6 — Backup System (MVP Critical)

### 6.1 Backup Core
- [ ] Create `lib/backup/exporter.dart`
  - [ ] exportBackup() → File (.mab)
  - [ ] Checkpoint WAL before export
  - [ ] Copy db.sqlite, photos/, thumbs/, doodles/
  - [ ] Generate manifest.json with checksums
  - [ ] Create ZIP archive
- [ ] Create `lib/backup/integrity.dart`
  - [ ] computeChecksum(file) → SHA-256
  - [ ] validateManifest(manifest, files) → ValidationResult

### 6.2 Automatic Backups
- [ ] Create `lib/backup/auto_backup_service.dart`
  - [ ] Schedule: once per 24h OR after N changes
  - [ ] Store in `backups/auto/`
  - [ ] Rolling retention: keep last 10
  - [ ] Delete oldest when limit exceeded
- [ ] Track "changes since last backup" counter
- [ ] Run backup on app background (if possible)

### 6.3 Manual Export
- [ ] Create `lib/ui/settings/backup_screen.dart`
  - [ ] "Export Backup" button
  - [ ] Progress indicator during export
  - [ ] Share sheet to save file
- [ ] Generate filename: `MemoryAtlasBackup_YYYY-MM-DD.mab`

### 6.4 Restore Flow
- [ ] Create `lib/backup/importer.dart`
  - [ ] importBackup(file) → RestoreResult
  - [ ] Validate checksums before restore
  - [ ] Replace current database and files
  - [ ] Report: success / partial / failed
- [ ] Create restore UI:
  - [ ] File picker for .mab
  - [ ] Checksum validation status
  - [ ] Confirmation dialog (destructive action)
  - [ ] Restore progress
  - [ ] Result report screen

### 6.5 Safety & Monitoring
- [ ] Create `lib/backup/backup_monitor.dart`
  - [ ] Track last successful backup time
  - [ ] Warn if backup is stale (>48h)
- [ ] Add backup status to settings screen
- [ ] Log all backup operations (for debugging)

**Acceptance:**
- [ ] Export creates valid .mab file
- [ ] Restore on fresh install reproduces all entries + photos
- [ ] Automatic backups run and rotate correctly
- [ ] App warns if backups are stale

---

## Milestone 7 — AI Grouping (Opt-in)

### 7.1 Settings & Privacy
- [ ] Add AI toggle to settings (default: off)
- [ ] Add AI mode selector:
  - [ ] Off (baseline clustering only)
  - [ ] On-device (if available)
  - [ ] Remote (explicit opt-in with warning)
- [ ] Store preference securely

### 7.2 Text Embeddings
- [ ] Create `lib/ai/embeddings.dart`
  - [ ] computeEmbedding(text) → List<double>
  - [ ] On-device: ONNX/CoreML model (if feasible)
  - [ ] Remote: configurable endpoint
- [ ] Store embeddings in database
- [ ] Recompute only for changed entries

### 7.3 AI Clustering
- [ ] Create `lib/ai/ai_clustering.dart`
  - [ ] clusterByEmbeddings(entries) → List<Cluster>
  - [ ] Incremental: add to existing or create new
  - [ ] Generate cluster labels from top keywords
- [ ] Merge AI clusters with baseline (weighted)

### 7.4 Explainability
- [ ] Store "why grouped" data per entry:
  - [ ] Similar words
  - [ ] Similar mood
  - [ ] Time proximity
- [ ] Create `lib/ui/atlas/why_grouped_sheet.dart`
  - [ ] Show explanation when user asks
  - [ ] "Similar entries: X, Y, Z"
  - [ ] "Common themes: winter, family"

### 7.5 Manual Override
- [ ] Add "Move to cluster" action in entry drawer
- [ ] Show available clusters + "Create new"
- [ ] Flag entry as "AI-ignored" if manually moved
- [ ] Persist override; don't auto-reassign

**Acceptance:**
- [ ] AI mode creates noticeably better clusters
- [ ] User can understand why entries are grouped
- [ ] Manual override always wins
- [ ] AI can be completely disabled

---

## Post-MVP (Future)

- [ ] "Year constellation" highlight view
- [ ] Printable atlas poster export (PDF)
- [ ] Import/merge mode (vs replace-only)
- [ ] Widget for home screen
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
