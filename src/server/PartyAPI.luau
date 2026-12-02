--!strict
-- The central server API of the party package.
--
-- This is the one module that server-side consumers (this package's bootstrap,
-- other packages, scripts) require. It owns this server's single PartyService
-- and TeleportManager, keeps every member's client in sync with a read-only
-- PartyView, and exposes the public operations with typed signatures. Every
-- decision is still made by the services behind it; this module only delegates.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage:WaitForChild("PartyShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))

local PartyService = require(script.Parent:WaitForChild("PartyService"))
local TeleportManager = require(script.Parent:WaitForChild("TeleportManager"))

local remotes = Remotes.get()
local partyService = PartyService.new()

-- Forward declaration: TeleportManager calls back into this to re-sync the HUD
-- whenever a teleport phase changes, and syncParty needs the manager's phase.
local syncParty: (partyId: string) -> ()

-- The real teleport. Fails closed: any error is surfaced as a failed teleport so
-- the manager can tell the party rather than silently doing nothing.
local function doTeleport(placeId: number, players: { Player }): (boolean, string?)
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(placeId, players)
	end)
	return ok, if ok then nil else tostring(err)
end

local teleportManager = TeleportManager.new({
	remotes = remotes,
	partyService = partyService,
	teleport = doTeleport,
	onPhaseChanged = function(partyId: string)
		syncParty(partyId)
	end,
})

-- Push a fresh read-only snapshot of a party to all of its members.
function syncParty(partyId: string)
	local party = partyService:getParty(partyId)
	if not party then
		return
	end
	local view = partyService:buildView(party, teleportManager:getPhase(partyId))
	for _, player in partyService:getMemberPlayers(party) do
		remotes.PartySync:FireClient(player, view)
	end
end

partyService.Changed:Connect(function(partyId)
	syncParty(partyId)
end)

local PartyAPI = {}

-- Fires (partyId: string) whenever a party's roster changes. The party may
-- already be disbanded, so always look it up before use.
PartyAPI.Changed = partyService.Changed :: RBXScriptSignal

-- Create a new party led by `player`. Returns (true, partyId) on success, or
-- (false, message) explaining why it could not be created.
function PartyAPI.createParty(player: Player): (boolean, string)
	return partyService:create(player)
end

-- Add `player` to an existing party, enforcing the capacity cap. Returns
-- (true, partyId) on success, or (false, message).
function PartyAPI.joinParty(player: Player, partyId: string): (boolean, string)
	return partyService:join(player, partyId)
end

-- Remove a member from their party. Any teleport round they take part in is
-- aborted first (fail closed), so the remaining members are still notified.
-- Returns the affected partyId, if any.
function PartyAPI.leaveParty(userId: number): string?
	local partyId = partyService:getPartyIdOf(userId)
	if partyId then
		teleportManager:onMemberLeft(userId, partyId)
	end
	return partyService:leave(userId)
end

-- Ask to teleport the whole party of `player` to `placeId`. `placeId` may be
-- untrusted input; it is validated before a voting round opens.
function PartyAPI.requestTeleport(player: Player, placeId: any)
	teleportManager:requestTeleport(player, placeId)
end

-- Record a required voter's answer for the round identified by `token`.
-- Anything other than "Accept" or "Cancel" is ignored.
function PartyAPI.submitVote(player: Player, token: string, choice: string)
	teleportManager:submitVote(player, token, choice)
end

-- Cancel the round identified by `token`, during voting or the countdown.
function PartyAPI.cancelTeleport(player: Player, token: string)
	teleportManager:cancel(player, token)
end

-- The id of the party `userId` belongs to, or nil.
function PartyAPI.getPartyIdOf(userId: number): string?
	return partyService:getPartyIdOf(userId)
end

-- The teleport phase a party is in ("Idle" when no round is running).
function PartyAPI.getPhase(partyId: string): Types.PartyPhase
	return teleportManager:getPhase(partyId)
end

-- A read-only snapshot of a party, or nil if it does not exist.
function PartyAPI.getView(partyId: string): Types.PartyView?
	local party = partyService:getParty(partyId)
	if not party then
		return nil
	end
	return partyService:buildView(party, teleportManager:getPhase(partyId))
end

return PartyAPI
