# /oneshot — Nested Autoresearch One-Shot Build

Baue ein Projekt (oder Teile davon) in einem One-Shot mit verschachtelten Autoresearch-Loops und Agent Teams.

## Ablauf

Arbeite die folgenden Phasen **sequentiell** ab. Ueberspringe keine Phase.

---

### Phase A: Planung

1. **Projekt verstehen**: Lies alle vorhandenen Planungsdateien (PLAN.md, README.md, CLAUDE.md, etc.)
2. **Falls kein Plan existiert**: Erstelle im Dialog mit dem User einen PLAN.md mit:
   - Intent & Context (Warum, Fuer wen)
   - Architektur (Tech Stack, Dateistruktur)
   - Features (in Phasen aufgeteilt)
   - Technische Details (Export-Formate, APIs, etc.)
   - Design-Prinzipien
   - Nicht-Ziele (explizit out of scope)
3. **Falls Plan existiert**: Bestaetige mit dem User, dass er aktuell ist

---

### Phase B: Projekt-Guardrails

Klaere im Dialog mit dem User folgende projektspezifische Regeln:

1. **Execution Boundary**: Was darf auf dieser Maschine ausgefuehrt werden? (build commands, test commands, was ist verboten?)
2. **Coding Conventions**: Sprache, Framework-Versionen, Concurrency-Modell, Dependencies erlaubt?
3. **Testing-Strategie**: Unit Tests, Integration Tests, was braucht Permissions/Hardware?
4. **Build-Metrik**: Was ist die primaere Erfolgsmessung? (z.B. `swift build`, `npm run build`, `cargo build`)
5. **Sicherheitsanforderungen**: Besondere Security-Constraints?

Speichere die Guardrails in CLAUDE.md falls noch nicht vorhanden.

---

### Phase C: Scope-Auswahl

Frage den User:

> Welche Phase(n) sollen implementiert werden?
> - Eine bestimmte Phase (z.B. "Phase 1")
> - Mehrere Phasen (z.B. "Phase 1 und 2")
> - Alles

Zeige die verfuegbaren Phasen aus PLAN.md mit einer kurzen Beschreibung.

---

### Phase D: Implementierung (Nested Autoresearch)

Verwende die **verschachtelte Autoresearch-Architektur**:

#### Outer Loop (Main Agent)
Du bist der Main Agent. Fuer jede Iteration:

1. **Definiere die Iteration**: Was wird in diesem Durchlauf gebaut? Was ist die Metrik?
2. **Spawne einen Team Lead**: Erstelle ein Team via `TeamCreate` und spawne einen Team Lead Agent
3. **Team Lead orchestriert**: Der Team Lead erstellt Tasks und spawnt Dev + Validator Agents parallel
4. **Jeder Dev-Agent arbeitet in einem Autoresearch-Loop**: write -> build -> fix -> repeat (max 5 Iterationen)
5. **Verifiziere**: Nach Rueckmeldung des Team Leads, pruefe selbst mit dem Build-Command
6. **Context-Check**: Pruefe nach jeder Iteration ob dein Context ueber 60% ist. Wenn ja, compacte.
7. **Shutdown Team**: Fahre den Team Lead sauber runter nach jeder Iteration

#### Iterations-Planung
- **Iteration 1**: Foundation — Package/Project Setup, Models, Helpers, App-Shell. Ziel: Build kompiliert.
- **Iteration 2+**: Feature-Module parallel — Pro Modul ein Dev-Agent. Ziel: Alle Module kompilieren.
- **Letzte Iteration**: Integration — Alles zusammenverdrahten. Ziel: Clean Build.

#### Team Lead Prompt-Template
Der Team Lead bekommt:
- Vollstaendigen Projekt-Kontext (existierende Dateien, Types, Interfaces)
- Modul-Spezifikationen (welche Dateien, was sie tun sollen)
- Autoresearch-Anweisungen fuer Dev-Agents
- Build-Command und Erfolgskriterium
- Guardrails aus CLAUDE.md

#### Dev-Agent Autoresearch-Loop
Jeder Dev-Agent:
1. Schreibt alle Dateien fuer sein Modul
2. Fuehrt den Build-Command aus
3. Analysiert Fehler, fixt sie
4. Wiederholt bis clean (max 5 Iterationen)
5. Meldet Ergebnis an Team Lead

---

### Phase E: Tests

Nach erfolgreicher Implementierung:

1. Erstelle umfassende Tests fuer alle implementierten Module
2. Verwende dafuer wieder die Agent-Team-Architektur:
   - Dev-Test Agents schreiben Tests parallel (ein Agent pro Modul)
   - Validator Agent fuehrt alle Tests aus
3. Tests muessen alle durchlaufen
4. Teste insbesondere:
   - Export-Formate (JSON/Markdown-Generierung)
   - Koordinaten-Transformation (relativ <-> absolut)
   - Edge Cases (leere Inputs, ungueltige Daten)
   - Alles was ohne Hardware/Permissions testbar ist

---

### Phase F: Simplify

Fuehre `/simplify` aus:
- Prueft den geaenderten Code auf Wiederverwendung, Qualitaet und Effizienz
- Fixt gefundene Issues

**Falls gravierende Aenderungen noetig sind** (mehr als kosmetische Fixes):
- Starte einen neuen Autoresearch-Loop (Phase D Architektur) fuer die Fixes
- Verifiziere mit Build + Tests danach

---

### Phase G: Security Audit

Fuehre `/autoresearch:security` aus:
- STRIDE Threat Model
- OWASP Top 10
- Red-Team mit 4 adversarial Personas

**Falls gravierende Sicherheitsprobleme gefunden werden**:
- Starte einen neuen Autoresearch-Loop (Phase D Architektur) fuer die Security-Fixes
- Fuehre danach erneut Tests aus (Phase E)
- Fuehre danach erneut Simplify aus (Phase F)

---

### Phase H: Abschluss

1. Finaler Clean Build
2. Alle Tests gruen
3. Zeige Zusammenfassung:
   - Anzahl Dateien erstellt/geaendert
   - Lines of Code
   - Test-Ergebnisse
   - Security-Status
   - Offene Punkte / Bekannte Limitierungen
4. Frage ob committed werden soll

---

## Regeln

- **Guardrails aus CLAUDE.md haben immer Vorrang** — nie verletzen
- **Keine Server starten**, keine Package-Manager ausfuehren, es sei denn Guardrails erlauben es explizit
- **Context-Management**: Main Agent compactet bei >60% Context-Auslastung
- **Fehler-Eskalation**: Wenn ein Dev-Agent nach 5 Iterationen nicht kompiliert, eskaliere an den Team Lead. Wenn der Team Lead nicht loesen kann, eskaliere an den Main Agent. Wenn der Main Agent nicht loesen kann, frage den User.
- **Kein Overengineering**: Nur bauen was im Plan steht
- **Team Shutdown**: Immer Teams sauber runterfahren nach jeder Iteration
