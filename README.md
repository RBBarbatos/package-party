# party

A Roblox (Luau) **party system**: up to six players group together and teleport as
one, gated by a consent-based vote and a final countdown that anyone can call off.

## Rules

- **Capacity:** a party holds at most **6** members.
- **Consent:** when a member requests a teleport, every *other* member is shown an
  **Accept / Cancel** prompt.
- **Unanimity:** the teleport proceeds only if **every** required member explicitly
  Accepts.
- **Fail closed:** any **Cancel**, a **timeout** (no answer in time), or a member
  **leaving** aborts the teleport for everyone.
- **Countdown:** once everyone has accepted, a **5-second** countdown appears on all
  members' screens.
- **Last-minute cancel:** during that countdown, any member can still cancel, which
  aborts the teleport entirely.

All of this is decided on the **server**. Clients only display state and submit
intents (request, vote, cancel); they never tally votes or run the timer.

## Layout

This is a [Rojo](https://rojo.space) project.

- `src/shared` - `Config`, `Types`, and the `Remotes` definitions (ReplicatedStorage).
- `src/server` - `PartyAPI`, the central API every server-side consumer requires,
  in front of `PartyService` (roster + capacity) and `TeleportManager` (the
  voting/countdown state machine). See [wiki/information/api.md](wiki/information/api.md).
- `src/client` - the read-only controller and the UI (party HUD, vote prompt,
  countdown overlay).

Project conventions for AI agents live in [AGENTS.md](AGENTS.md) and
[SKILLS.md](SKILLS.md).

## Build

This project uses [Aftman](https://github.com/LPGhatguy/aftman) to manage the Rojo
toolchain. Install the tools, then build a place file:

    aftman install
    rojo build -o party.rbxlx

Then open `party.rbxlx` in Roblox Studio, or use `rojo serve` with the Studio
plugin for live sync.
