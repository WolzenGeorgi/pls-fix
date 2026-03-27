# pls fix — Native macOS UI Annotation Tool

## Was ist das

Eine native macOS App (SwiftUI, Swift 6, macOS 15+) die beliebige Fenster live spiegelt und darauf annotieren lässt. Gebaut für den Workflow: Claude Code im Terminal links, pls fix rechts — du siehst live was Claude baut und kannst direkt annotieren was nicht passt.

## Detaillierter Plan

Siehe `PLAN.md` — enthält Intent, Architektur, Features (3 Phasen), Export-Format, technische Details.

## Coding Conventions

- **Swift 6** mit strict concurrency
- **SwiftUI** für alle Views
- **ScreenCaptureKit** für Window Capture (kein CGWindowListCopyWindowInfo)
- **Keine externen Dependencies** — reines Apple-Framework-Projekt
- **Swift Package Manager** — kein Xcode-Projekt, `swift build` muss funktionieren
- Typ-Annotations überall
- Async/await für alle asynchronen Operationen

## Execution Boundary

Dieses Repo wird lokal auf einem MacBook entwickelt.

### Erlaubt:
- Code schreiben und editieren
- `swift build` ausführen
- `swift test` ausführen
- git-Operationen

### NICHT erlaubt:
- pip install, npm install, brew install oder andere Package-Manager
- Server/Daemons starten
- curl/wget gegen localhost
- Docker-Commands

## Struktur

Siehe PLAN.md Abschnitt "Architektur" für die vollständige Dateistruktur.

## Testing

- Unit Tests für Export-Formate (JSON/Markdown-Generierung)
- Unit Tests für Coordinate-Transformation (relativ ↔ absolut)
- ScreenCaptureKit braucht Screen Recording Permission — Tests die das brauchen als Integration Tests markieren
