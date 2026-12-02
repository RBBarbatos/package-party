# RBBarbatos Party Plugin - AI Agents

This repository contains the **Party** system for RBBarbatos: a Roblox (Luau)
plugin that lets up to six players form a party and teleport together, gated by a
consent-based voting flow. Its responsibilities are party membership (capacity,
join/leave) and a server-authoritative teleport agreement (per-member consent, a
5-second countdown, and abort-at-any-time). All AI agents working on this project
must strictly adhere to the rules in this document and the architectural guidance
in [SKILLS.md](SKILLS.md).

## Strict Rules

- Agents must ask for the user's approval before editing `AGENTS.md` or `SKILLS.md`.
- Never work directly on the `master` or `main` branch.
- Always verify that your current task aligns with the active branch. If it does
  not, create a new branch. Do not create a new branch if you are continuing
  existing work on the appropriate branch.

The root `AGENTS.md` and `SKILLS.md` files must remain universally applicable to
the entire repository. If you conceptualize a new instruction or skill that is
specific to a certain context and not universally applicable, create it within
the `.agents/` or `.skills/` directories instead.

## Directory Structure

- `.agents/{type}/{name}.md`
- `.skills/{type}/{name}.md`

## Indexing Rules

- All indexes must be written within this `AGENTS.md` file.
- All references and indexing for files within the `.agents/` and `.skills/`
  directories MUST be written as bullet points directly within this `AGENTS.md`
  file.
- Do not use or create central index files (such as `README.md`) inside the
  `.agents/` or `.skills/` directories.

## Index

- IF writing a commit message or preparing a commit: READ `.agents/git/commits.md`
- IF creating a branch, scoping a task, or managing pull requests: READ `.agents/git/workflows.md`
- IF continuing the Wally manifest work: READ `.agents/memory/tasks/wally-manifest.md`

## Coding Standards & Code Generation

When instructed to create, modify, or refactor code, agents MUST follow these
principles:

- **Strict Luau Typing:** All Luau files (`.luau`) MUST begin with `--!strict`.
  Explicitly declare types for variables, function parameters, return values, and
  exported module tables.
- **Structural Placement:** Before writing any code, verify its correct location
  based on the Client-Server separation model:
  - `src/server/` for authoritative logic: party membership and capacity, the
    teleport voting/countdown state machine, timeout handling, and the actual
    teleport call.
  - `src/client/` for reading replicated party state and driving the UI (the
    Accept/Cancel prompt, the countdown overlay, and the party HUD).
  - `src/shared/` for shared Constants, Types, Configs (party size, vote timeout,
    countdown length, remote names), and the RemoteEvent definitions.
- **Server-Authoritative State:** The party roster and every teleport decision
  live on the server. The client may only display state and submit intents
  (request teleport, vote, cancel). Never trust a client-supplied roster, vote
  tally, or "everyone accepted" claim; the server alone tallies votes, runs the
  countdown, and decides whether the teleport proceeds.
- **Fail Closed:** A teleport proceeds only on an explicit, unanimous Accept from
  every required member. Treat silence, timeout, disconnect, or any error as a
  **Cancel**. Wrap Roblox async calls (`TeleportService`) in `pcall` and abort on
  failure - never teleport on uncertainty.
- **Input Validation:** Server handlers for RemoteEvents MUST validate every
  argument (the sender is in the party, the vote round token is current, the
  place id is well-formed) before mutating state. Discard stale or out-of-turn
  messages.
- **Modularity:** Avoid monolithic scripts. Break logic into smaller,
  single-responsibility `ModuleScript` files.
- **Non-Blocking Critical Paths:** Do not yield (`task.wait()`) inside the voting
  or countdown decision logic. Drive timers with `task.delay`/`os.clock` guarded
  by a round token so stale timers cannot fire late.

## Suggesting New Content

While working, if you discover a useful idea, rule, or skill that could improve
`AGENTS.md` or `SKILLS.md`, do not apply the changes immediately. Instead, upon
finishing your current task, suggest the new additions to the user and allow them
to decide whether to integrate them.
