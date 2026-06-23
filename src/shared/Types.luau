--!strict
-- Shared party types, read by both the server and the client.
--
-- The client receives PartyView / vote / countdown payloads over RemoteEvents and
-- treats them as strictly read-only snapshots. The server is the only authority
-- over the roster and over any teleport decision.

-- A member's choice in a teleport vote. Anything that is not an explicit "Accept"
-- (including a timeout or a disconnect) resolves as "Cancel".
export type VoteChoice = "Accept" | "Cancel"

-- The lifecycle phase a party is currently in.
--   Idle      - no teleport in progress.
--   Voting    - waiting for every required member to Accept.
--   Countdown - everyone accepted; the final countdown is running.
export type PartyPhase = "Idle" | "Voting" | "Countdown"

-- Reason a teleport round ended without teleporting. Sent to clients so the UI
-- can explain what happened.
export type AbortReason =
	"MemberCancelled"
	| "VoteTimedOut"
	| "MemberLeft"
	| "CountdownCancelled"
	| "TeleportFailed"
	| "PartyDisbanded"

-- A single member as shown in the UI.
export type PartyMemberView = {
	userId: number,
	name: string,
	isLeader: boolean,
}

-- A read-only snapshot of a party, replicated to its members.
export type PartyView = {
	partyId: string,
	leaderUserId: number,
	phase: PartyPhase,
	members: { PartyMemberView },
}

-- Payload sent to a member who must vote on a proposed teleport.
export type VoteRequest = {
	-- Identifies the vote round; every later message about this round carries it.
	-- A message with a stale token is ignored.
	token: string,
	initiatorName: string,
	-- Place the party would teleport to. Shown for context only.
	placeId: number,
	-- Seconds the member has to respond before the vote defaults to Cancel.
	timeoutSeconds: number,
}

-- Progress snapshot of the current vote, sent to every member so each one can see
-- how many people still need to accept.
export type VoteProgress = {
	token: string,
	accepted: number,
	required: number,
}

-- Payload that starts the synchronized countdown on every member's screen.
export type CountdownStart = {
	token: string,
	seconds: number,
}

-- Sent to every member when a teleport round ends without teleporting.
export type AbortPayload = {
	reason: AbortReason,
}

return {}
