# Repository Index

This file maps the contents of this repository. Keep it accurate: whenever files
or directories are added, removed, or restructured, update the entries below.

The modular agent rules under `.agents/` are indexed directly in
[AGENTS.md](AGENTS.md), per this repository's indexing rules — this file does not
duplicate that index.

## Root Files

| Path | Purpose |
|---|---|
| README.md | Overview of the party rules (capacity, consent, unanimity, countdown), layout, and build steps. |
| AGENTS.md | Primary AI-agent instruction set: strict rules, coding standards, and the `.agents/` index. |
| SKILLS.md | The `party-core` architectural skill (server-authoritative vote/countdown state machine). |
| INDEX.md | This file: the repository map. |
| default.project.json | Rojo project file mapping `src/{shared,server,client}` into the Roblox DataModel. |
| aftman.toml | Pinned toolchain versions (Rojo) for local and CI builds. |
| wally.toml | Wally package metadata and the package version. |
| .gitignore | Files and directories excluded from version control. |

## src/server/ — Server-Authoritative Party Core

| Path | Purpose |
|---|---|
| src/server/init.server.luau | Bootstrap: wires player lifecycle into the party and teleport services. |
| src/server/PartyService.luau | Party roster and capacity (join/leave, six-member cap). |
| src/server/TeleportManager.luau | The consent vote and 5-second countdown state machine — round-token guarded and fail-closed. |

## src/client/ — Read-Only UI (Zero Trust)

| Path | Purpose |
|---|---|
| src/client/init.client.luau | Bootstrap: feeds the controller from replicated party state. |
| src/client/PartyController.luau | Read-only mirror of party state; submits intents (request / vote / cancel). |
| src/client/PartyHud.luau | The party HUD (members and status). |
| src/client/TeleportPromptUI.luau | The Accept / Cancel consent prompt. |
| src/client/CountdownUI.luau | The 5-second countdown overlay. |
| src/client/Toast.luau | Transient on-screen notifications. |
| src/client/UIUtil.luau | Shared UI helpers. |

## src/shared/ — Server/Client Contract

| Path | Purpose |
|---|---|
| src/shared/Config.luau | Tunables: max party size, vote timeout, and countdown length. |
| src/shared/Types.luau | Shared type definitions. |
| src/shared/Remotes.luau | RemoteEvent definitions bridging server and client. |

## wiki/ — Release Logs

| Path | Purpose |
|---|---|
| wiki/logs/INDEX.md | Release log index: one row per version. |
| wiki/logs/0/1/0/CHANGELOG.md | Release notes for 0.1.0. |

## .agents/ — Modular Agent Rules

Context-specific agent files: task records under `.agents/memory/tasks/`. The
authoritative, file-by-file index of these lives in [AGENTS.md](AGENTS.md) — see its
"Index" section.
