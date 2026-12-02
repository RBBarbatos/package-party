# Code structure audit

Audit of `src/` against the owner's code-optimization rules. No behaviour change is
intended by any step below; every step keeps the existing public interfaces working.

## 1. Summary

- There is no central server API: the only owner of the `PartyService` and
  `TeleportManager` instances is the bootstrap Script, so no other server code can
  reach the party system at all.
- The "a member leaves" sequence (abort the round, then remove from the roster) is
  written twice in `init.server.luau`, once per caller, so the fail-closed order can
  drift between them.
- `TeleportManager.requestTeleport` is about 80 lines and does five things:
  validate the place id, build the voter roster, open the round, prompt voters, and
  arm the timeout.
- The round-token timer guard (the fact that makes stale timers no-ops) is written
  twice, once for the vote timeout and once for the countdown.
- `Remotes.get` switches its whole behaviour on a server/client flag inside one
  function, and the client bootstrap mixes pure abort-reason text with event wiring.

## 2. Current structure

```
src/
  shared/                      (ReplicatedStorage.PartyShared)
    Config.luau                tunables
    Types.luau                 shared types
    Remotes.luau               RemoteEvent set            [!] flag-switched get()
  server/                      (ServerScriptService.Server)
    init.server.luau           bootstrap + composition    [!] owns the only instances
                                                          [!] leave sequence written twice
    PartyService.luau          roster + capacity          [!] same message written twice
    TeleportManager.luau       vote/countdown machine     [!] requestTeleport ~80 lines
                                                          [!] token guard written twice
  client/                      (StarterPlayerScripts.Client)
    init.client.luau           bootstrap + wiring         [!] pure abort text inline
    PartyController.luau       read-only view mirror
    PartyHud.luau              HUD widget
    TeleportPromptUI.luau      vote prompt widget
    CountdownUI.luau           countdown widget
    Toast.luau                 toast widget
    UIUtil.luau                UI helpers                 [!] helper-style name
```

Dependency graph (`->` means "requires"):

```
init.server  -> Remotes, PartyService, TeleportManager
TeleportManager -> Config, Types, Remotes (type), PartyService (type)
PartyService -> Config, Types
Remotes      -> Config

init.client  -> Remotes, Types, PartyController, PartyHud, TeleportPromptUI,
                CountdownUI, Toast
PartyHud     -> Config, Types, UIUtil
TeleportPromptUI -> Types, UIUtil
CountdownUI, Toast -> UIUtil
PartyController -> Types
```

No cycles and no upward edges. Fan-in is highest on `Config`, `Types` and `UIUtil`;
fan-out is highest on the two bootstraps, as expected for entry points. There is no
automated test coverage and no Luau toolchain in this environment, so every step is
proven by reading.

## 3. Target structure

```
src/
  shared/    the server/client contract: Config, Types, Remotes
  server/    the authoritative party system
    init.server.luau     entry point: wires RemoteEvents and player lifecycle to PartyAPI
    PartyAPI.luau        central API: owns the service instances, the one public entry point
    PartyService.luau    roster and capacity
    TeleportManager.luau vote/countdown state machine (effects only)
    VoteRules.luau       pure vote rules: valid place id, required voters
  client/    read-only display and intent forwarding
    init.client.luau     entry point: wires server broadcasts to the widgets
    AbortMessage.luau    pure: abort reason -> player-facing text
    PartyController.luau, PartyHud.luau, TeleportPromptUI.luau,
    CountdownUI.luau, Toast.luau, UIUtil.luau   (unchanged)
```

## 4. Steps

Ordered; each one ships alone.

1. **Safety net.** No test harness exists and none can be installed here. Each
   step below is a pure move of code with the same statements in the same order;
   proof is a side-by-side read of the diff. Risk: low.
2. **Central API.** Add `src/server/PartyAPI.luau`. Move the composition
   (`Remotes.get`, `PartyService.new`, `TeleportManager.new`, `doTeleport`,
   `syncParty`, the `Changed -> syncParty` connection) out of `init.server.luau`
   into it, and expose typed operations: `createParty`, `joinParty`, `leaveParty`,
   `requestTeleport`, `submitVote`, `cancelTeleport`, `getPartyIdOf`, `getPhase`,
   `getView`, `Changed`. `leaveParty` is the single home of the leave sequence,
   which both `LeaveParty` and `PlayerRemoving` now call. `init.server.luau` keeps
   only argument validation, `Notify` replies, and the lifecycle hooks. Risk: low;
   `Remotes.get` is idempotent on the server, so the bootstrap's own call returns
   the same events. Proof: every statement of the old bootstrap appears once, in
   the same order, in one of the two files.
3. **Extract place-id validation.** Move the place-id check from
   `TeleportManager.requestTeleport` into `VoteRules.isValidPlaceId` (new
   `src/server/VoteRules.luau`). Risk: low. Proof: the new predicate is the exact
   De Morgan negation of the old rejection condition.
4. **Extract required voters.** Move the voter-roster loop into
   `VoteRules.requiredVoters(memberIds, initiatorUserId)`. Risk: low. Proof: same
   loop body, results returned instead of assigned to locals.
5. **One home for the round-token timer guard.** Add
   `TeleportManager._afterInPhase(session, phase, seconds, action)` and use it for
   the vote timeout and the countdown. Risk: low. Proof: both call sites had the
   same capture-token / look-up / compare-token-and-phase shape.
6. **Split vote opening out of `requestTeleport`.** Move "prompt voters, broadcast
   the opening tally, signal the phase change, arm the timeout" into
   `TeleportManager._openVote`. Risk: low. Proof: same statements, same order;
   `party.id` equals `session.partyId`.
7. **One home for the "already in a party" message** in `PartyService`. Risk:
   low. Proof: string constant substitution.
8. **Split `Remotes.get` by side.** Two local functions, one for the server
   (find-or-create) and one for the client (wait). Risk: low. Proof: each branch
   of the old flag moves whole into its function.
9. **Extract abort text on the client.** Move `describeAbort` from
   `init.client.luau` into `src/client/AbortMessage.luau`. Risk: low. Proof:
   identical function body.

## 5. Examples

Before (`init.server.luau`, written twice):

```lua
remotes.LeaveParty.OnServerEvent:Connect(function(player)
	local partyId = partyService:getPartyIdOf(player.UserId)
	if partyId then
		teleportManager:onMemberLeft(player.UserId, partyId)
	end
	partyService:leave(player.UserId)
	clearParty(player)
end)
```

After (`PartyAPI.luau` holds the sequence once):

```lua
function PartyAPI.leaveParty(userId: number): string?
	local partyId = partyService:getPartyIdOf(userId)
	if partyId then
		teleportManager:onMemberLeft(userId, partyId)
	end
	return partyService:leave(userId)
end

remotes.LeaveParty.OnServerEvent:Connect(function(player)
	PartyAPI.leaveParty(player.UserId)
	clearParty(player)
end)
```

Before (`TeleportManager.luau`, the guard written per timer):

```lua
local token = session.token
local partyId = session.partyId
task.delay(Config.voteTimeoutSeconds, function()
	local current = self._sessions[partyId]
	if current and current.token == token and current.phase == "Voting" then
		self:_abort(current, "VoteTimedOut")
	end
end)
```

After:

```lua
self:_afterInPhase(session, "Voting", Config.voteTimeoutSeconds, function(current: Session)
	self:_abort(current, "VoteTimedOut")
end)
```

Before (inline validation) and after (pure rule):

```lua
if typeof(placeId) ~= "number" or placeId ~= placeId or placeId <= 0
	or math.floor(placeId) ~= placeId then ... end

if not VoteRules.isValidPlaceId(placeId) then ... end
```

## 6. Not changing

- **`UIUtil` name.** A helper-style name, but it does hold one concept (the UI
  look and its builders). Renaming it is a move touching four widgets; leave it
  for a later step that does only the rename.
- **`Notify` replies inside `TeleportManager.requestTeleport`.** The state
  machine replies to the player on rejection, which mixes a reply effect into
  the domain. Moving it means changing the method's return contract; a later
  step, not a pure refactor.
- **`PartyService.buildView` and `getMemberPlayers` reading `Players`.** A
  read-only lookup of connected players; pulling it out would add a dependency
  parameter to every caller for no gain now.
- **`EVENT_NAMES` and `RemoteSet` both listing the events.** Luau cannot derive
  the record type from the list, so both are needed; they sit side by side.
- **Widget `build()` functions over 40 lines.** Flat, declarative layout code
  with no branches; splitting it would scatter one panel across functions.
- **`CountdownUI` loop using `task.wait`.** Client display only; the
  authoritative countdown stays on the server with `task.delay`.
- **Toast duration (4 seconds) as a literal.** A client-only display detail,
  used once.
- **Optimization.** No measurement exists, so nothing is tuned.
