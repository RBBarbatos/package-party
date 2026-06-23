--!strict
-- Party client bootstrap.
--
-- Connects the server's read-only broadcasts to the UI: the party HUD, the
-- Accept/Cancel vote prompt, and the synchronized countdown. The client only ever
-- displays state and forwards the local player's intent; it never decides the
-- outcome of a vote or runs the authoritative timer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PartyShared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))

local PartyController = require(script:WaitForChild("PartyController"))
local PartyHud = require(script:WaitForChild("PartyHud"))
local TeleportPromptUI = require(script:WaitForChild("TeleportPromptUI"))
local CountdownUI = require(script:WaitForChild("CountdownUI"))
local Toast = require(script:WaitForChild("Toast"))

local remotes = Remotes.get()

-- The token of the teleport round we currently have UI open for, or nil. Used to
-- ignore messages from a round we are not displaying and to detect the initiator
-- (who never receives VoteRequested).
local activeToken: string? = nil

local function closeTeleportUI()
	activeToken = nil
	TeleportPromptUI.hide()
	CountdownUI.hide()
end

-- Friendly text for why a round ended without teleporting.
local function describeAbort(reason: Types.AbortReason): string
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

-- ---- HUD intents ----------------------------------------------------------

PartyHud.init({
	onCreate = function()
		remotes.CreateParty:FireServer()
	end,
	onJoin = function(code)
		remotes.JoinParty:FireServer(code)
	end,
	onLeave = function()
		remotes.LeaveParty:FireServer()
	end,
	onTeleport = function(placeId)
		remotes.RequestTeleport:FireServer(placeId)
	end,
})

PartyController.Changed:Connect(function(view)
	PartyHud.render(view)
	-- If we are no longer in a party, make sure no teleport UI lingers.
	if view == nil then
		closeTeleportUI()
	end
end)

-- ---- server broadcasts ----------------------------------------------------

remotes.PartySync.OnClientEvent:Connect(function(view: Types.PartyView?)
	PartyController.set(view)
end)

remotes.VoteRequested.OnClientEvent:Connect(function(request: Types.VoteRequest)
	activeToken = request.token
	TeleportPromptUI.showVote(request, function()
		-- Accept: tell the server, then wait (a Cancel is still allowed).
		remotes.SubmitVote:FireServer(request.token, "Accept")
		TeleportPromptUI.showWaiting(function()
			remotes.CancelTeleport:FireServer(request.token)
		end)
	end, function()
		-- Cancel: abort the whole round.
		remotes.CancelTeleport:FireServer(request.token)
		closeTeleportUI()
	end)
end)

remotes.VoteProgress.OnClientEvent:Connect(function(progress: Types.VoteProgress)
	-- The initiator never receives VoteRequested, so the first progress of a new
	-- round opens their waiting view.
	if activeToken == nil then
		activeToken = progress.token
		TeleportPromptUI.showWaiting(function()
			remotes.CancelTeleport:FireServer(progress.token)
		end)
	end
	if activeToken == progress.token then
		TeleportPromptUI.updateProgress(progress)
	end
end)

remotes.CountdownStarted.OnClientEvent:Connect(function(payload: Types.CountdownStart)
	activeToken = payload.token
	TeleportPromptUI.hide()
	CountdownUI.start(payload.seconds, function()
		remotes.CancelTeleport:FireServer(payload.token)
		closeTeleportUI()
	end)
end)

remotes.TeleportAborted.OnClientEvent:Connect(function(payload: Types.AbortPayload)
	closeTeleportUI()
	Toast.show(describeAbort(payload.reason))
end)

remotes.Notify.OnClientEvent:Connect(function(message: string)
	Toast.show(message)
end)
