--!strict
-- Party server bootstrap.
--
-- Wires untrusted client intents and the player lifecycle to PartyAPI, the
-- central server API that owns the authoritative PartyService and
-- TeleportManager. The client only ever sends intents; every decision is made on
-- the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PartyShared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local PartyAPI = require(script:WaitForChild("PartyAPI"))

-- Same RemoteEvents PartyAPI created: Remotes.get is idempotent on the server.
local remotes = Remotes.get()

-- Tell a single player they are no longer in any party (clears their HUD).
local function clearParty(player: Player)
	remotes.PartySync:FireClient(player, nil)
end

-- ---- client intents -------------------------------------------------------

remotes.CreateParty.OnServerEvent:Connect(function(player)
	local ok, result = PartyAPI.createParty(player)
	if not ok then
		remotes.Notify:FireClient(player, result)
	end
	-- On success, the roster fires Changed -> PartyAPI pushes the new view.
end)

remotes.JoinParty.OnServerEvent:Connect(function(player, partyId)
	if typeof(partyId) ~= "string" then
		remotes.Notify:FireClient(player, "Invalid party code.")
		return
	end
	local ok, result = PartyAPI.joinParty(player, partyId)
	if not ok then
		remotes.Notify:FireClient(player, result)
	end
end)

remotes.LeaveParty.OnServerEvent:Connect(function(player)
	PartyAPI.leaveParty(player.UserId)
	clearParty(player)
end)

remotes.RequestTeleport.OnServerEvent:Connect(function(player, placeId)
	PartyAPI.requestTeleport(player, placeId)
end)

remotes.SubmitVote.OnServerEvent:Connect(function(player, token, choice)
	if typeof(token) ~= "string" or typeof(choice) ~= "string" then
		return
	end
	PartyAPI.submitVote(player, token, choice)
end)

remotes.CancelTeleport.OnServerEvent:Connect(function(player, token)
	if typeof(token) ~= "string" then
		return
	end
	PartyAPI.cancelTeleport(player, token)
end)

-- ---- lifecycle ------------------------------------------------------------

Players.PlayerRemoving:Connect(function(player)
	PartyAPI.leaveParty(player.UserId)
end)
