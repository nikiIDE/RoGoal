--!strict

-- Small sphere of dots. Tweens move the numbers, Heartbeat paints them.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

export type Mood = "idle" | "busy" | "linked"

type Dot = {frame: Frame, x: number, y: number, z: number, fromX: number, fromY: number, rank: number}

local DOT_COUNT = 130
local FRAME_TIME = 1 / 30
local MOODS: {[string]: {Energy: number, Heat: number, Spin: number}} = {
	idle = {Energy = 0, Heat = 0.1, Spin = 0.2},
	busy = {Energy = 1, Heat = 0.8, Spin = 1.3},
	linked = {Energy = 0.15, Heat = 0.45, Spin = 0.32},
}

local Orb = {}

local function buildDots(parent: Frame): {Dot}
	local dots: {Dot} = table.create(DOT_COUNT)
	local random = Random.new(7)
	for index = 0, DOT_COUNT - 1 do
		local y = 1 - (index / (DOT_COUNT - 1)) * 2
		local radius = math.sqrt(1 - y * y)
		local theta = index * math.pi * (3 - math.sqrt(5))

		local frame = Instance.new("Frame")
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.BorderSizePixel = 0
		frame.BackgroundColor3 = Theme.Text
		frame.BackgroundTransparency = 1
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = frame
		frame.Parent = parent

		table.insert(dots, {
			frame = frame,
			x = math.cos(theta) * radius,
			y = y,
			z = math.sin(theta) * radius,
			fromX = random:NextNumber(-1.6, 1.6),
			fromY = random:NextNumber(-1.6, 1.6),
			rank = (index * 37 % DOT_COUNT) / DOT_COUNT,
		})
	end
	return dots
end

function Orb.new(parent: Instance, diameter: number, isShown: () -> boolean)
	local frame = Instance.new("Frame")
	frame.Name = "Orb"
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Position = UDim2.fromScale(0.5, 0)
	frame.Size = UDim2.fromOffset(diameter, diameter)
	frame.Parent = parent

	local dots = buildDots(frame)
	local values: {[string]: NumberValue} = {}
	for _, name in {"Energy", "Heat", "Spin", "Form"} do
		values[name] = Instance.new("NumberValue")
	end

	local mood: Mood = "idle"
	local angle = 0
	local clock = 0
	local pending = 0
	local stillKey = ""

	local function isStill(): boolean
		return Theme.ReduceMotion == true or Theme.AnimationsEnabled == false
	end

	local function tween(name: string, goal: number, duration: number)
		local info = TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		TweenService:Create(values[name], info, {Value = goal}):Play()
	end

	local function applyMood(duration: number)
		for name, goal in MOODS[mood] :: any do
			if duration <= 0 then
				values[name].Value = goal
			else
				tween(name, goal, duration)
			end
		end
	end

	local function paint(energy: number, form: number)
		local heat = values.Heat.Value
		local cos, sin = math.cos(angle), math.sin(angle)
		for index, dot in dots do
			local x = dot.x * cos - dot.z * sin
			local z = dot.x * sin + dot.z * cos
			local reach = 0.46 * (1 + math.sin(clock * 2.6 + index) * (0.012 + energy * 0.12))
			local depth = (z + 1) / 2
			local size = if depth > 0.6 then 2 else 1

			local item = dot.frame
			item.Position = UDim2.fromScale(
				0.5 + (dot.fromX + (x - dot.fromX) * form) * reach,
				0.5 + (dot.fromY + (dot.y - dot.fromY) * form) * reach
			)
			item.Size = UDim2.fromOffset(size, size)
			item.BackgroundColor3 = if dot.rank < heat * 0.5 then Theme.Accent else Theme.Text
			item.BackgroundTransparency = 1 - (0.12 + depth * 0.75) * form
		end
	end

	applyMood(0)
	if isStill() then
		values.Form.Value = 1
	else
		tween("Form", 1, 1.4)
	end

	local connection = RunService.Heartbeat:Connect(function(delta: number)
		pending += delta
		if pending < FRAME_TIME or not isShown() then
			return
		end
		local step = math.min(pending, 0.1)
		pending = 0

		if isStill() then
			-- one calm frame, repainted only when mood or theme changes
			local key = mood .. Theme.ActivePreset
			if key ~= stillKey then
				stillKey = key
				applyMood(0)
				paint(0, 1)
			end
			return
		end

		stillKey = ""
		values.Form.Value = math.max(values.Form.Value, 0.001)
		clock += step
		angle += step * values.Spin.Value
		paint(values.Energy.Value, values.Form.Value)
	end)

	local orb = {Frame = frame}

	function orb.SetMood(nextMood: Mood)
		if nextMood == mood then
			return
		end
		mood = nextMood
		applyMood(if isStill() then 0 else 0.9)
	end

	function orb.Destroy()
		connection:Disconnect()
		for _, value in values do
			value:Destroy()
		end
		frame:Destroy()
	end

	return orb
end

return Orb
