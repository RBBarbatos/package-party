--!strict
-- The teleport consent prompt shown to party members.
--
-- Two modes share one panel:
--   * vote    - "X wants to teleport the party" with Accept / Cancel buttons.
--   * waiting - after you accept (or if you are the initiator): a live tally and a
--               Cancel button, because anyone may still call it off.
-- This widget only displays and reports the click; the server decides everything.

local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Types = require(ReplicatedStorage:WaitForChild("PartyShared"):WaitForChild("Types"))
local UIUtil = require(script.Parent:WaitForChild("UIUtil"))

local TeleportPromptUI = {}

local localPlayer = Players.LocalPlayer

local gui: ScreenGui? = nil
local titleLabel: TextLabel
local infoLabel: TextLabel
local progressLabel: TextLabel
local acceptButton: TextButton
local cancelButton: TextButton

-- Click handlers, swapped each time the panel is shown.
local onAccept: (() -> ())? = nil
local onCancel: (() -> ())? = nil

local function build()
	local screen = Instance.new("ScreenGui")
	screen.Name = "PartyTeleportPrompt"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 60
	screen.Enabled = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(340, 220)
	panel.BackgroundColor3 = UIUtil.PANEL
	panel.Parent = screen
	UIUtil.corner(panel, 12)
	UIUtil.padding(panel, 18)

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.Padding = UDim.new(0, 10)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = panel

	titleLabel = UIUtil.label("Party Teleport", 22)
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.LayoutOrder = 1
	titleLabel.Parent = panel

	infoLabel = UIUtil.label("", 16)
	infoLabel.Size = UDim2.new(1, 0, 0, 48)
	infoLabel.LayoutOrder = 2
	infoLabel.Parent = panel

	progressLabel = UIUtil.label("", 14)
	progressLabel.TextColor3 = UIUtil.ACCENT
	progressLabel.LayoutOrder = 3
	progressLabel.Parent = panel

	acceptButton = UIUtil.button("Accept", UIUtil.ACCEPT)
	acceptButton.LayoutOrder = 4
	acceptButton.Parent = panel

	cancelButton = UIUtil.button("Cancel", UIUtil.CANCEL)
	cancelButton.LayoutOrder = 5
	cancelButton.Parent = panel

	acceptButton.Activated:Connect(function()
		if onAccept then
			onAccept()
		end
	end)
	cancelButton.Activated:Connect(function()
		if onCancel then
			onCancel()
		end
	end)

	screen.Parent = localPlayer:WaitForChild("PlayerGui")
	gui = screen
end

local function ensure()
	if gui == nil then
		build()
	end
end

-- Show the Accept / Cancel prompt for a proposed teleport.
function TeleportPromptUI.showVote(request: Types.VoteRequest, accept: () -> (), cancel: () -> ())
	ensure()
	onAccept = accept
	onCancel = cancel
	titleLabel.Text = "Party Teleport"
	infoLabel.Text = `{request.initiatorName} wants to teleport the party.`
	progressLabel.Text = "Do you accept?"
	acceptButton.Visible = true
	cancelButton.Text = "Cancel"
	cancelButton.Visible = true
	;(gui :: ScreenGui).Enabled = true
end

-- Switch to the waiting view: you have accepted (or you started the vote), but the
-- round is not settled, so a Cancel stays available.
function TeleportPromptUI.showWaiting(cancel: () -> ())
	ensure()
	onAccept = nil
	onCancel = cancel
	titleLabel.Text = "Party Teleport"
	infoLabel.Text = "Waiting for everyone to accept…"
	acceptButton.Visible = false
	cancelButton.Text = "Cancel"
	cancelButton.Visible = true
	;(gui :: ScreenGui).Enabled = true
end

-- Update the live tally shown in either mode.
function TeleportPromptUI.updateProgress(progress: Types.VoteProgress)
	ensure()
	progressLabel.Text = `Accepted {progress.accepted} / {progress.required}`
end

function TeleportPromptUI.hide()
	if gui then
		gui.Enabled = false
	end
	onAccept = nil
	onCancel = nil
end

return TeleportPromptUI
