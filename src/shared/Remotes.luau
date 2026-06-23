--!strict
-- The RemoteEvent surface shared by the party server and client.
--
-- On the server the folder and its events are created on first call (idempotent);
-- on the client we wait for the server to have created them. Either side gets the
-- same typed RemoteSet, so there is a single source of truth for remote names.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(script.Parent:WaitForChild("Config"))

-- Every RemoteEvent the party system uses, grouped by direction.
local EVENT_NAMES = {
	-- client -> server intents
	"CreateParty",
	"JoinParty",
	"LeaveParty",
	"RequestTeleport",
	"SubmitVote",
	"CancelTeleport",
	-- server -> client snapshots / prompts
	"PartySync",
	"VoteRequested",
	"VoteProgress",
	"CountdownStarted",
	"TeleportAborted",
	"Notify",
}

export type RemoteSet = {
	-- client -> server
	CreateParty: RemoteEvent,
	JoinParty: RemoteEvent,
	LeaveParty: RemoteEvent,
	RequestTeleport: RemoteEvent,
	SubmitVote: RemoteEvent,
	CancelTeleport: RemoteEvent,
	-- server -> client
	PartySync: RemoteEvent,
	VoteRequested: RemoteEvent,
	VoteProgress: RemoteEvent,
	CountdownStarted: RemoteEvent,
	TeleportAborted: RemoteEvent,
	Notify: RemoteEvent,
}

local Remotes = {}

-- Get (server) or wait for (client) the shared RemoteEvent set.
function Remotes.get(): RemoteSet
	local isServer = RunService:IsServer()

	local folder: Folder
	if isServer then
		local existing = ReplicatedStorage:FindFirstChild(Config.remotesFolderName)
		if existing and existing:IsA("Folder") then
			folder = existing
		else
			folder = Instance.new("Folder")
			folder.Name = Config.remotesFolderName
			folder.Parent = ReplicatedStorage
		end
	else
		folder = ReplicatedStorage:WaitForChild(Config.remotesFolderName) :: Folder
	end

	local set: { [string]: RemoteEvent } = {}
	for _, name in EVENT_NAMES do
		if isServer then
			local existing = folder:FindFirstChild(name)
			if existing and existing:IsA("RemoteEvent") then
				set[name] = existing
			else
				local event = Instance.new("RemoteEvent")
				event.Name = name
				event.Parent = folder
				set[name] = event
			end
		else
			set[name] = folder:WaitForChild(name) :: RemoteEvent
		end
	end

	return set :: any
end

return Remotes
