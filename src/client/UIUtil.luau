--!strict
-- Small helpers for building the party UI. Keeps the look consistent and the
-- widget modules free of repetitive Instance boilerplate.

local UIUtil = {}

UIUtil.ACCENT = Color3.fromRGB(88, 130, 255)
UIUtil.ACCEPT = Color3.fromRGB(64, 170, 96)
UIUtil.CANCEL = Color3.fromRGB(206, 74, 74)
UIUtil.PANEL = Color3.fromRGB(28, 30, 38)
UIUtil.TEXT = Color3.fromRGB(240, 242, 248)

-- Round the corners of a GUI object.
function UIUtil.corner(instance: GuiObject, radius: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = instance
	return c
end

-- Add uniform padding inside a GUI object.
function UIUtil.padding(instance: GuiObject, px: number): UIPadding
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, px)
	p.PaddingBottom = UDim.new(0, px)
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.Parent = instance
	return p
end

-- A styled text label.
function UIUtil.label(text: string, size: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamMedium
	l.Text = text
	l.TextColor3 = UIUtil.TEXT
	l.TextSize = size
	l.TextWrapped = true
	l.Size = UDim2.new(1, 0, 0, size + 6)
	return l
end

-- A styled text button.
function UIUtil.button(text: string, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.AutoButtonColor = true
	b.BackgroundColor3 = color
	b.Font = Enum.Font.GothamBold
	b.Text = text
	b.TextColor3 = UIUtil.TEXT
	b.TextSize = 16
	b.Size = UDim2.new(1, 0, 0, 38)
	UIUtil.corner(b, 8)
	return b
end

return UIUtil
