--!strict
-- The always-on party panel in the corner of the screen. Shows the roster and
-- phase and offers the Create / Join / Leave / Teleport actions. It only displays
-- state and forwards the player's intent; it never decides anything.

local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("PartyShared")
local Config = require(Shared:WaitForChild("Config"))
local Types = require(Shared:WaitForChild("Types"))
local UIUtil = require(script.Parent:WaitForChild("UIUtil"))

export type Callbacks = {
	onCreate: () -> (),
	onJoin: (code: string) -> (),
	onLeave: () -> (),
	onTeleport: (placeId: number) -> (),
}

local PartyHud = {}

local localPlayer = Players.LocalPlayer

local statusLabel: TextLabel
local membersLabel: TextLabel
local createButton: TextButton
local joinBox: TextBox
local joinButton: TextButton
local placeBox: TextBox
local teleportButton: TextButton
local leaveButton: TextButton

local function styledBox(placeholder: string): TextBox
	local box = Instance.new("TextBox")
	box.BackgroundColor3 = Color3.fromRGB(46, 49, 60)
	box.Font = Enum.Font.Gotham
	box.PlaceholderText = placeholder
	box.Text = ""
	box.TextColor3 = UIUtil.TEXT
	box.PlaceholderColor3 = Color3.fromRGB(150, 154, 165)
	box.TextSize = 14
	box.ClearTextOnFocus = false
	box.Size = UDim2.new(1, 0, 0, 32)
	UIUtil.corner(box, 8)
	UIUtil.padding(box, 8)
	return box
end

local function build()
	local screen = Instance.new("ScreenGui")
	screen.Name = "PartyHud"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 40
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0, 0)
	panel.Position = UDim2.new(0, 16, 0, 16)
	panel.Size = UDim2.fromOffset(240, 0)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	panel.BackgroundColor3 = UIUtil.PANEL
	panel.BackgroundTransparency = 0.05
	panel.Parent = screen
	UIUtil.corner(panel, 12)
	UIUtil.padding(panel, 14)

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = panel

	local title = UIUtil.label("Party", 20)
	title.Font = Enum.Font.GothamBold
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.LayoutOrder = 1
	title.Parent = panel

	statusLabel = UIUtil.label("Not in a party", 14)
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left
	statusLabel.TextColor3 = UIUtil.ACCENT
	statusLabel.LayoutOrder = 2
	statusLabel.Parent = panel

	membersLabel = UIUtil.label("", 14)
	membersLabel.TextXAlignment = Enum.TextXAlignment.Left
	membersLabel.TextYAlignment = Enum.TextYAlignment.Top
	membersLabel.AutomaticSize = Enum.AutomaticSize.Y
	membersLabel.Size = UDim2.new(1, 0, 0, 0)
	membersLabel.LayoutOrder = 3
	membersLabel.Parent = panel

	createButton = UIUtil.button("Create Party", UIUtil.ACCENT)
	createButton.LayoutOrder = 4
	createButton.Parent = panel

	joinBox = styledBox("party code (e.g. party-1)")
	joinBox.LayoutOrder = 5
	joinBox.Parent = panel

	joinButton = UIUtil.button("Join Party", UIUtil.ACCENT)
	joinButton.LayoutOrder = 6
	joinButton.Parent = panel

	placeBox = styledBox("destination place id")
	placeBox.LayoutOrder = 7
	placeBox.Parent = panel

	teleportButton = UIUtil.button("Teleport Party", UIUtil.ACCEPT)
	teleportButton.LayoutOrder = 8
	teleportButton.Parent = panel

	leaveButton = UIUtil.button("Leave Party", UIUtil.CANCEL)
	leaveButton.LayoutOrder = 9
	leaveButton.Parent = panel

	screen.Parent = localPlayer:WaitForChild("PlayerGui")
end

-- Wire the buttons to the supplied intents, then render the empty state.
function PartyHud.init(callbacks: Callbacks)
	build()

	createButton.Activated:Connect(callbacks.onCreate)
	joinButton.Activated:Connect(function()
		callbacks.onJoin(joinBox.Text)
	end)
	leaveButton.Activated:Connect(callbacks.onLeave)
	teleportButton.Activated:Connect(function()
		local placeId = tonumber(placeBox.Text) or 0
		callbacks.onTeleport(placeId)
	end)

	PartyHud.render(nil)
end

-- Reflect the latest snapshot: roster, phase, and which actions are available.
function PartyHud.render(view: Types.PartyView?)
	local inParty = view ~= nil

	createButton.Visible = not inParty
	joinBox.Visible = not inParty
	joinButton.Visible = not inParty
	placeBox.Visible = inParty
	teleportButton.Visible = inParty
	leaveButton.Visible = inParty

	if not view then
		statusLabel.Text = "Not in a party"
		membersLabel.Text = ""
		return
	end

	statusLabel.Text = `{view.partyId}  •  {view.phase}`

	local lines: { string } = {}
	for _, member in view.members do
		local tag = if member.isLeader then "  (leader)" else ""
		table.insert(lines, `• {member.name}{tag}`)
	end
	membersLabel.Text = `Members ({#view.members}/{Config.maxPartySize}):\n` .. table.concat(lines, "\n")

	-- A teleport can only be started while the party is idle.
	teleportButton.Active = view.phase == "Idle"
	teleportButton.AutoButtonColor = view.phase == "Idle"
	teleportButton.BackgroundColor3 = if view.phase == "Idle"
		then UIUtil.ACCEPT
		else Color3.fromRGB(70, 74, 86)
end

return PartyHud
