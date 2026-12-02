--!strict
-- Player-facing text for why a teleport round ended without teleporting. Pure:
-- takes an abort reason and returns a string.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage:WaitForChild("PartyShared"):WaitForChild("Types"))

local AbortMessage = {}

-- Friendly text for why a round ended without teleporting.
function AbortMessage.describe(reason: Types.AbortReason): string
	if reason == "MemberCancelled" then
		return "A member cancelled the teleport."
	elseif reason == "VoteTimedOut" then
		return "The teleport timed out - someone did not respond."
	elseif reason == "MemberLeft" then
		return "A member left, so the teleport was cancelled."
	elseif reason == "CountdownCancelled" then
		return "The teleport was cancelled during the countdown."
	elseif reason == "TeleportFailed" then
		return "The teleport could not be completed. Please try again."
	elseif reason == "PartyDisbanded" then
		return "The party was disbanded."
	end
	return "The teleport was cancelled."
end

return AbortMessage
