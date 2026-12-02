# API

Every server-side consumer talks to the party package through one module,
`PartyAPI` (`src/server/PartyAPI.luau`). It owns the server's single party roster
and teleport state machine; requiring it from anywhere returns the same instance.

## Requiring it

Rojo places `src/server` at `ServerScriptService.Server`, so the module lives at
`ServerScriptService.Server.PartyAPI`:

```lua
local ServerScriptService = game:GetService("ServerScriptService")

local PartyAPI = require(ServerScriptService:WaitForChild("Server"):WaitForChild("PartyAPI"))
```

It is a server module. Clients never require it; they send intents through the
RemoteEvents in `src/shared/Remotes.luau`, and the bootstrap forwards them here.

## Roster

| Member | Signature | What it does |
|---|---|---|
| `createParty` | `(player: Player) -> (boolean, string)` | Creates a party led by `player`. Returns `(true, partyId)` or `(false, message)`. |
| `joinParty` | `(player: Player, partyId: string) -> (boolean, string)` | Adds `player` to a party, up to 6 members. Returns `(true, partyId)` or `(false, message)`. |
| `leaveParty` | `(userId: number) -> string?` | Removes a member. Any teleport round they are in is aborted first. Returns the affected party id. |
| `getPartyIdOf` | `(userId: number) -> string?` | The id of the party a user belongs to. |
| `getView` | `(partyId: string) -> PartyView?` | A read-only snapshot of a party: id, leader, phase, and members. |
| `Changed` | `RBXScriptSignal` of `(partyId: string)` | Fires when a party's roster changes. The party may already be gone, so look it up. |

## Teleport

| Member | Signature | What it does |
|---|---|---|
| `requestTeleport` | `(player: Player, placeId: any) -> ()` | Opens a vote to teleport the player's party. An invalid place id is rejected with a notice to the player. |
| `submitVote` | `(player: Player, token: string, choice: string) -> ()` | Records a required voter's `"Accept"` or `"Cancel"` for the round `token`. Anything else is ignored. |
| `cancelTeleport` | `(player: Player, token: string) -> ()` | Cancels the round `token`, during voting or the countdown. |
| `getPhase` | `(partyId: string) -> PartyPhase` | `"Idle"`, `"Voting"`, or `"Countdown"`. |

The teleport rules hold whoever calls these: every other member must accept, any
cancel, timeout, or departure aborts the round, and a cancel stays live through the
5-second countdown.
