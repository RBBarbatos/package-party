--!strict
-- Party server bootstrap.
--
-- Creates the RemoteEvent surface, wires untrusted client intents to the
-- authoritative PartyService and TeleportManager, and keeps every member's client
-- in sync with a read-only PartyView. The client only ever sends intents; every
-- decision is made here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage:WaitForChild("PartyShared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local PartyService = require(script:WaitForChild("PartyService"))
local TeleportManager = require(script:WaitForChild("TeleportManager"))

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

-- Tell a single player they are no longer in any party (clears their HUD).
local function clearParty(player: Player)
	remotes.PartySync:FireClient(player, nil)
end

-- ---- client intents -------------------------------------------------------

remotes.CreateParty.OnServerEvent:Connect(function(player)
	local ok, result = partyService:create(player)
	if not ok then
		remotes.Notify:FireClient(player, result)
	end
	-- On success, create() fires Changed -> syncParty pushes the new view.
end)

remotes.JoinParty.OnServerEvent:Connect(function(player, partyId)
	if typeof(partyId) ~= "string" then
		remotes.Notify:FireClient(player, "Invalid party code.")
		return
	end
	local ok, result = partyService:join(player, partyId)
	if not ok then
		remotes.Notify:FireClient(player, result)
	end
end)

remotes.LeaveParty.OnServerEvent:Connect(function(player)
	local partyId = partyService:getPartyIdOf(player.UserId)
	if partyId then
		teleportManager:onMemberLeft(player.UserId, partyId)
	end
	partyService:leave(player.UserId)
	clearParty(player)
end)

remotes.RequestTeleport.OnServerEvent:Connect(function(player, placeId)
	teleportManager:requestTeleport(player, placeId)
end)

remotes.SubmitVote.OnServerEvent:Connect(function(player, token, choice)
	if typeof(token) ~= "string" or typeof(choice) ~= "string" then
		return
	end
	teleportManager:submitVote(player, token, choice)
end)

remotes.CancelTeleport.OnServerEvent:Connect(function(player, token)
	if typeof(token) ~= "string" then
		return
	end
	teleportManager:cancel(player, token)
end)

-- ---- lifecycle ------------------------------------------------------------

partyService.Changed:Connect(function(partyId)
	syncParty(partyId)
end)

Players.PlayerRemoving:Connect(function(player)
	local partyId = partyService:getPartyIdOf(player.UserId)
	if partyId then
		teleportManager:onMemberLeft(player.UserId, partyId)
	end
	partyService:leave(player.UserId)
end)
