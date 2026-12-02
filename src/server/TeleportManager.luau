--!strict
-- Server-authoritative teleport agreement, one round per party at a time.
--
-- A group teleport is a contract: it proceeds only when every required member
-- explicitly Accepts and no one cancels - before OR during the countdown.
-- Silence (timeout), a disconnect, an explicit Cancel, or a TeleportService error
-- all resolve the round as an abort. Fail closed: never teleport on uncertainty.
--
-- Round tokens
-- ------------
-- Each round is stamped with a unique token. Every timer and every client message
-- carries that token, and we ignore any that does not match the party's current
-- session. This is what stops a late vote-timeout or a stale countdown timer from
-- a previous round from ever affecting a new one.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PartyShared")
local Config = require(Shared:WaitForChild("Config"))
local Types = require(Shared:WaitForChild("Types"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local PartyService = require(script.Parent:WaitForChild("PartyService"))
local VoteRules = require(script.Parent:WaitForChild("VoteRules"))

-- The phases a running round can be in (a party with no round is "Idle").
type RoundPhase = "Voting" | "Countdown"

-- Internal per-round state.
type Session = {
	token: string,
	partyId: string,
	initiatorUserId: number,
	placeId: number,
	phase: RoundPhase,
	-- Required voters: every member except the initiator. Value is whether they
	-- have accepted yet. A userId absent from this map is not a required voter.
	votes: { [number]: boolean },
	requiredCount: number,
	acceptedCount: number,
}

export type Dependencies = {
	remotes: Remotes.RemoteSet,
	partyService: PartyService.PartyService,
	-- Performs the real teleport. Returns ok plus an optional error message.
	teleport: (placeId: number, players: { Player }) -> (boolean, string?),
	-- Called whenever a party's phase changes, so the caller can re-sync the HUD.
	onPhaseChanged: (partyId: string) -> (),
}

local TeleportManager = {}
TeleportManager.__index = TeleportManager

export type TeleportManager = typeof(setmetatable(
	{} :: {
		_deps: Dependencies,
		_sessions: { [string]: Session },
		_nextToken: number,
	},
	TeleportManager
))

function TeleportManager.new(deps: Dependencies): TeleportManager
	return setmetatable({
		_deps = deps,
		_sessions = {},
		_nextToken = 0,
	}, TeleportManager)
end

-- The phase a party is currently in, for HUD snapshots.
function TeleportManager.getPhase(self: TeleportManager, partyId: string): Types.PartyPhase
	local session = self._sessions[partyId]
	return if session then session.phase else "Idle"
end

-- Run `action` after `seconds`, but only if the same round is still current and
-- still in `phase`. The token guard turns a late timer from a round that already
-- advanced or ended into a no-op.
function TeleportManager._afterInPhase(
	self: TeleportManager,
	session: Session,
	phase: RoundPhase,
	seconds: number,
	action: (current: Session) -> ()
)
	local token = session.token
	local partyId = session.partyId
	task.delay(seconds, function()
		local current = self._sessions[partyId]
		if current and current.token == token and current.phase == phase then
			action(current)
		end
	end)
end

-- Fire a RemoteEvent to every currently-connected member of a party.
function TeleportManager._fireToParty(self: TeleportManager, partyId: string, event: RemoteEvent, payload: any)
	local party = self._deps.partyService:getParty(partyId)
	if not party then
		return
	end
	for _, player in self._deps.partyService:getMemberPlayers(party) do
		event:FireClient(player, payload)
	end
end

-- Broadcast the live tally so every member's UI can show how many still need to
-- accept. The initiator's client opens its "waiting" view from the first one.
function TeleportManager._broadcastProgress(self: TeleportManager, session: Session)
	local progress: Types.VoteProgress = {
		token = session.token,
		accepted = session.acceptedCount,
		required = session.requiredCount,
	}
	self:_fireToParty(session.partyId, self._deps.remotes.VoteProgress, progress)
end

-- A member asks to teleport the whole party to `placeId`. Opens a voting round.
function TeleportManager.requestTeleport(self: TeleportManager, player: Player, placeId: any)
	local remotes = self._deps.remotes

	-- Validate the destination: a positive integer place id.
	if not VoteRules.isValidPlaceId(placeId) then
		remotes.Notify:FireClient(player, "That destination is not valid.")
		return
	end

	local party = self._deps.partyService:getPartyOf(player.UserId)
	if not party then
		remotes.Notify:FireClient(player, "You are not in a party.")
		return
	end

	if self._sessions[party.id] then
		remotes.Notify:FireClient(player, "A teleport vote is already in progress.")
		return
	end

	-- Required voters = everyone except the initiator.
	local votes, requiredCount = VoteRules.requiredVoters(party.memberIds, player.UserId)

	self._nextToken += 1
	local session: Session = {
		token = tostring(self._nextToken),
		partyId = party.id,
		initiatorUserId = player.UserId,
		placeId = placeId,
		phase = "Voting",
		votes = votes,
		requiredCount = requiredCount,
		acceptedCount = 0,
	}
	self._sessions[party.id] = session

	-- Solo party: no one else to consult, so go straight to the countdown.
	if requiredCount == 0 then
		self:_startCountdown(session)
		return
	end

	self:_openVote(session, party, player)
end

-- A new round has required voters: prompt them, publish the opening tally, and
-- arm the vote timeout.
function TeleportManager._openVote(
	self: TeleportManager,
	session: Session,
	party: PartyService.Party,
	initiator: Player
)
	-- Prompt every other member to vote.
	local request: Types.VoteRequest = {
		token = session.token,
		initiatorName = initiator.DisplayName,
		placeId = session.placeId,
		timeoutSeconds = Config.voteTimeoutSeconds,
	}
	for _, member in self._deps.partyService:getMemberPlayers(party) do
		if member.UserId ~= initiator.UserId then
			self._deps.remotes.VoteRequested:FireClient(member, request)
		end
	end
	-- Then send the opening tally to everyone (the initiator included).
	self:_broadcastProgress(session)
	self._deps.onPhaseChanged(session.partyId)

	-- Fail closed: if a member never answers in time, their vote becomes a Cancel,
	-- which aborts the round. The token guard makes this timer a no-op if the round
	-- already advanced or ended.
	self:_afterInPhase(session, "Voting", Config.voteTimeoutSeconds, function(current: Session)
		self:_abort(current, "VoteTimedOut")
	end)
end

-- A required voter responds. `choice` is untrusted client input.
function TeleportManager.submitVote(self: TeleportManager, player: Player, token: string, choice: string)
	local party = self._deps.partyService:getPartyOf(player.UserId)
	if not party then
		return
	end
	local session = self._sessions[party.id]
	-- Ignore stale rounds or votes that arrive after voting has closed.
	if not session or session.token ~= token or session.phase ~= "Voting" then
		return
	end
	-- Only a required voter has an entry; the initiator and outsiders do not.
	if session.votes[player.UserId] == nil then
		return
	end

	if choice == "Cancel" then
		self:_abort(session, "MemberCancelled")
		return
	end
	if choice ~= "Accept" then
		return -- malformed; ignore.
	end
	if session.votes[player.UserId] == true then
		return -- already counted.
	end

	session.votes[player.UserId] = true
	session.acceptedCount += 1
	self:_broadcastProgress(session)

	-- Unanimous: every required member has explicitly accepted.
	if session.acceptedCount >= session.requiredCount then
		self:_startCountdown(session)
	end
end

-- A member cancels. Valid during voting and during the countdown alike.
function TeleportManager.cancel(self: TeleportManager, player: Player, token: string)
	local party = self._deps.partyService:getPartyOf(player.UserId)
	if not party then
		return
	end
	local session = self._sessions[party.id]
	if not session or session.token ~= token then
		return
	end
	local reason: Types.AbortReason = if session.phase == "Countdown"
		then "CountdownCancelled"
		else "MemberCancelled"
	self:_abort(session, reason)
end

-- A participant leaving mid-round means we no longer have everyone's explicit
-- consent. Fail closed and abort. Called before the member is removed from the
-- roster so the remaining members are still notified.
function TeleportManager.onMemberLeft(self: TeleportManager, userId: number, partyId: string)
	local session = self._sessions[partyId]
	if not session then
		return
	end
	if userId == session.initiatorUserId or session.votes[userId] ~= nil then
		self:_abort(session, "MemberLeft")
	end
end

-- Everyone accepted (or the party was solo): run the synchronized countdown,
-- keeping a working Cancel for every member until the moment of teleport.
function TeleportManager._startCountdown(self: TeleportManager, session: Session)
	session.phase = "Countdown"

	local payload: Types.CountdownStart = {
		token = session.token,
		seconds = Config.countdownSeconds,
	}
	self:_fireToParty(session.partyId, self._deps.remotes.CountdownStarted, payload)
	self._deps.onPhaseChanged(session.partyId)

	self:_afterInPhase(session, "Countdown", Config.countdownSeconds, function(current: Session)
		self:_finish(current)
	end)
end

-- The countdown completed with no cancellation: perform the teleport.
function TeleportManager._finish(self: TeleportManager, session: Session)
	local partyId = session.partyId
	-- Clear the round first so no late timer or message can affect it.
	self._sessions[partyId] = nil

	local party = self._deps.partyService:getParty(partyId)
	if not party then
		self._deps.onPhaseChanged(partyId)
		return
	end

	local players = self._deps.partyService:getMemberPlayers(party)
	if #players > 0 then
		local ok, err = self._deps.teleport(session.placeId, players)
		if not ok then
			warn(`[Party] Teleport failed for {partyId}: {tostring(err)}`)
			local payload: Types.AbortPayload = { reason = "TeleportFailed" }
			self:_fireToParty(partyId, self._deps.remotes.TeleportAborted, payload)
		end
	end
	self._deps.onPhaseChanged(partyId)
end

-- End a round without teleporting and tell every member why.
function TeleportManager._abort(self: TeleportManager, session: Session, reason: Types.AbortReason)
	local partyId = session.partyId
	-- Drop the session before notifying so a re-entrant request starts clean.
	self._sessions[partyId] = nil
	local payload: Types.AbortPayload = { reason = reason }
	self:_fireToParty(partyId, self._deps.remotes.TeleportAborted, payload)
	self._deps.onPhaseChanged(partyId)
end

return TeleportManager
