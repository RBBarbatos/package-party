# RBBarbatos Party — Agent Guide

This file covers this repository only. It describes this package and nothing outside it.

## What this package is

This repository is the RBBarbatos Party system: up to six players form a party and teleport together, gated by a unanimous, server-tallied vote and a 5-second countdown that any member can cancel.

## Layout

| Path | What lives there |
|---|---|
| `src/server/` | Server-authoritative logic, including the central API module |
| `src/client/` | Read-only client: observes replicated state and drives the UI |
| `src/shared/` | Server/client contract: types, constants, configuration, remote names |
| `wiki/information/` | Human documentation for this package |
| `wiki/logs/` | Release notes, one folder per version |
| `.agents/index/` | Every index of this repository, starting at `root-index.md` |
| `.agents/memory/` | Task records and decisions for this repository |

Start at [`.agents/index/root-index.md`](.agents/index/root-index.md) to find any file in this
repository. Installation is in [`wiki/information/installation.md`](wiki/information/installation.md).

## Central API

`PartyAPI` ([`src/server/PartyAPI.luau`](src/server/PartyAPI.luau)) is the single public entry point of this package. Server-side
consumers require it and nothing else; extend it rather than reaching into the modules behind it.
Its methods are documented in [`wiki/information/api.md`](wiki/information/api.md).

## Coding Standards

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
