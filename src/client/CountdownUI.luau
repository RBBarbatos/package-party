--!strict
-- The pre-teleport countdown overlay shown on every member's screen at once.
--
-- It displays a shrinking number and keeps a Cancel button live for the whole
-- duration, because any member may still call off the teleport. The server owns
-- the authoritative timer and performs the teleport; this is the visual mirror.

local Players = game:GetService("Players")

local UIUtil = require(script.Parent:WaitForChild("UIUtil"))

local CountdownUI = {}

local localPlayer = Players.LocalPlayer

local gui: ScreenGui? = nil
local titleLabel: TextLabel
local numberLabel: TextLabel
local cancelButton: TextButton

-- Bumped on every start/hide so a previous countdown loop stops cleanly.
local generation = 0
local onCancel: (() -> ())? = nil

local function build()
	local screen = Instance.new("ScreenGui")
	screen.Name = "PartyCountdown"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 70
	screen.Enabled = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(300, 240)
	panel.BackgroundColor3 = UIUtil.PANEL
	panel.Parent = screen
	UIUtil.corner(panel, 12)
	UIUtil.padding(panel, 18)

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.Padding = UDim.new(0, 10)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = panel

	titleLabel = UIUtil.label("Teleporting in", 20)
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.LayoutOrder = 1
	titleLabel.Parent = panel

	numberLabel = UIUtil.label("", 72)
	numberLabel.Font = Enum.Font.GothamBlack
	numberLabel.TextColor3 = UIUtil.ACCENT
	numberLabel.Size = UDim2.new(1, 0, 0, 90)
	numberLabel.LayoutOrder = 2
	numberLabel.Parent = panel

	cancelButton = UIUtil.button("Cancel", UIUtil.CANCEL)
	cancelButton.LayoutOrder = 3
	cancelButton.Parent = panel

	cancelButton.Activated:Connect(function()
		if onCancel then
			onCancel()
		end
	end)

	screen.Parent = localPlayer:WaitForChild("PlayerGui")
	gui = screen
end

-- Begin a `seconds`-long countdown. `cancel` is invoked if the player taps Cancel.
function CountdownUI.start(seconds: number, cancel: () -> ())
	if gui == nil then
		build()
	end
	onCancel = cancel

	generation += 1
	local myGeneration = generation

	titleLabel.Text = "Teleporting in"
	cancelButton.Visible = true
	;(gui :: ScreenGui).Enabled = true

	task.spawn(function()
		for remaining = seconds, 1, -1 do
			if generation ~= myGeneration then
				return
			end
			numberLabel.Text = tostring(remaining)
			task.wait(1)
		end
		if generation ~= myGeneration then
			return
		end
		-- Reached zero: the server is now teleporting; cancelling is no longer
		-- possible.
		numberLabel.Text = "0"
		titleLabel.Text = "Teleporting…"
		cancelButton.Visible = false
	end)
end

function CountdownUI.hide()
	generation += 1
	onCancel = nil
	if gui then
		gui.Enabled = false
	end
end

return CountdownUI
