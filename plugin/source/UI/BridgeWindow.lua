--!strict

local Root = script.Parent.Parent
local Boot = require(Root.UI.Boot)
local DigitField = require(Root.UI.DigitField)
local Motion = require(Root.UI.Motion)
local Orb = require(Root.UI.Orb)
local Theme = require(Root.UI.Theme)
local Primitives = require(Root.UI.Primitives)
local Layout = require(Root.UI.ReferenceLayout)
local Defaults = require(Root.Config.Defaults)

local BridgeWindow = {}
BridgeWindow.__index = BridgeWindow

local DECK_HEIGHT = 148
local LINK_ROWS = {
	{"Desktop app", "linked"},
	{"Game structure", "in the app"},
	{"Quick Apply", "in the app"},
}
local TITLE_FONT = Font.new(
	"rbxasset://fonts/families/Merriweather.json",
	Enum.FontWeight.Regular,
	Enum.FontStyle.Italic
)

type Row = {frame: Frame, name: TextLabel, value: TextLabel, y: number}

local function label(parent: Instance, value: string, size: number, order: number): TextLabel
	local item = Primitives.Label(parent, value, size, Theme.TextMuted, false)
	item.LayoutOrder = order
	item.Size = UDim2.fromScale(1, 0)
	item.AutomaticSize = Enum.AutomaticSize.Y
	item.TextWrapped = true
	item.TextXAlignment = Enum.TextXAlignment.Center
	return item
end

local function greeting(state: string): string
	if state == "busy" then
		return "One moment, please."
	elseif state == "linked" then
		return "Link established."
	end
	local hour = os.date("*t").hour
	local part = if hour < 12 then "Good morning." elseif hour < 18 then "Good afternoon." else "Good evening."
	return part .. " I'm at your service."
end

-- corner marks around the globe
local function brackets(parent: GuiObject)
	for _, corner in {Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1)} do
		for _, size in {UDim2.fromOffset(16, 1), UDim2.fromOffset(1, 16)} do
			local line = Instance.new("Frame")
			line.AnchorPoint = corner
			line.Position = UDim2.fromScale(corner.X, corner.Y)
			line.Size = size
			line.BackgroundColor3 = Theme.Accent
			line.BackgroundTransparency = 0.35
			line.BorderSizePixel = 0
			line.Parent = parent
		end
	end
end

local function panel(deck: Frame, caption: string): Frame
	local frame = Instance.new("Frame")
	frame.Position = UDim2.fromOffset(1, 1)
	frame.Size = UDim2.new(1, -2, 0, DECK_HEIGHT - 2)
	frame.BackgroundColor3 = Theme.Surface
	frame.BorderSizePixel = 0
	frame.Parent = deck
	Primitives.Corner(frame, 10)
	Primitives.Stroke(frame, Theme.BorderSoft)
	Layout.Padding(frame, 12, 12, 12, 12)

	local heading = Primitives.Label(frame, caption, 8, Theme.TextFaint, false)
	heading.Font = Enum.Font.Code
	heading.Size = UDim2.new(1, 0, 0, 16)
	return frame
end

local function buildRows(parent: Frame): {Row}
	local rows: {Row} = {}
	for index, entry in LINK_ROWS do
		local y = 2 + index * 20
		local frame = Instance.new("Frame")
		frame.BackgroundTransparency = 1
		frame.Position = UDim2.fromOffset(0, y)
		frame.Size = UDim2.new(1, 0, 0, 18)
		frame.Parent = parent

		local name = Primitives.Label(frame, entry[1], 9, Theme.Text, false)
		name.Size = UDim2.fromScale(0.6, 1)
		local value = Primitives.Label(frame, entry[2], 9, Theme.Accent, false)
		value.Font = Enum.Font.Code
		value.Position = UDim2.fromScale(0.6, 0)
		value.Size = UDim2.fromScale(0.4, 1)
		value.TextXAlignment = Enum.TextXAlignment.Right

		table.insert(rows, {frame = frame, name = name, value = value, y = y})
	end
	return rows
end

local function revealRows(rows: {Row})
	for index, row in rows do
		local stagger = 0.18 + index * 0.1
		local style = Enum.EasingStyle.Quint
		local way = Enum.EasingDirection.Out
		row.frame.Position = UDim2.fromOffset(28, row.y)
		row.name.TextTransparency = 1
		row.value.TextTransparency = 1
		Motion.Tween(row.frame, 0.4, {Position = UDim2.fromOffset(0, row.y)}, style, way, stagger)
		Motion.Tween(row.name, 0.4, {TextTransparency = 0}, style, way, stagger)
		Motion.Tween(row.value, 0.4, {TextTransparency = 0}, style, way, stagger)
	end
end

function BridgeWindow.new(widget: DockWidgetPluginGui)
	local window = Layout.Mount(widget)
	local tabber = window.Tabber
	local header = tabber.TabBar.ContentFrame
	header.Text.Visible = false
	local version = Primitives.Label(header, "RoGoal  v" .. Defaults.Product.Version, 11, Theme.Text, true)
	version.Position = UDim2.fromOffset(16, 0)
	version.Size = UDim2.new(1, -64, 1, 0)
	version.TextTruncate = Enum.TextTruncate.AtEnd

	local body = tabber.TabBody.Body :: Frame
	body.Text:Destroy()
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Connection"
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.BackgroundColor3 = Theme.Background
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = Theme.BorderStrong
	scroll.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	scroll.Parent = body

	local content = Instance.new("Frame")
	content.Size = UDim2.fromScale(1, 0)
	content.AutomaticSize = Enum.AutomaticSize.Y
	content.BackgroundTransparency = 1
	content.Parent = scroll
	Layout.Padding(content, 16, 16, 14, 16)
	Layout.List(content, 8)

	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.Size = UDim2.new(1, 0, 0, 172)
	stage.LayoutOrder = 0
	stage.Parent = content
	brackets(stage)
	local orb = Orb.new(stage, 164, function()
		return widget.Enabled
	end)
	stage.MouseMoved:Connect(function(x: number, y: number)
		local size = stage.AbsoluteSize
		if size.X > 0 and size.Y > 0 then
			local origin = stage.AbsolutePosition
			orb.Look((x - origin.X) / size.X - 0.5, (y - origin.Y) / size.Y - 0.5)
		end
	end)
	stage.MouseLeave:Connect(function()
		orb.Look(0, 0)
	end)

	local butler = label(content, greeting("idle"), 9, 1)
	butler.Font = Enum.Font.Code
	butler.TextColor3 = Theme.Accent
	local title = label(content, "Let's connect.", 18, 2)
	title.TextColor3 = Theme.Text
	title.FontFace = TITLE_FONT
	local instructions = label(content, "Type the six digits shown in the Windows app.", 9, 3)

	local deck = Instance.new("Frame")
	deck.Name = "Deck"
	deck.BackgroundTransparency = 1
	deck.ClipsDescendants = true
	deck.Size = UDim2.new(1, 0, 0, DECK_HEIGHT)
	deck.LayoutOrder = 4
	deck.Parent = content

	local seam = Instance.new("Frame")
	seam.AnchorPoint = Vector2.new(0, 1)
	seam.Position = UDim2.fromScale(0, 1)
	seam.Size = UDim2.new(1, 0, 0, 2)
	seam.BackgroundColor3 = Theme.Accent
	seam.BackgroundTransparency = 1
	seam.BorderSizePixel = 0
	seam.ZIndex = 10
	seam.Parent = deck

	local pairing = panel(deck, "PAIRING CODE")
	local field = DigitField.new(pairing)
	field.Frame.Position = UDim2.fromOffset(0, 24)
	local connect = Primitives.Button(pairing, "Connect", 104, "Primary")
	connect.Position = UDim2.fromOffset(0, 84)
	connect.Size = UDim2.new(1, 0, 0, 36)

	local linked = panel(deck, "LINK ESTABLISHED")
	linked.Visible = false
	local rows = buildRows(linked)
	local disconnect = Primitives.Button(linked, "Disconnect", 104, "Secondary")
	disconnect.Position = UDim2.fromOffset(0, 88)
	disconnect.Size = UDim2.new(1, 0, 0, 34)

	local status = label(content, "", 9, 5)
	status.Visible = false

	local booted = false
	local reopened = widget:GetPropertyChangedSignal("Enabled"):Connect(function()
		if booted and widget.Enabled then
			orb.Assemble()
		end
	end)
	Boot.Play(body, function()
		booted = true
		orb.Assemble()
		Motion.Type(title, title.Text)
		Motion.Type(butler, butler.Text)
	end)

	return setmetatable({
		_window = window,
		_butler = butler,
		_title = title,
		_instructions = instructions,
		_status = status,
		_orb = orb,
		_field = field,
		_deck = deck,
		_seam = seam,
		_pairing = pairing,
		_linked = linked,
		_rows = rows,
		_reopened = reopened,
		_busy = false,
		_connected = false,
		CodeBox = field.Box,
		ConnectButton = connect,
		DisconnectButton = disconnect,
	}, BridgeWindow)
end

function BridgeWindow:_refreshMood()
	local state = if self._busy then "busy" elseif self._connected then "linked" else "idle"
	self._orb.SetMood(state)
	local line = greeting(state)
	if self._butler.Text ~= line then
		Motion.Type(self._butler, line)
	end
end

function BridgeWindow:SetBusy(busy: boolean)
	self._busy = busy
	self:_refreshMood()
	self.ConnectButton.Text = if busy then "Reaching out..." else "Connect"
	Primitives.SetButtonEnabled(self.ConnectButton, not busy)
	self.CodeBox.TextEditable = not busy and not self._connected
end

function BridgeWindow:SetConnected(connected: boolean)
	-- status updates call this often; only animate when the state flips
	local changed = self._connected ~= connected
	self._connected = connected
	self:_refreshMood()
	self.CodeBox.TextEditable = not connected and not self._busy
	if connected and self.CodeBox.Text ~= "" then
		self.CodeBox.Text = ""
	end
	if not changed then
		return
	end

	Motion.Fold(self._deck, self._seam, DECK_HEIGHT, function()
		self._pairing.Visible = not connected
		self._linked.Visible = connected
		if connected then
			revealRows(self._rows)
		end
	end)
	Motion.Type(self._title, if connected then "You're in." else "Let's connect.")
	Motion.Type(self._instructions, if connected
		then "Your tools are waiting in the Windows app."
		else "Type the six digits shown in the Windows app.")
end

function BridgeWindow:SetStatus(message: string, isError: boolean?)
	local lowered = string.lower(message)
	local warning = isError or string.find(lowered, "failed", 1, true)
		or string.find(lowered, "interruption", 1, true)
		or string.find(lowered, "expired", 1, true)
		or string.find(lowered, "unavailable", 1, true)
		or string.find(lowered, "could not", 1, true)
		or string.find(lowered, "limit", 1, true)

	self._status.Visible = message ~= "" and message ~= "Disconnected"
	if self._status.Text ~= message then
		Motion.Type(self._status, message)
	end
	if warning and not self._connected then
		self._field.Shake()
	end
	self._status.TextColor3 = if warning then Theme.Warning else Theme.TextMuted
end

function BridgeWindow:GetWindow(): Frame
	return self._window
end

function BridgeWindow:Destroy()
	self._reopened:Disconnect()
	self._orb.Destroy()
	self._window:Destroy()
end

return BridgeWindow
