--!strict
-- Transient bottom-centre message used for errors ("party is full") and teleport
-- outcomes ("a member cancelled"). Auto-hides; a newer message replaces an older
-- one immediately.

local Players = game:GetService("Players")

local UIUtil = require(script.Parent:WaitForChild("UIUtil"))

local Toast = {}

local localPlayer = Players.LocalPlayer
local label: TextLabel? = nil
local generation = 0

local function build(): TextLabel
	local gui = Instance.new("ScreenGui")
	gui.Name = "PartyToast"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 50
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local l = Instance.new("TextLabel")
	l.AnchorPoint = Vector2.new(0.5, 1)
	l.Position = UDim2.new(0.5, 0, 1, -24)
	l.AutomaticSize = Enum.AutomaticSize.X
	l.Size = UDim2.fromOffset(0, 40)
	l.BackgroundColor3 = UIUtil.PANEL
	l.BackgroundTransparency = 0.05
	l.Font = Enum.Font.GothamMedium
	l.TextColor3 = UIUtil.TEXT
	l.TextSize = 16
	l.Text = ""
	l.Visible = false
	UIUtil.corner(l, 8)
	UIUtil.padding(l, 12)
	l.Parent = gui

	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	return l
end

-- Show `message` for a few seconds.
function Toast.show(message: string)
	if label == nil then
		label = build()
	end
	local l = label :: TextLabel
	l.Text = message
	l.Visible = true

	generation += 1
	local myGeneration = generation
	task.delay(4, function()
		if generation == myGeneration and label then
			label.Visible = false
		end
	end)
end

return Toast
