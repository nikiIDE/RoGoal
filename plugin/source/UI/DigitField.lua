--!strict

-- Six cells drawn under one invisible TextBox, so typing & pasting stay native.

local Root = script.Parent.Parent
local Layout = require(Root.UI.ReferenceLayout)
local Motion = require(Root.UI.Motion)
local Primitives = require(Root.UI.Primitives)
local Theme = require(Root.UI.Theme)

local LENGTH = 6

type Cell = {label: TextLabel, outline: UIStroke, scale: UIScale}

local DigitField = {}

local function buildCell(row: Frame, order: number): Cell
	local cell = Instance.new("Frame")
	cell.LayoutOrder = order
	cell.Size = UDim2.new(0, 34, 1, 0)
	cell.BackgroundColor3 = Theme.Background
	cell.BorderSizePixel = 0
	cell.Parent = row
	Primitives.Corner(cell, 8)
	local outline = Primitives.Stroke(cell, Theme.BorderSoft)

	local digit = Instance.new("TextLabel")
	digit.BackgroundTransparency = 1
	digit.Size = UDim2.fromScale(1, 1)
	digit.Font = Enum.Font.Code
	digit.TextSize = 22
	digit.TextColor3 = Theme.Text
	digit.Text = ""
	digit.Parent = cell
	local scale = Instance.new("UIScale")
	scale.Parent = digit

	return {label = digit, outline = outline, scale = scale}
end

function DigitField.new(parent: Instance)
	local host = Instance.new("Frame")
	host.Name = "DigitField"
	host.BackgroundTransparency = 1
	host.Size = UDim2.new(1, 0, 0, 46)
	host.Parent = parent

	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.fromScale(1, 1)
	row.Parent = host
	Layout.List(row, 6, true, true)

	local cells: {Cell} = {}
	for index = 1, LENGTH do
		table.insert(cells, buildCell(row, index))
	end

	local box = Instance.new("TextBox")
	box.Name = "Code"
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromScale(1, 1)
	box.ZIndex = 5
	box.ClearTextOnFocus = false
	box.PlaceholderText = ""
	box.Text = ""
	box.TextSize = 1
	box.TextTransparency = 1
	box.Parent = host

	local shown = 0
	local function render()
		local value = box.Text
		local focused = box:IsFocused()
		local active = math.min(#value + 1, LENGTH)
		for index, cell in cells do
			cell.label.Text = string.sub(value, index, index)
			cell.outline.Color = if focused and index == active then Theme.Focus else Theme.BorderSoft
		end
		if #value > shown and #value <= LENGTH and not Motion.Off() then
			local scale = cells[#value].scale
			scale.Scale = 1.7
			Motion.Tween(scale, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
		end
		shown = #value
	end

	box:GetPropertyChangedSignal("Text"):Connect(function()
		local clean = string.sub((string.gsub(box.Text, "%D", "")), 1, LENGTH)
		if clean ~= box.Text then
			box.Text = clean
			return
		end
		render()
	end)
	box.Focused:Connect(function()
		render()
	end)
	box.FocusLost:Connect(function()
		render()
	end)

	local field = {Frame = host, Box = box}

	function field.Shake()
		if Motion.Off() then
			return
		end
		row.Position = UDim2.fromOffset(12, 0)
		Motion.Tween(row, 0.55, {Position = UDim2.fromOffset(0, 0)}, Enum.EasingStyle.Elastic)
	end

	return field
end

return DigitField
