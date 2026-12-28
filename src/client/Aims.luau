--!strict
-- Shows the goal you're on: its words, how far you are, and where the arrow points.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Goals = require(Shared:WaitForChild("Goals"))
local Lettering = require(Shared:WaitForChild("Lettering"))
local Skills = require(Shared:WaitForChild("Skills"))
local Stats = require(Shared:WaitForChild("Stats"))
local Ways = require(Shared:WaitForChild("Ways"))
local Guide = require(script.Parent.Guide)
local Panels = require(script.Parent.Panels)
local Kairo = require(script.Parent.Kairo)
local Lands = require(script.Parent.Lands)
local Sounds = require(script.Parent.Sounds)
local Story = require(script.Parent.Story)
local Ui = require(script.Parent.Ui)
local Waypoint = require(script.Parent.Waypoint)

local POINT_SECONDS = 8
local CARD_SECONDS = 1.6
local SHOW_WAY = 3 -- after this many rebirths you know where the gym and track are
local NEAR = 45 -- a walk that ends this close to a wild spirit leads to it

local player = Players.LocalPlayer
local stat = Panels.stat
local Aims = {}
local begun = -1 -- the goal Kairo last spoke about
local glimpsing = false

type Place = { zone: string?, at: { number }?, way: string? }

-- How full your next rebirth is, and which training it needs
local function rebirth(): (number, typeof(Goals.Training.strength))
	local need = Stats.rebirthNeed(stat("Rebirths"), stat("Ultimates"))
	local strength, stamina = math.min(1, stat("Strength") / need), math.min(1, stat("Stamina") / need)
	return (strength + stamina) / 2, if strength <= stamina then Goals.Training.strength else Goals.Training.stamina
end

local function current(): Goals.Goal?
	return if Guide.touring() or stat("Tutorial") == 0 or not player:GetAttribute("Loaded") then nil else Goals.now(stat("Goal"))
end

local function climbing(goal: Goals.Goal?): boolean
	return goal == nil or goal.rebirth == true or goal.boss == true and Workspace:GetAttribute("GuardianUntil") == nil
end

-- The words for it, or nil during the tutorial
function Aims.text(): string?
	if Guide.touring() or stat("Tutorial") == 0 or not player:GetAttribute("Loaded") then
		return nil
	end
	local goal = current()
	if climbing(goal) then
		local full, training = rebirth()
		return if full >= 1 then "Goal: tap your REBIRTH tree and be REBORN!" else `Next rebirth {math.floor(full * 100)}%: {training.text}`
	end
	local now = goal :: Goals.Goal
	return `Goal: {now.text}` .. (if now.unit then `  {math.floor(stat("GoalHave"))}/{now.need} {now.unit}` else "")
end

-- How far you are, from 0 to 1, or nil if there's nothing to count
function Aims.progress(): number?
	local goal = current()
	if climbing(goal) then
		return (rebirth())
	end
	local now = goal :: Goals.Goal
	return if now.unit then stat("GoalHave") / now.need else nil
end

-- The main button it needs, if any
function Aims.button(): string?
	local goal = current()
	return goal and goal.point
end

local function wild(): Waypoint.Goal?
	local place = tonumber(string.match(Workspace:GetAttribute("Wild") :: string? or "", ",(%d+)$") or "")
	if not place then
		return nil
	end
	local spot = Skills.wildSpot(place)
	local best, way = NEAR, nil :: string?
	for name, walk in Ways do
		local last = walk[#walk]
		local gap = math.sqrt((last[1] - spot.X) ^ 2 + (last[2] - spot.Z) ^ 2)
		if gap < best then
			best, way = gap, name
		end
	end
	return { at = Vector3.new(spot.X, 0.5, spot.Z), way = way }
end

-- Where to walk for it, or nil if you're there or it isn't a place
function Aims.where(zone: string?): Waypoint.Goal?
	if player:GetAttribute("World") ~= nil or Aims.text() == nil then
		return nil
	end
	local goal = current()
	local place: Place
	if climbing(goal) then
		local full, training = rebirth()
		if full >= 1 or stat("Top") >= SHOW_WAY then
			return nil
		end
		place = { zone = training.zone, at = training.at, way = training.way }
	elseif (goal :: Goals.Goal).boss then
		return Story.boss()
	elseif (goal :: Goals.Goal).wild then
		return wild()
	else
		local now = goal :: Goals.Goal
		place = { zone = now.zone, at = now.at, way = now.way }
	end
	local at = place.at
	if not at or zone == place.zone then
		return nil
	end
	return { at = Vector3.new(at[1], 0.5, at[2]), way = place.way }
end

-- Runs a few times a second. free says if nothing else has your attention.
function Aims.update(free: boolean)
	local goal, number = current(), stat("Goal")
	if not goal or not free or glimpsing or begun == number or goal.boss and climbing(goal) then
		return
	elseif goal.wild and not wild() then
		return
	end
	local fresh = begun >= 0 -- not when you've only just joined
	begun = number
	task.spawn(function()
		if goal.glimpse and fresh then
			glimpsing = true
			Lands.glimpse(function()
				return true
			end)
			glimpsing = false
		end
		if goal.say then
			Kairo.say(if UserInputService.TouchEnabled and goal.touch then goal.touch else goal.say)
		end
		if goal.point then
			Guide.point(goal.point, POINT_SECONDS)
		end
	end)
end

-- Every goal ends with a moment of its own: big letters and a drum
function Aims.start(gui: Instance)
	local done = Sounds.phonk("Win", gui)
	local before: number? = nil
	player:GetAttributeChangedSignal("Goal"):Connect(function()
		local now = stat("Goal")
		if before and now == before + 1 and player:GetAttribute("Loaded") then
			local card = Ui.frame("GoalDone", UDim2.fromScale(0.5, 0.3), UDim2.fromOffset(520, 90), Vector2.new(0.5, 0.5), gui)
			card.BackgroundTransparency = 1
			Lettering.write("GOAL DONE!", nil, card, Vector2.new(-0.008, 0.08))
			local size = Instance.new("UIScale")
			size.Scale = 0.4
			size.Parent = card
			TweenService:Create(size, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			done()
			task.delay(CARD_SECONDS, function()
				TweenService:Create(size, TweenInfo.new(0.2), { Scale = 0 }):Play()
				task.wait(0.2)
				card:Destroy()
			end)
		end
		before = now
	end)
	before = if player:GetAttribute("Loaded") then stat("Goal") else nil
end

return Aims
