---
name: project-src-index
description: Index of src/ — the files under `src/`.
---

# Project Src Index

**Scope:** `src/`
**Parent:** [root-index](root-index.md)

## src/client/

| File | Purpose |
|---|---|
| [`src/client/AbortMessage.luau`](../../src/client/AbortMessage.luau) | Pure mapping from a teleport abort reason to player-facing text. |
| [`src/client/CountdownUI.luau`](../../src/client/CountdownUI.luau) | Pre-teleport countdown overlay with a Cancel button live until zero. |
| [`src/client/PartyController.luau`](../../src/client/PartyController.luau) | Read-only mirror of the local player's party view with a Changed signal. |
| [`src/client/PartyHud.luau`](../../src/client/PartyHud.luau) | Party HUD panel: roster, phase, and the Create/Join/Leave/Teleport buttons. |
| [`src/client/TeleportPromptUI.luau`](../../src/client/TeleportPromptUI.luau) | Accept/Cancel teleport vote prompt and the waiting view with the live tally. |
| [`src/client/Toast.luau`](../../src/client/Toast.luau) | Transient bottom-centre notification message. |
| [`src/client/UIUtil.luau`](../../src/client/UIUtil.luau) | Shared UI look (colors) and builders for corners, padding, labels, and buttons. |
| [`src/client/init.client.luau`](../../src/client/init.client.luau) | Client bootstrap: connects server broadcasts to the HUD, vote prompt, countdown, and toasts, and forwards player intents. |

## src/server/

| File | Purpose |
|---|---|
| [`src/server/PartyAPI.luau`](../../src/server/PartyAPI.luau) | Central server API: owns the PartyService and TeleportManager instances, syncs party views to members, and exposes the public typed operations. |
| [`src/server/PartyService.luau`](../../src/server/PartyService.luau) | Authoritative party roster: create, join, leave, six-member cap, leader promotion, and read-only PartyView snapshots. |
| [`src/server/TeleportManager.luau`](../../src/server/TeleportManager.luau) | Server-authoritative teleport vote and countdown state machine, round-token guarded and fail-closed. |
| [`src/server/VoteRules.luau`](../../src/server/VoteRules.luau) | Pure vote-round rules: place id validation and the required-voter roster. |
| [`src/server/init.server.luau`](../../src/server/init.server.luau) | Server bootstrap: validates RemoteEvent arguments and wires client intents and player lifecycle to PartyAPI. |

## src/shared/

| File | Purpose |
|---|---|
| [`src/shared/Config.luau`](../../src/shared/Config.luau) | Shared tunables: max party size, vote timeout, countdown length, remotes folder name. |
| [`src/shared/Remotes.luau`](../../src/shared/Remotes.luau) | RemoteEvent set: created on the server, awaited on the client, with typed names. |
| [`src/shared/Types.luau`](../../src/shared/Types.luau) | Shared types for party views, votes, countdown, and abort payloads. |
