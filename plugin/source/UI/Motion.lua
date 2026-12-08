--!strict

-- Tween helpers that respect the user's motion settings.

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local Motion = {}

local typing: {[TextLabel]: Tween} = setmetatable({}, {__mode = "k"}) :: any

function Motion.Off(): boolean
	return Theme.ReduceMotion == true or Theme.AnimationsEnabled == false
end

-- jumps straight to the goal when motion is off
function Motion.Tween(
	target: Instance,
	duration: number,
	goal: {[string]: any},
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?,
	delayTime: number?
)
	if Motion.Off() then
		for property, value in goal do
			(target :: any)[property] = value
		end
		return
	end
	local info = TweenInfo.new(
		duration,
		style or Enum.EasingStyle.Quint,
		direction or Enum.EasingDirection.Out,
		0,
		false,
		delayTime or 0
	)
	TweenService:Create(target, info, goal):Play()
end

-- typewriter w/o touching the layout: full text is set, graphemes are revealed
function Motion.Type(target: TextLabel, value: string)
	local running = typing[target]
	if running then
		running:Cancel()
		typing[target] = nil
	end
	target.Text = value
	if Motion.Off() or value == "" then
		target.MaxVisibleGraphemes = -1
		return
	end
	local total = utf8.len(value) or #value
	target.MaxVisibleGraphemes = 0
	local info = TweenInfo.new(math.min(total * 0.022, 0.9), Enum.EasingStyle.Linear)
	local tween = TweenService:Create(target, info, {MaxVisibleGraphemes = total})
	typing[target] = tween
	tween:Play()
end

-- folds the deck to a lit seam, swaps its content, unfolds again
function Motion.Fold(deck: GuiObject, seam: GuiObject, height: number, swap: () -> ())
	local previous = deck:GetAttribute("FoldToken")
	local token = (if typeof(previous) == "number" then previous else 0) + 1
	deck:SetAttribute("FoldToken", token)

	local open = UDim2.new(1, 0, 0, height)
	if Motion.Off() then
		swap()
		deck.Size = open
		return
	end

	seam.BackgroundTransparency = 0
	Motion.Tween(deck, 0.24, {Size = UDim2.new(1, 0, 0, 2)}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	task.delay(0.26, function()
		if not deck.Parent or deck:GetAttribute("FoldToken") ~= token then
			return
		end
		swap()
		Motion.Tween(deck, 0.46, {Size = open}, Enum.EasingStyle.Back)
		Motion.Tween(seam, 0.5, {BackgroundTransparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0.3)
	end)
end

return Motion
