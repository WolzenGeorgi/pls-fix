# pls fix — Native macOS UI Annotation Tool

## Intent & Context

### Warum dieses Tool existiert

Wenn man mit Claude Code im Terminal Frontend entwickelt, fehlt der visuelle Feedback-Loop komplett. Claude Code schreibt SwiftUI/HTML/CSS blind — es kann nicht sehen, was es gebaut hat. Das Ergebnis: generische, hässliche UIs.

**Drawbridge** (https://github.com/breschio/drawbridge) löst das für Web-Apps brilliant: Eine Chrome Extension, mit der man direkt im Browser auf UI-Elemente klickt, Kommentare hinterlässt, Rechtecke zeichnet — und diese Annotationen dann an Claude Code schickt. Das Problem: Es funktioniert nur im Browser, nicht für native macOS Apps (SwiftUI).

**Peekaboo** (https://github.com/steipete/Peekaboo) von Peter Steinberger kann macOS-Fenster screenshotten via ScreenCaptureKit — aber es hat keine Annotation-UI.

**pls fix** schließt diese Lücke: Eine native macOS App, die jedes beliebige Fenster live spiegelt, darauf annotieren lässt (Pins, Rechtecke, Freitext), und die Annotationen strukturiert exportiert, damit Claude Code sie lesen und umsetzen kann.

### Der Workflow

```
┌─────────────────────────────────────┬──────────────────────────────────┐
│                                     │                                  │
│   Terminal (Claude Code)            │   pls fix                        │
│                                     │                                  │
│   $ claude                          │   ┌────────────────────────────┐ │
│   > Mach den Header kleiner         │   │  Live-Mirror des Target-   │ │
│                                     │   │  Fensters (z.B. SwiftUI    │ │
│   Claude editiert die View...       │   │  App, Browser, Figma...)   │ │
│                                     │   │                            │ │
│                                     │   │  📌 "Spacing zu groß"      │ │
│                                     │   │  ▭ "Diesen Button rot"     │ │
│                                     │   │                            │ │
│                                     │   └────────────────────────────┘ │
│                                     │   [Export] [Clear] [Snapshot]    │
│                                     │                                  │
└─────────────────────────────────────┴──────────────────────────────────┘
```

1. Du öffnest **pls fix** neben deinem Terminal
2. Du wählst ein Fenster (z.B. deine SwiftUI App, einen Browser, Figma)
3. **pls fix** zeigt das Fenster **live** — du siehst in Echtzeit, wenn Claude Code Änderungen macht
4. Du klickst auf Stellen die dir nicht gefallen, schreibst Kommentare, zeichnest Rechtecke
5. Du klickst "Export" → Annotationen landen als JSON + Markdown + Screenshot im Projektordner
6. Im Terminal sagst du Claude: "Lies die Annotationen in `.plsfix/`" (oder `/annotate` Slash Command)
7. Claude liest die Tasks, sieht den Screenshot, implementiert die Fixes
8. Du siehst live in **pls fix** wie sich die UI ändert → neuer Feedback-Loop

### Für wen

- Entwickler die mit Claude Code (Terminal) oder Cursor arbeiten
- Native macOS Apps (SwiftUI), aber auch Web-Apps, Electron Apps, alles was ein Fenster hat
- Jeder der visuelles Feedback an eine KI geben will, ohne Copy-Paste-Beschreibungen

---

## Architektur

### Tech Stack

- **Swift 6** / **SwiftUI** — native macOS App
- **macOS 15.0+** (Sequoia) — für aktuelle ScreenCaptureKit APIs
- **ScreenCaptureKit** — Window Capture & Live Streaming
- **Keine externen Dependencies** — reines Apple-Framework-Projekt

### Kernkomponenten

```
PlsFix/
├── PlsFixApp.swift                 # App entry, window management
├── ContentView.swift               # Main layout: Window picker + Canvas
│
├── Capture/
│   ├── WindowPicker.swift          # Liste aller offenen Fenster mit Preview-Thumbnails
│   ├── LiveCaptureEngine.swift     # SCStream wrapper — continuous window capture
│   └── SnapshotEngine.swift        # Einzelbild-Capture für Export
│
├── Annotation/
│   ├── AnnotationCanvas.swift      # Overlay-View für Zeichnen/Kommentieren
│   ├── AnnotationStore.swift       # Model: Liste aller Annotations
│   ├── PinAnnotation.swift         # Klick-Pin mit Textkommentar
│   ├── RectAnnotation.swift        # Rechteck-Auswahl mit Kommentar
│   └── ArrowAnnotation.swift       # Pfeil mit Kommentar (optional, Phase 2)
│
├── Export/
│   ├── ExportService.swift         # Schreibt .plsfix/ Ordner ins Projekt
│   ├── MarkdownExporter.swift      # Generiert tasks.md für Claude Code
│   ├── JSONExporter.swift          # Generiert tasks.json (strukturiert)
│   └── ScreenshotExporter.swift    # Speichert PNG (clean + annotated)
│
├── Models/
│   ├── Annotation.swift            # Protocol + gemeinsame Properties
│   ├── AnnotationTask.swift        # Einzelner Task mit Position, Text, Typ
│   └── ProjectConnection.swift     # Verbindung zum Projektordner
│
├── Views/
│   ├── ToolbarView.swift           # Werkzeugleiste: Pin, Rect, Export, Clear
│   ├── AnnotationListView.swift    # Sidebar: Liste aller Kommentare
│   └── ProjectPickerView.swift     # Ordner-Auswahl für Export-Ziel
│
└── Helpers/
    ├── Permissions.swift           # Screen Recording + Accessibility Checks
    └── Colors.swift                # Design Tokens
```

---

## Features

### Phase 1 — MVP (das Minimum das nützlich ist)

**Window Capture**
- [ ] Fenster-Picker: Alle offenen Fenster auflisten (App-Icon + Titel + Thumbnail)
- [ ] Live-Mirror: Gewähltes Fenster in Echtzeit spiegeln via `SCStream`
- [ ] Refresh-Rate: ~10-15 FPS reicht (Performance vor Smoothness)
- [ ] Fenster-Wechsel ohne App-Neustart

**Annotations**
- [ ] Pin-Modus (`P`-Taste): Klick auf eine Stelle → Textfeld erscheint → Kommentar eingeben
- [ ] Rect-Modus (`R`-Taste): Rechteck aufziehen → Textfeld → Kommentar
- [ ] Annotations sind nummeriert (1, 2, 3...) und farblich markiert
- [ ] Annotation löschen (Backspace/Delete oder X-Button)
- [ ] Annotation editieren (Doppelklick)
- [ ] Alle löschen (Clear-Button)

**Export**
- [ ] Projekt-Ordner wählen (einmalig, wird gespeichert)
- [ ] "Export"-Button schreibt:
  - `.plsfix/tasks.json` — Strukturierte Daten
  - `.plsfix/tasks.md` — Menschenlesbare Checkliste für Claude
  - `.plsfix/screenshots/screenshot-{timestamp}.png` — Sauberer Screenshot
  - `.plsfix/screenshots/annotated-{timestamp}.png` — Screenshot mit Overlays
- [ ] Export überschreibt vorherige Tasks (ein Active Set, nicht akkumulierend)

**UI**
- [ ] Minimales, dunkles Design (soll nicht vom eigentlichen Fenster ablenken)
- [ ] Toolbar oben: [Pin] [Rect] [—] [Export] [Clear] [Ordner]
- [ ] Annotation-Liste als ausklappbare Sidebar rechts
- [ ] Keyboard Shortcuts: P (Pin), R (Rect), E (Export), Esc (Deselect), ⌘Z (Undo)

### Phase 2 — Quality of Life

- [ ] Pfeil-Annotations (von A nach B zeigen + Kommentar)
- [ ] Freihand-Zeichnen
- [ ] Zoom & Pan auf dem Screenshot
- [ ] Screenshot-History (letzte 10 Exports)
- [ ] Auto-Export bei Tastenkombination (⌘⇧E global hotkey)
- [ ] Drag & Drop: Projektordner auf die App ziehen zum Verbinden
- [ ] Claude Code Slash Command `/plsfix` (als .claude/commands/plsfix.md Template)

### Phase 3 — Deep Integration

- [ ] MCP Server: Claude Code kann direkt Screenshots anfordern und Annotationen lesen
- [ ] Diff-Overlay: Vorher/Nachher-Vergleich nach Claude's Änderungen
- [ ] Auto-Capture: Periodisch Screenshots machen und Änderungen highlighten
- [ ] Annotation Templates: Häufige Kommentare als Schnell-Buttons ("zu viel Spacing", "Farbe ändern", "Element entfernen")

---

## Export-Format

### `.plsfix/tasks.json`

```json
{
  "version": 1,
  "exported_at": "2026-03-27T14:30:00Z",
  "source_window": {
    "app": "OpenClawHost",
    "title": "OpenClaw Dashboard",
    "size": { "width": 1200, "height": 800 }
  },
  "screenshot": "screenshots/screenshot-20260327-143000.png",
  "screenshot_annotated": "screenshots/annotated-20260327-143000.png",
  "annotations": [
    {
      "id": 1,
      "type": "pin",
      "position": { "x": 0.45, "y": 0.12 },
      "comment": "Header ist zu groß, auf 24pt reduzieren",
      "created_at": "2026-03-27T14:28:15Z"
    },
    {
      "id": 2,
      "type": "rect",
      "bounds": { "x": 0.02, "y": 0.30, "width": 0.35, "height": 0.25 },
      "comment": "Dieser ganze Card-Bereich braucht mehr Padding und abgerundete Ecken",
      "created_at": "2026-03-27T14:29:02Z"
    }
  ]
}
```

Positionen sind **relativ** (0.0–1.0), nicht absolut — damit sie unabhängig von Fenstergröße funktionieren.

### `.plsfix/tasks.md`

```markdown
# UI Annotations — OpenClaw Dashboard
Exported: 2026-03-27 14:30

Screenshot: screenshots/screenshot-20260327-143000.png
Annotated: screenshots/annotated-20260327-143000.png

## Tasks

- [ ] **#1** (Pin @ 45%, 12%) — Header ist zu groß, auf 24pt reduzieren
- [ ] **#2** (Rect @ 2%-37%, 30%-55%) — Dieser ganze Card-Bereich braucht mehr Padding und abgerundete Ecken
```

---

## Claude Code Integration

### Option A: Instruktion in CLAUDE.md (simpelste)

```markdown
## UI Annotations
Wenn `.plsfix/tasks.md` existiert, lies es vor UI-Änderungen.
Schau dir den Screenshot an, lies die Annotationen, und setze sie um.
Markiere erledigte Tasks als [x] in tasks.md.
```

### Option B: Slash Command `.claude/commands/plsfix.md`

```markdown
Lies `.plsfix/tasks.md` und `.plsfix/tasks.json`.
Schau dir den Screenshot `.plsfix/screenshots/screenshot-*.png` an.
Schau dir den annotierten Screenshot `.plsfix/screenshots/annotated-*.png` an.

Für jede Annotation:
1. Identifiziere welche View/Datei betroffen ist
2. Implementiere die angeforderte Änderung
3. Markiere den Task als erledigt in tasks.md

Arbeite alle Tasks sequentiell ab. Nach jedem Task: kurz beschreiben was du geändert hast.
```

---

## Technische Notizen

### ScreenCaptureKit Live Capture

```swift
// Kern-Idee: SCStream mit SCStreamOutput delegate
let filter = SCContentFilter(desktopIndependentWindow: selectedWindow)
let config = SCStreamConfiguration()
config.width = Int(selectedWindow.frame.width)
config.height = Int(selectedWindow.frame.height)
config.minimumFrameInterval = CMTime(value: 1, timescale: 15) // 15 FPS
config.pixelFormat = kCVPixelFormatType_32BGRA

let stream = SCStream(filter: filter, configuration: config, delegate: self)
try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: .main)
try await stream.startCapture()
```

### Permissions

Die App braucht:
- **Screen Recording** — für ScreenCaptureKit (System Settings > Privacy > Screen Recording)
- App muss mit Hardened Runtime signiert sein, oder als Debug-Build laufen
- Beim ersten Start: Permission-Dialog zeigen mit Erklärung

### Annotation Coordinate System

- Alle Positionen relativ zum Fenster-Content (0.0 bis 1.0)
- Bei Export in JSON: relative Koordinaten
- In der UI: Umrechnung relativ ↔ absolute Pixel basierend auf aktueller Canvas-Größe
- Damit sind Annotationen unabhängig von Fenstergröße und Skalierung

---

## Design-Prinzipien

1. **Unsichtbar bis gebraucht** — Die App soll das Ziel-Fenster in den Vordergrund stellen, nicht sich selbst
2. **Schnell rein, schnell raus** — Annotieren soll Sekunden dauern, nicht Minuten
3. **File-basiert** — Keine Datenbank, keine Cloud, alles im Projektordner als lesbare Dateien
4. **Claude-optimiert** — Das Export-Format ist darauf optimiert, dass eine KI es parsen und umsetzen kann
5. **Framework-agnostisch** — Funktioniert für SwiftUI, AppKit, Electron, Browser, Figma — alles was ein macOS-Fenster hat

---

## Repo Setup

```
pls-fix/
├── Package.swift           # Swift Package, macOS 15+
├── Sources/
│   └── PlsFix/
│       └── ... (siehe Architektur oben)
├── README.md
├── LICENSE
├── .gitignore
└── .claude/
    └── commands/
        └── plsfix.md       # Slash Command für Consumer-Projekte (zum Kopieren)
```

### Package.swift Skelett

```swift
// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PlsFix",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(
            name: "PlsFix",
            path: "Sources/PlsFix"
        )
    ]
)
```

---

## Nicht-Ziele (explizit out of scope)

- Kein Web-Frontend — das ist eine native macOS App
- Keine Echtzeit-Sync mit Claude Code — File-basiert reicht
- Kein Design-Tool — keine Layer, keine Farb-Picker, keine Asset-Verwaltung
- Keine Collaboration — Single-User Tool
- Kein App Store Release in Phase 1 — Dev-Build reicht
