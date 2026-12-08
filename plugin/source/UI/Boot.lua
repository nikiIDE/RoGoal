--!strict

-- Opening: a short hello, then two shutters slide apart. Click to skip.

local Root = script.Parent.Parent
local Motion = require(Root.UI.Motion)
local Theme = require(Root.UI.Theme)

local Boot = {}

local function shutter(parent: Instance, anchorY: number): Frame
	local half = Instance.new("Frame")
	half.AnchorPoint = Vector2.new(0, anchorY)
	half.Position = UDim2.fromScale(0, anchorY)
	half.Size = UDim2.new(1, 0, 0.5, 1)
	half.BackgroundColor3 = Theme.Background
	half.BorderSizePixel = 0
	half.Parent = parent

	local edge = Instance.new("Frame")
	edge.AnchorPoint = Vector2.new(0, 1 - anchorY)
	edge.Position = UDim2.fromScale(0, 1 - anchorY)
	edge.Size = UDim2.new(1, 0, 0, 1)
	edge.BackgroundColor3 = Theme.Accent
	edge.BorderSizePixel = 0
	edge.Parent = half
	return half
end

function Boot.Play(parent: GuiObject, onOpen: () -> ())
	if Motion.Off() then
		onOpen()
		return
	end

	local cover = Instance.new("TextButton")
	cover.Name = "Boot"
	cover.Text = ""
	cover.AutoButtonColor = false
	cover.BackgroundTransparency = 1
	cover.Size = UDim2.fromScale(1, 1)
	cover.ClipsDescendants = true
	cover.ZIndex = 60
	cover.Parent = parent

	local top = shutter(cover, 0)
	local bottom = shutter(cover, 1)

	local caption = Instance.new("TextLabel")
	caption.BackgroundTransparency = 1
	caption.AnchorPoint = Vector2.new(0.5, 0.5)
	caption.Position = UDim2.new(0.5, 0, 0.5, -20)
	caption.Size = UDim2.new(1, -24, 0, 28)
	caption.Font = Enum.Font.Code
	caption.TextSize = 16
	caption.TextColor3 = Theme.Text
	caption.Text = ""
	caption.ZIndex = 3
	caption.Parent = cover

	local skipped = false
	cover.Activated:Connect(function()
		skipped = true
	end)

	local function hold(seconds: number)
		local waited = 0
		while waited < seconds and not skipped and cover.Parent do
			waited += task.wait()
		end
	end

	task.spawn(function()
		hold(0.15)
		Motion.Type(caption, "Waking up...")
		hold(0.75)
		Motion.Type(caption, "At your service.")
		hold(1)
		if not cover.Parent then
			return
		end

		caption.Visible = false
		onOpen()
		local style = Enum.EasingStyle.Quint
		local way = Enum.EasingDirection.InOut
		Motion.Tween(top, 0.65, {Position = UDim2.new(0, 0, -0.5, -2)}, style, way)
		Motion.Tween(bottom, 0.65, {Position = UDim2.new(0, 0, 1.5, 2)}, style, way)
		task.wait(0.7)
		cover:Destroy()
	end)
end

return Boot
