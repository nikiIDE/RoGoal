--!strict

-- Globe of dots with two orbit rings: real 3D math, painted with tiny Frames.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

export type Mood = "idle" | "busy" | "linked"

type Point = {frame: Frame, x: number, y: number, z: number, fromX: number, fromY: number, rank: number}
type Satellite = {frame: Frame, angle: number, radius: number, lean: number, speed: number, tail: number}

local GLOBE_DOTS = 170
local RING_DOTS = 30
local FRAME_TIME = 1 / 30
local CAMERA = 4
local REACH = 0.34
local RINGS = {
	{radius = 1.28, lean = 1.15, speed = 0.6},
	{radius = 1.36, lean = -0.55, speed = -0.4},
}
local MOODS: {[string]: {Energy: number, Heat: number, Spin: number}} = {
	idle = {Energy = 0, Heat = 0.12, Spin = 0.22},
	busy = {Energy = 1, Heat = 0.85, Spin = 1.3},
	linked = {Energy = 0.15, Heat = 0.5, Spin = 0.34},
}

local Orb = {}

local function newDot(parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BorderSizePixel = 0
	frame.BackgroundTransparency = 1
	frame.Parent = parent
	return frame
end

local function buildGlobe(parent: Frame): {Point}
	local points: {Point} = {}
	local random = Random.new(7)
	for index = 0, GLOBE_DOTS - 1 do
		local y = 1 - (index / (GLOBE_DOTS - 1)) * 2
		local radius = math.sqrt(1 - y * y)
		local theta = index * math.pi * (3 - math.sqrt(5))
		table.insert(points, {
			frame = newDot(parent),
			x = math.cos(theta) * radius,
			y = y,
			z = math.sin(theta) * radius,
			fromX = random:NextNumber(-1.6, 1.6),
			fromY = random:NextNumber(-1.6, 1.6),
			rank = (index * 37 % GLOBE_DOTS) / GLOBE_DOTS,
		})
	end
	return points
end

local function buildRings(parent: Frame): {Satellite}
	local satellites: {Satellite} = {}
	for _, ring in RINGS do
		for index = 0, RING_DOTS - 1 do
			table.insert(satellites, {
				frame = newDot(parent),
				angle = index / RING_DOTS * math.pi * 2,
				radius = ring.radius,
				lean = ring.lean,
				speed = ring.speed,
				tail = (index % 10) / 10, -- three comet-like tails
			})
		end
	end
	return satellites
end

function Orb.new(parent: Instance, diameter: number, isShown: () -> boolean)
	local frame = Instance.new("Frame")
	frame.Name = "Orb"
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(diameter, diameter)
	frame.Parent = parent

	local globe = buildGlobe(frame)
	local satellites = buildRings(frame)
	local values: {[string]: NumberValue} = {}
	for _, name in {"Energy", "Heat", "Spin", "Form"} do
		values[name] = Instance.new("NumberValue")
	end

	local mood: Mood = "idle"
	local angle = 0
	local clock = 0
	local pending = 0
	local stillKey = ""
	local look = Vector2.zero
	local lookGoal = Vector2.zero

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
		local cos, sin = math.cos(angle + look.X), math.sin(angle + look.X)
		local tilt = 0.3 + look.Y
		local tiltCos, tiltSin = math.cos(tilt), math.sin(tilt)
		local scan = math.sin(clock * 0.9) -- red band sweeping pole to pole

		local function place(item: Frame, x: number, y: number, z: number, alpha: number, color: Color3, base: number)
			local ty = y * tiltCos - z * tiltSin
			local tz = y * tiltSin + z * tiltCos
			local scale = CAMERA / (CAMERA - tz)
			local depth = math.clamp((tz + 1.4) / 2.8, 0, 1)
			local side = math.max(1, math.round(base * scale))
			item.Position = UDim2.fromScale(0.5 + x * REACH * scale, 0.5 + ty * REACH * scale)
			item.Size = UDim2.fromOffset(side, side)
			item.BackgroundColor3 = color
			item.BackgroundTransparency = 1 - math.clamp(alpha * (0.15 + depth), 0, 1) * form
		end

		for index, point in globe do
			local swell = 1 + math.sin(clock * 2.6 + index) * (0.012 + energy * 0.12)
			local x = (point.x * cos - point.z * sin) * swell
			local z = (point.x * sin + point.z * cos) * swell
			local y = point.y * swell
			local lit = point.rank < heat * 0.4 or math.abs(point.y - scan) < 0.08
			place(
				point.frame,
				point.fromX + (x - point.fromX) * form,
				point.fromY + (y - point.fromY) * form,
				z * form,
				0.8,
				if lit then Theme.Accent else Theme.Text,
				1.4
			)
		end

		for _, satellite in satellites do
			local turn = satellite.angle + clock * satellite.speed * (1 + energy * 2)
			local x = math.cos(turn) * satellite.radius * form
			local flat = math.sin(turn) * satellite.radius * form
			place(
				satellite.frame,
				x,
				flat * math.sin(satellite.lean) * 0.55,
				flat * math.cos(satellite.lean),
				0.1 + satellite.tail * 0.9,
				Theme.Accent,
				1.5
			)
		end
	end

	local orb = {Frame = frame}

	function orb.Assemble()
		if isStill() then
			values.Form.Value = 1
			return
		end
		values.Form.Value = 0
		tween("Form", 1, 1.5)
	end

	-- x, y in -0.5..0.5; the globe turns toward the pointer
	function orb.Look(x: number, y: number)
		lookGoal = Vector2.new(x * 1.2, y * 0.8)
	end

	function orb.SetMood(nextMood: Mood)
		if nextMood == mood then
			return
		end
		mood = nextMood
		applyMood(if isStill() then 0 else 0.9)
	end

	applyMood(0)
	orb.Assemble()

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
				look = Vector2.zero
				applyMood(0)
				paint(0, 1)
			end
			return
		end

		stillKey = ""
		clock += step
		angle += step * values.Spin.Value
		look = look:Lerp(lookGoal, math.min(1, step * 4))
		paint(values.Energy.Value, values.Form.Value)
	end)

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
