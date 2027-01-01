--!strict
-- Starts everything on a player's screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Plots = require(Shared:WaitForChild("Plots"))
local Goals = require(Shared:WaitForChild("Goals"))
require(Shared:WaitForChild("Smooth")).start() -- before anything draws a brainrot
local AdView = require(script.AdView)
local Arcade = require(script.Arcade)
local Arrow = require(script.Arrow)
local AuraView = require(script.AuraView)
local CreatorPanel = require(script.CreatorPanel)
local Displays = require(script.Displays)
local EggShop = require(script.EggShop)
local EggView = require(script.EggView)
local LuckPanel = require(script.LuckPanel)
local Nudges = require(script.Nudges)
local MeadowView = require(script.MeadowView)
local Friends = require(script.Friends)
local FusePanel = require(script.FusePanel)
local WallView = require(script.WallView)
local PlazaView = require(script.PlazaView)
local Hud = require(script.Hud)
local LimitedView = require(script.LimitedView)
local Opening = require(script.Opening)
local Panels = require(script.Panels)
local RaceView = require(script.RaceView)
local Runner = require(script.Runner)
local Valleys = require(script.Valleys)
local SnowView = require(script.SnowView)
local Sounds = require(script.Sounds)
local StormView = require(script.StormView)
local State = require(script.State)
local Talk = require(script.Talk)
local TrainerView = require(script.TrainerView)
local TruckView = require(script.TruckView)
local Ui = require(script.Ui)
local VoltView = require(script.VoltView)
local WheelView = require(script.WheelView)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer

Sounds.start()
Ui.click = function()
	Sounds.play("Click", 0.6)
end
Hud.start()
Panels.start()
CreatorPanel.start()
task.spawn(FusePanel.start)
task.spawn(LuckPanel.start)
task.spawn(Nudges.start)
task.spawn(AdView.start)
task.spawn(WallView.start)
Runner.start()
Arrow.start(Ui.Font)
Displays.start()
RaceView.begin()
StormView.start()
task.spawn(TrainerView.start)
Talk.start()
task.spawn(LimitedView.start)
task.spawn(WheelView.start)
task.spawn(PlazaView.start)
VoltView.start()
AuraView.start()
task.spawn(SnowView.start)
TruckView.start()
EggView.start()
MeadowView.start()
EggShop.start()
Opening.start()
Arcade.start()
task.spawn(Valleys.start);

(Remotes:WaitForChild("State") :: RemoteEvent).OnClientEvent:Connect(State.set);
(Remotes:WaitForChild("Note") :: RemoteEvent).OnClientEvent:Connect(Hud.toast)

-- The server only sends as many racers as you have friends, up to five
Friends.start(function(count)
	(Remotes:WaitForChild("Ask") :: RemoteEvent):FireServer("friends", count)
end)

-- Where to go: your COLLECT ZONE while you're holding brainrots, and the race for
-- someone who has never been in one
local entry = Workspace:WaitForChild("Map"):WaitForChild("Gate"):WaitForChild("EntryMat") :: BasePart
-- Still in their first few races
local function new(state: State.State): boolean
	return state.races > 0 and state.races < 5 and state.rebirths == 0
end
-- What they could upgrade now and haven't for a while. One at a time: the one that waited longest.
local bought: { [string]: { level: number, races: number } } = {}
local function upgrade(state: State.State): string?
	local choice: string?, longest = nil, 2 -- races
	for _, which in { "speed", "strength", "trainer" } do
		local level = (state :: any)[which] :: number
		local last = bought[which]
		if not last or last.level ~= level then
			last = { level = level, races = if level == 0 then 0 else state.races }
			bought[which] = last
		end
		local waited = state.races - last.races
		local price = if which ~= "trainer" then Economy.upgradePrice(which, level) elseif Economy.training(state.huss) then Economy.trainerPrice(level) else nil
		if waited > longest and state.money >= (price or math.huge) then
			choice, longest = which, waited
		end
	end
	return if state.tips.prizes then choice else nil
end
-- During the opening Don Voltino says what to do. After that it's the short line under the money.
local function teach(words: string?, goal: string?)
	local state = State.now
	if state and not state.tips.prizes then
		Talk.task(words)
		Hud.goal(nil)
	else
		Talk.task(nil)
		Hud.goal(goal or words, true)
	end
end
-- What an upgrade is for: he says it once each time the arrow comes, and the short line stays
local reminded = ""
local function remind(state: State.State, which: string, words: string, goal: string)
	local about = which .. tostring((state :: any)[which])
	if reminded ~= about then
		reminded = about
		Talk.say(words, 7)
	end
	Hud.goal(goal, true)
end
-- After the opening: the rest of what there is, one thing at a time, each when they can use it.
-- He says it, the arrow leads to the real spot, and it stays until they've done it.
type Lesson = { id: string, words: string, now: (State.State) -> boolean, done: ((State.State) -> boolean)?, where: ((State.State) -> Vector3?)? }
local function cheapest(state: State.State): (State.Item?, number)
	local best: State.Item?, price = nil, math.huge
	for _, item in state.items do
		if item.pays then -- those grow by themselves
			continue
		end
		local costs = Economy.levelPrice(item.kind, item.level)
		if item.slot and costs < price then
			best, price = item, costs
		end
	end
	return best, price
end
local function strengthShop(): Vector3
	return (Workspace :: any).Map.Upgrades.Zone.Position
end
local LESSONS: { Lesson } = {
	{ id = "level", words = "Tap Plot to upgrade a brainrot and earn more!", now = function(state)
		local _, price = cheapest(state)
		return state.money >= price
	end, done = function(state)
		for _, item in state.items do
			if item.level > 1 then
				return true
			end
		end
		return false
	end, where = function(state)
		return Plots.place(state.plot).Position
	end },
	{ id = "strength", words = "Brainrots are heavy. Get stronger, so they don't slow you down!", now = function(state)
		return state.money >= (Economy.upgradePrice("strength", state.strength) or math.huge)
	end, done = function(state)
		return state.strength > 0
	end, where = strengthShop },
	{ id = "backpack", words = "Get a bigger backpack to carry more!", now = function(state)
		return state.money >= (Economy.upgradePrice("backpack", state.backpack) or math.huge)
	end, done = function(state)
		return state.backpack > 0
	end, where = strengthShop },
	{ id = "index", words = "The INDEX on the left shows every brainrot you found. Can you get all of them?", now = function(state)
		return state.races >= 4
	end },
	{ id = "rebirth", words = "You can REBIRTH! You start over, but from now on you earn way more money.", now = function(state)
		return state.rebirths == 0 and state.speedShown >= Config.RebirthSpeed and state.money >= Economy.rebirthPrice(0)
	end },
}
local LESSON_SECONDS = 60 -- then he gives up on it
local lesson: Lesson? = nil
local function towardGate(state:State.State, target:Vector3):Vector3
	local root=Runner.body()
	local here=Plots.place(state.plot)
	if root and #state.holding==0 and state.egg~=1 then
		local p=here:PointToObjectSpace(root.Position)
		if math.abs(p.X)<26 and p.Z > -47 and p.Z<32 then
			return here:PointToWorldSpace(Vector3.new(0,1,-46))
		end
	end
	return target
end
local goalKey, goalWords = "", ""
local function guide()
	local state = State.now
	if not state then
		return
	elseif player:GetAttribute("Racing") then
		if not RaceView.pointing then
			Arrow.to(nil)
		end
		Hud.goal(nil)
	elseif Opening.race then
		Arrow.to(towardGate(state,entry.Position))
		teach("Race again! Follow the arrow and walk in!")
	elseif Opening.speed then
		Arrow.to(towardGate(state,(Workspace :: any).Map.Upgrades.Zone.Position))
		teach("Follow the arrow and upgrade your speed!")
	elseif Opening.court then
		Arrow.to(TrainerView.where)
		teach("Now get your basketball court, so you can huss longer!", "Get your basketball court!")
	elseif Opening.busy then
		Arrow.to(EggView.where)
		teach(if EggView.where then `{Hud.holds()} to crack it open!` else nil)
	elseif state.egg == 1 and #state.holding == 0 then -- not a word about the race before the egg
		Arrow.to(nil)
		teach(nil)
	elseif EggView.where then
		Arrow.to(EggView.where)
		local product = EggView.product or "Lucky Block"
		teach(`{Hud.holds()} to open your {product}!`, `Open your {product}!`)
	elseif player:GetAttribute("Trained") and not Opening.after then -- the words over the treadmill are enough
		Arrow.to(nil)
		Hud.goal(nil)
	elseif #state.holding > 0 then
		local held=(Hud.gui:GetAttribute("HeldEgg") or 0)>0
		local now=state.instantUsed<10
		teach(if not held then "Tap your egg at the bottom to hold it!" elseif Hud.touch() then (if now then "Tap OPEN EGG to see who's inside!" else "Tap PLACE EGG and it grows in your base!") else (if now then "Press E to see who's inside your egg!" else "Press E and your egg grows in your base!"), if not held then "Hold your egg!" elseif now then "Open your egg!" else "Place your egg!")
		Arrow.to(nil)
	elseif state.pendingEggs > 0 and state.races == 1 and not state.tips.storm then
		Arrow.to(nil)
		teach(if Hud.touch() then "Tap HATCH EGG to see who's inside!" else "Press E to see who's inside your egg!", "Hatch your egg!")
	elseif new(state) and state.tips.prizes and VoltView.owes(state) and VoltView.where then
		Arrow.to(VoltView.where)
		Hud.goal("Get your FREE aura!", true)
	elseif (state.races < 2 and not state.tips.prizes) or Opening.after then
		Arrow.to(towardGate(state,entry.Position))
		if state.tips.prizes then
			Talk.task(nil)
			Hud.goal("Race to get more of these!", true)
		else
			teach("Want more brainrots? Follow the arrow and walk into the race!")
		end
	elseif lesson and lesson.where then
		Arrow.to(lesson.where(state))
		Talk.task(lesson.words)
		Hud.goal(nil)
	elseif upgrade(state) == "speed" then
		Arrow.to(towardGate(state,(Workspace :: any).Map.Upgrades.Zone.Position))
		remind(state, "speed", "More speed helps you travel to harder zones and get their brainrots!", "Upgrade your speed!")
	elseif upgrade(state) == "strength" then
		Arrow.to(towardGate(state,(Workspace :: any).Map.Upgrades.Zone.Position))
		remind(state, "strength", "More strength helps you carry more brainrots without getting slower!", "Upgrade your strength!")
	elseif upgrade(state) == "trainer" and TrainerView.where then
		Arrow.to(TrainerView.where)
		remind(state, "trainer", "The basketball court upgrades your huss, so you can huss longer!", if state.trainer == 0 then "Get your basketball court!" else "Upgrade your court!")
	else
		Arrow.to(nil)
		Talk.task(nil)
		-- What they're closest to, with how far they are. It comes back after every race and upgrade.
		local goal = Goals.next(state)
		local key = `{goal.words}/{state.races}/{state.speed}`
		if key ~= goalKey then
			goalKey, goalWords = key, `{goal.words}  •  {goal.detail}`
		end
		Hud.goal(goalWords)
	end
end
local owed = true
State.watch(function(state)
	local owes = VoltView.owes(state)
	if owed and not owes and new(state) and state.races == 1 then -- just got it, so off to try it out
		Opening.point()
	end
	owed = owes
	guide()
end)
task.spawn(function() -- he walks, so the arrow has to follow him
	while true do
		task.wait(0.3)
		local state = State.now
		if state and ((new(state) and VoltView.owes(state)) or Opening.race or Opening.speed or Opening.after) then
			guide()
		end
	end
end)
task.spawn(function()
	local tip = Remotes:WaitForChild("Ask") :: RemoteEvent
	local rest, shown = 6, 0 -- seconds until the next one, and how long this one has been there
	while true do
		task.wait(1)
		local state = State.now
		local home = state ~= nil and state.tips.prizes == true and not Opening.busy and not Opening.after and not player:GetAttribute("Racing") and not player:GetAttribute("Trained") and #state.holding == 0 and not EggView.where and not (new(state) and VoltView.owes(state))
		local now = lesson
		if not state or not home then
			continue
		elseif now then
			shown += 1
			if (now.done and now.done(state)) or shown > LESSON_SECONDS then
				tip:FireServer("tip", now.id)
				state.tips[now.id] = true -- the server's own word for it comes a moment later
				lesson, rest = nil, 6
				Talk.task(nil)
				guide()
			end
			continue
		end
		rest -= 1
		if rest > 0 or Panels.opened() or Talk.talking() then
			continue
		end
		for _, one in LESSONS do
			if state.tips[one.id] then
				continue
			elseif one.done and one.done(state) then -- found it by themselves
				tip:FireServer("tip", one.id)
				state.tips[one.id] = true
			elseif one.now(state) then
				if one.where then
					lesson, shown = one, 0
					guide()
				else
					Talk.say(one.words, 8)
					tip:FireServer("tip", one.id)
					state.tips[one.id] = true
					rest = 14
				end
				break
			end
		end
	end
end)
EggView.changed = guide
Opening.changed = guide
player:GetAttributeChangedSignal("Racing"):Connect(function()
	Opening.after = false
	guide()
end)

task.spawn(function()
	for _ = 1, 10 do -- Roblox may not be ready for this right away
		if pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end) then
			break
		end
		task.wait(0.5)
	end
end)
