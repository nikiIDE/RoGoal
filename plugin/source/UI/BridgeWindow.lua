--!strict

local TweenService = game:GetService("TweenService")

local Root = script.Parent.Parent
local Orb = require(Root.UI.Orb)
local Theme = require(Root.UI.Theme)
local Primitives = require(Root.UI.Primitives)
local Layout = require(Root.UI.ReferenceLayout)
local Defaults = require(Root.Config.Defaults)

local BridgeWindow = {}
BridgeWindow.__index = BridgeWindow

local function label(parent: Instance, value: string, size: number, order: number, bold: boolean?): TextLabel
	local item = Primitives.Label(parent, value, size, if bold then Theme.Text else Theme.TextMuted, bold)
	item.LayoutOrder = order
	item.Size = UDim2.fromScale(1, 0)
	item.AutomaticSize = Enum.AutomaticSize.Y
	item.TextWrapped = true
	return item
end

local TITLE_FONT = Font.new(
	"rbxasset://fonts/families/Merriweather.json",
	Enum.FontWeight.Regular,
	Enum.FontStyle.Italic
)

local function motionOff(): boolean
	return Theme.ReduceMotion == true or Theme.AnimationsEnabled == false
end

local typing: {[TextLabel]: Tween} = setmetatable({}, {__mode = "k"}) :: any

-- typewriter w/o touching the layout: full text is set, graphemes are revealed
local function typeIn(target: TextLabel, value: string)
	local running = typing[target]
	if running then
		running:Cancel()
		typing[target] = nil
	end
	target.Text = value
	if motionOff() or value == "" then
		target.MaxVisibleGraphemes = -1
		return
	end
	local total = utf8.len(value) or #value
	target.MaxVisibleGraphemes = 0
	local info = TweenInfo.new(math.min(total * 0.018, 0.9), Enum.EasingStyle.Linear)
	local tween = TweenService:Create(target, info, {MaxVisibleGraphemes = total})
	typing[target] = tween
	tween:Play()
end

local function fadeIn(parent: GuiObject)
	if motionOff() then
		return
	end
	local veil = Instance.new("Frame")
	veil.Name = "Veil"
	veil.BorderSizePixel = 0
	veil.BackgroundColor3 = Theme.Background
	veil.Size = UDim2.fromScale(1, 1)
	veil.ZIndex = 50
	veil.Parent = parent
	local info = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tween = TweenService:Create(veil, info, {BackgroundTransparency = 1})
	tween.Completed:Once(function()
		veil:Destroy()
	end)
	tween:Play()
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
	Layout.Padding(content, 16, 16, 18, 18)
	Layout.List(content, 10)

	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.Size = UDim2.new(1, 0, 0, 96)
	stage.LayoutOrder = 0
	stage.Parent = content
	local orb = Orb.new(stage, 96, function()
		return widget.Enabled
	end)

	local title = label(content, "Let's connect.", 18, 1)
	title.TextColor3 = Theme.Text
	title.FontFace = TITLE_FONT
	title.TextXAlignment = Enum.TextXAlignment.Center
	local instructions = label(content, "Type the six digits shown in the Windows app.", 11, 2)
	instructions.TextXAlignment = Enum.TextXAlignment.Center
	local code = Primitives.Input(content, "six digits", 124)
	code.Size = UDim2.new(1, 0, 0, 38)
	code.LayoutOrder = 3
	code.MultiLine = false
	code.Font = Enum.Font.Code
	code.TextSize = 18
	code.TextXAlignment = Enum.TextXAlignment.Center

	local connect = Primitives.Button(content, "Connect", 104, "Primary")
	connect.Size = UDim2.new(1, 0, 0, 36)
	connect.LayoutOrder = 4

	local disconnect = Primitives.Button(content, "Disconnect", 104, "Secondary")
	disconnect.Size = UDim2.new(1, 0, 0, 36)
	disconnect.LayoutOrder = 4
	disconnect.Visible = false

	local status = label(content, "", 11, 5)
	status.TextXAlignment = Enum.TextXAlignment.Center
	status.Visible = false

	fadeIn(body)
	typeIn(title, title.Text)

	return setmetatable({
		_window = window,
		_title = title,
		_instructions = instructions,
		_status = status,
		_orb = orb,
		_busy = false,
		_connected = false,
		CodeBox = code,
		ConnectButton = connect,
		DisconnectButton = disconnect,
	}, BridgeWindow)
end

function BridgeWindow:_refreshMood()
	self._orb.SetMood(if self._busy then "busy" elseif self._connected then "linked" else "idle")
end

function BridgeWindow:SetBusy(busy: boolean)
	self._busy = busy
	self:_refreshMood()
	self.ConnectButton.Text = if busy then "Reaching out..." else "Connect"
	Primitives.SetButtonEnabled(self.ConnectButton, not busy)
	self.CodeBox.TextEditable = not busy and not self._connected
end

function BridgeWindow:SetConnected(connected: boolean)
	-- status updates call this often; only retype when the state flips
	local changed = self._connected ~= connected
	self._connected = connected
	self:_refreshMood()
	self.ConnectButton.Visible = not connected
	self.DisconnectButton.Visible = connected
	self.CodeBox.Visible = not connected
	self.CodeBox.TextEditable = not connected and not self._busy
	if connected and self.CodeBox.Text ~= "" then
		self.CodeBox.Text = ""
	end
	if changed then
		typeIn(self._title, if connected then "You're in." else "Let's connect.")
		typeIn(self._instructions, if connected
			then "Game structure and Quick Apply are waiting in the Windows app."
			else "Type the six digits shown in the Windows app.")
	end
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
		typeIn(self._status, message)
	end
	self._status.TextColor3 = if warning then Theme.Warning else Theme.TextMuted
end

function BridgeWindow:GetWindow(): Frame
	return self._window
end

function BridgeWindow:Destroy()
	self._orb.Destroy()
	self._window:Destroy()
end

return BridgeWindow
