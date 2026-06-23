--!strict
-- Read-only view of the local player's party, updated only from the server's
-- PartySync broadcast. Exposes a Changed signal for the UI. The client never
-- mutates party state of its own accord.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage:WaitForChild("PartyShared"):WaitForChild("Types"))

local PartyController = {}

local current: Types.PartyView? = nil
local changed = Instance.new("BindableEvent")

PartyController.Changed = changed.Event

-- Apply the latest snapshot (or nil when the player is in no party).
function PartyController.set(view: Types.PartyView?)
	current = view
	changed:Fire(view)
end

function PartyController.get(): Types.PartyView?
	return current
end

return PartyController
