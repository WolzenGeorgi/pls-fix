# /oneshot — Nested Autoresearch One-Shot Build

Baue ein Projekt (oder Teile davon) in einem One-Shot mit verschachtelten Autoresearch-Loops und Agent Teams.

## Phasen-Modell

```
A → B → C → D → E → F → G → H
                ↑         |
                └─────────┘ (bei gravierenden Aenderungen)
```

| Phase | Entry-Kriterium | Exit-Kriterium |
|-------|-----------------|----------------|
| **A: Plan** | Repo existiert | PLAN.md existiert, User hat bestaetigt |
| **B: Guardrails** | Plan bestaetigt | CLAUDE.md definiert `{{BUILD_COMMAND}}`, `{{TEST_COMMAND}}`, Execution Boundary |
| **C: Scope** | Guardrails definiert | User hat Phasen + Iterationslimit gewaehlt |
| **D: Implementierung** | Scope definiert | `{{BUILD_COMMAND}}` laeuft clean |
| **E: Tests** | Build clean | `{{TEST_COMMAND}}` laeuft clean |
| **F: Simplify** | Tests green | `/simplify` keine gravierenden Issues |
| **G: Security** | Simplify clean | `/autoresearch:security` keine Critical Findings |
| **H: Abschluss** | Alle Audits clean | Committed, Summary gezeigt |

---

### Phase A: Planung

1. **Projekt verstehen**: Lies alle vorhandenen Planungsdateien (PLAN.md, README.md, CLAUDE.md, etc.)
2. **Falls kein Plan existiert**: Erstelle im Dialog mit dem User einen PLAN.md mit:
   - Intent & Context (Warum, Fuer wen)
   - Architektur (Tech Stack, Dateistruktur)
   - Features (in Phasen aufgeteilt, mit Abhaengigkeiten)
   - Technische Details
   - Design-Prinzipien
   - Nicht-Ziele (explizit out of scope)
3. **Falls Plan existiert**: Bestaetige mit dem User, dass er aktuell ist

---

### Phase B: Projekt-Guardrails

Klaere im Dialog mit dem User:

1. **Execution Boundary**: Was darf auf dieser Maschine ausgefuehrt werden? Was ist verboten?
2. **Coding Conventions**: Sprache, Framework-Versionen, Concurrency-Modell, Dependencies erlaubt?
3. **Testing-Strategie**: Unit Tests, Integration Tests, was braucht Permissions/Hardware?
4. **Build & Test Commands** (definiere diese explizit):
   - `{{BUILD_COMMAND}}` — Primaerer Build (z.B. `swift build`, `cargo build`, `npm run build`, `go build ./...`)
   - `{{TEST_COMMAND}}` — Tests (z.B. `swift test`, `pytest`, `npm test`, `go test ./...`)
   - `{{TYPE_CHECK}}` — Optional, falls separat (z.B. `tsc --noEmit`, `mypy src/`)
5. **Sicherheitsanforderungen**: Besondere Security-Constraints?

Speichere die Guardrails in CLAUDE.md falls noch nicht vorhanden.

---

### Phase C: Scope-Auswahl

Frage den User:

> Welche Phase(n) sollen implementiert werden?

Zeige die verfuegbaren Phasen aus PLAN.md mit Beschreibung. Falls mehrere Phasen gewaehlt:
- Zeige Abhaengigkeiten zwischen Phasen
- Warne wenn eine gewaehlte Phase von einer nicht-gewaehlten abhaengt
- Bestaetige Reihenfolge mit User

Frage ausserdem:
- **Max Iterationen** fuer den Outer Loop (empfohlen: 3-5 pro Phase)
- **Session-Timeout**: Soft-Limit in Minuten (Default: 30)

---

### Phase D: Implementierung (Nested Autoresearch)

#### Responsibility Matrix

| Verantwortung | Main Agent | Team Lead | Dev-Agent |
|---|:---:|:---:|:---:|
| Iterationen planen | X | | |
| Team erstellen (`TeamCreate`) | X | | |
| Tasks erstellen | | X | |
| Dev-Agents spawnen | | X | |
| Code schreiben (Autoresearch-Loop) | | | X |
| Team-interne Koordination | | X | |
| Build verifizieren (nach Team Lead Report) | X | X | |
| Context-Management / Compacting | X | | |
| Eskalation handhaben | X | X | |

#### Outer Loop (Main Agent)

Du bist der Main Agent. Fuer jede Iteration:

1. **Definiere die Iteration**: Analysiere PLAN.md, leite Module/Work Units ab. Was wird gebaut? Was ist die Metrik?
2. **Spawne einen Team Lead**: `TeamCreate` + Agent mit `team_name`. Fuelle das Team Lead Prompt Template (siehe unten).
3. **Warte auf Rueckmeldung**: Team Lead koordiniert Dev + Validator Agents.
4. **Verifiziere SELBST**: Nach Team Lead Report fuehre `{{BUILD_COMMAND}}` selbst aus. Vertraue nicht blind.
5. **Context-Check**: Bei >60% Context-Auslastung → compacte (siehe Context Management).
6. **Shutdown Team**: `SendMessage` mit `type: "shutdown_request"`. Warte auf `shutdown_approved`.
7. **Entscheide**: Build clean → naechste Iteration. Build failed → gleiche Iteration wiederholen mit Fixes.

#### Iterations-Planung (aus PLAN.md abgeleitet)

1. **Analysiere den Plan**: Extrahiere Module/Komponenten und deren Abhaengigkeiten
2. **Iteration 1 — Foundation**: Projekt-Setup, Kernmodelle, Helpers, App-Shell. Ziel: `{{BUILD_COMMAND}}` kompiliert.
3. **Iteration 2+ — Feature-Module**: Pro Modul ein Dev-Agent, parallel wo moeglich. Foundation-Abhaengigkeiten muessen erfuellt sein.
4. **Letzte Iteration — Integration**: Module zusammenverdrahten. Ziel: Clean Build.

#### Team Lead Prompt Template

```
You are the Team Lead for {{PROJECT_NAME}} — {{ITERATION_GOAL}}.

## CRITICAL RULES
- NEVER start servers, daemons, or background processes
- NEVER run package managers unless guardrails explicitly allow it
- ONLY: write/edit code, run {{BUILD_COMMAND}}, git operations

## Existing Files
{{EXISTING_FILES}}

## Key Types & Interfaces
{{TYPE_DEFINITIONS}}

## Modules to Build
{{MODULE_SPECS}}
(Each: name, files to create, dependencies, description)

## Build Command: {{BUILD_COMMAND}}

## Your Job
1. Create tasks for each module (TaskCreate)
2. Spawn Dev-Agents in PARALLEL (Agent tool with team_name, mode: bypassPermissions)
3. Each Dev-Agent prompt includes the Dev-Agent Template below
4. Wait for all Dev-Agents to complete
5. Run {{BUILD_COMMAND}} to verify
6. If errors: assign fixes to relevant Dev-Agents
7. Max 3 coordination rounds
8. Send final status to Main Agent via SendMessage

## Guardrails
{{GUARDRAILS_FROM_CLAUDE_MD}}
```

#### Dev-Agent Prompt Template

```
You are Dev-{{MODULE_NAME}}. Write the {{MODULE_NAME}} module.

## AUTORESEARCH LOOP (max 5 iterations)
1. Write all files for this module
2. Run {{BUILD_COMMAND}}
3. If errors → analyze, fix, repeat
4. If clean → mark task completed, notify Team Lead

## Files to Create
{{FILE_LIST}}

## Module Description
{{MODULE_DESCRIPTION}}

## Existing Types (available to use)
{{TYPE_CONTEXT}}

## Build Command: {{BUILD_COMMAND}}

## Guardrails
{{GUARDRAILS_FROM_CLAUDE_MD}}
```

#### Team Lead Idle Handling

Team Leads gehen nach jedem Turn idle — **das ist normal und expected**.

- Nach dem Spawnen: 1-2 idle-Notifications bevor Arbeit beginnt sind OK
- Waehrend Dev-Agents arbeiten: Team Lead ist idle (wartet auf deren Reports)
- **Nicht sofort reagieren** auf idle. Erst wenn Tasks nicht vorankommen (>3 idle ohne Fortschritt bei TaskList) → nachfragen

#### Context Management (bei >60% Auslastung)

Nach jeder Team-Iteration pruefen. Bei >60%:

**Behalten:**
- Build-Status (was kompiliert, was nicht)
- File-Liste aller erstellten Dateien
- Kritische Type-Definitionen (fuer Inter-Modul-Dependencies)
- Iteration-Scores und Fortschritt
- Gelernte Fix-Patterns

**Verwerfen:**
- Detaillierte Error-Logs (nur Summary behalten)
- Gescheiterte Experiment-Details
- Iterative idle-Notifications
- Debug-Output einzelner Dateien

#### Build Verification (Main Agent)

Nach Team Lead Report MUSS der Main Agent:
1. `{{BUILD_COMMAND}} 2>&1` selbst ausfuehren
2. Output pruefen auf Errors/Warnings
3. Build PASS → naechste Iteration oder Phase E
4. Build FAIL → gleiche Iteration fortsetzen, Errors an Team Lead zurueckgeben

**Niemals Iteration 2 starten wenn Iteration 1 noch Errors hat.**

#### Graceful Team Shutdown

Nach jeder Iteration:
1. `SendMessage(type: "shutdown_request", recipient: "team-lead-name", content: "Iteration complete.")`
2. Warte auf `shutdown_approved` Response
3. Falls nach 2 Minuten keine Response → zweiter Versuch
4. Falls immer noch keine Response → an User eskalieren

---

### Phase E: Tests

Nach erfolgreicher Implementierung:

1. Erstelle umfassende Tests fuer alle implementierten Module
2. Verwende die Agent-Team-Architektur:
   - Dev-Test Agents schreiben Tests parallel (ein Agent pro Modul)
   - Validator Agent fuehrt `{{TEST_COMMAND}}` aus
3. Alle Tests muessen durchlaufen
4. Teste insbesondere:
   - **Funktionale Tests**: Alle Features aus PLAN.md
   - **Edge Cases**: Leere Inputs, Grenzwerte, invalide Daten
   - **Integration**: Module zusammen testen
   - **Nur was ohne Hardware/Permissions testbar ist** — Sonderfaelle als Integration Tests markieren

---

### Phase F: Simplify

Fuehre `/simplify` aus:
- Prueft den geaenderten Code auf Wiederverwendung, Qualitaet und Effizienz
- Fixt gefundene Issues

**Falls gravierende Aenderungen noetig** (mehr als kosmetische Fixes):
→ Ruecksprung zu Phase D (neuer Autoresearch-Loop fuer die Fixes)
→ Danach Phase E erneut

---

### Phase G: Security Audit

Fuehre `/autoresearch:security` aus:
- STRIDE Threat Model
- OWASP Top 10
- Red-Team mit 4 adversarial Personas

**Falls Critical/High Findings**:
→ Ruecksprung zu Phase D (Autoresearch-Loop fuer Security-Fixes)
→ Danach Phase E + F erneut

---

### Phase H: Abschluss

1. Finaler `{{BUILD_COMMAND}}` + `{{TEST_COMMAND}}`
2. Zeige Zusammenfassung:
   - Anzahl Dateien erstellt/geaendert
   - Lines of Code
   - Test-Ergebnisse
   - Security-Status
   - Offene Punkte / Bekannte Limitierungen
3. Frage ob committed werden soll

---

## Robustness Guards

### Error Escalation (3 Stufen)

| Stufe | Wer | Max Versuche | Aktion bei Ueberschreitung |
|-------|-----|-------------|----------------------------|
| 1 | Dev-Agent | 5 Build-Iterationen | TaskUpdate → failed, SendMessage an Team Lead |
| 2 | Team Lead | 2 Fix-Versuche | SendMessage an Main Agent mit Error-Details |
| 3 | Main Agent | 1 Versuch | User fragen mit Kontext |

### Agent Timeout

- **5 Minuten** ohne Lebenszeichen (kein idle, kein TaskUpdate) → Heartbeat-Check senden
- Weitere **2 Minuten** ohne Reply → Agent als crashed betrachten
- Neuen Agent mit gleichem Task spawnen (max 2 Respawns)
- Nach 2 Crashes → Task als `failed`, eskalieren

### Loop Guards

| Ebene | Max Iterationen | Bei Ueberschreitung |
|-------|----------------|---------------------|
| Dev-Agent | 5 Build-Loops | Eskalation an Team Lead |
| Team Lead | 3 Koordinations-Runden | Eskalation an Main Agent |
| Main Agent (Outer) | Konfiguriert in Phase C | Status-Report an User |
| Session | Soft-Limit aus Phase C | User fragen: weiter oder abbrechen? |

### Clean Shutdown bei Fehlern

Auch bei Fehlern muessen ALLE Agents sauber runtergefahren werden:
1. `SendMessage(type: "shutdown_request")` an Team Lead
2. Team Lead faehrt alle Dev-Agents runter
3. Erst nach Shutdown-Confirmation: Error-Report an User
4. Kein orphaned Agent darf weiterlaufen

---

## Regeln

- **Guardrails aus CLAUDE.md haben immer Vorrang** — nie verletzen
- **Keine Server starten**, keine Package-Manager, es sei denn Guardrails erlauben es explizit
- **Context-Management**: Main Agent compactet bei >60% Context-Auslastung
- **Kein Overengineering**: Nur bauen was im Plan steht
- **Foundation First**: Abhaengigkeiten muessen erfuellt sein bevor parallele Module starten
- **Trust but Verify**: Main Agent verifiziert IMMER selbst mit `{{BUILD_COMMAND}}`
