--!strict
-- Starts everything on a player's screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy"))
local Plots = require(Shared:WaitForChild("Plots"))
local Zones = require(Shared:WaitForChild("Zones"))
local Arcade = require(script.Arcade)
local Arrow = require(script.Arrow)
local AuraView = require(script.AuraView)
local CreatorPanel = require(script.CreatorPanel)
local Displays = require(script.Displays)
local EggView = require(script.EggView)
local Friends = require(script.Friends)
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
local WeekView = require(script.WeekView)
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
Runner.start()
Arrow.start(Ui.Font)
Displays.start()
RaceView.begin()
StormView.start()
task.spawn(TrainerView.start)
Talk.start()
task.spawn(LimitedView.start)
task.spawn(WheelView.start)
task.spawn(WeekView.start)
VoltView.start()
AuraView.start()
task.spawn(SnowView.start)
TruckView.start()
EggView.start()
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
		Arrow.to(entry.Position)
		teach("Now walk into the race again. The rarest brainrots are far away!")
	elseif Opening.speed then
		Arrow.to((Workspace :: any).Map.SpeedShop.Zone.Position)
		teach("You need way more speed for that one. Follow the arrow and buy some!")
	elseif Opening.court then
		Arrow.to(TrainerView.where)
		teach("Next: your own basketball court! Follow the arrow and buy it.", "Get your basketball court!")
	elseif Opening.busy then
		Arrow.to(EggView.where)
		teach(if EggView.where then `Yo, I'm Don Voltino! {Hud.holds()} to open your egg!` else nil)
	elseif state.egg == 1 and #state.holding == 0 then -- not a word about the race before the egg
		Arrow.to(nil)
		teach(nil)
	elseif EggView.where then
		Arrow.to(EggView.where)
		teach(`{Hud.holds()} to open your Lucky Block!`, "Open your Lucky Block!")
	elseif player:GetAttribute("Trained") then -- the words over the treadmill are enough
		Arrow.to(nil)
		Hud.goal(nil)
	elseif #state.holding > 0 then
		teach("Walk into the green zone to put it in your base!", "Take them to your base!")
		Arrow.to((Plots.place(state.plot) * CFrame.new(Plots.CollectZone)).Position)
	elseif new(state) and state.tips.prizes and VoltView.owes(state) and VoltView.where then
		Arrow.to(VoltView.where)
		Hud.goal("Get your FREE aura!", true)
	elseif (state.races < 2 and not state.tips.prizes) or Opening.after then
		Arrow.to(entry.Position)
		if state.tips.prizes then
			Talk.task(nil)
			Hud.goal("Race to get more of these!", true)
		else
			teach("Follow the arrow and walk into the race to get more!")
		end
	elseif upgrade(state) == "speed" then
		Arrow.to((Workspace :: any).Map.SpeedShop.Zone.Position)
		remind(state, "speed", "More speed helps you travel to harder zones and get their brainrots!", "Upgrade your speed!")
	elseif upgrade(state) == "strength" then
		Arrow.to((Workspace :: any).Map.StrengthShop.Zone.Position)
		remind(state, "strength", "More strength helps you carry more brainrots without getting slower!", "Upgrade your strength!")
	elseif upgrade(state) == "trainer" and TrainerView.where then
		Arrow.to(TrainerView.where)
		remind(state, "trainer", "The basketball court upgrades your huss, so you can huss longer!", if state.trainer == 0 then "Get your basketball court!" else "Upgrade your court!")
	else
		Arrow.to(nil)
		Talk.task(nil)
		local _, reached = Zones.at(state.best)
		local next = reached + 1
		Hud.goal(if Zones.List[next] then `Reach {Zones.List[next].name}!` else "You reached every valley!")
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
		if state and new(state) and VoltView.owes(state) then
			guide()
		end
	end
end)
-- After the opening: a few more things, each one once, when they can use it
local LESSONS: { { id: string, words: string, now: (State.State) -> boolean } } = {
	{ id = "level", words = "Got money left? The orange button at each brainrot levels it up, and it makes more!", now = function(state)
		for _, item in state.items do
			if state.money >= Economy.levelPrice(item.kind, item.level) then
				return true
			end
		end
		return false
	end },
	{ id = "index", words = "The INDEX on the left shows every brainrot you found. Can you get all of them?", now = function(state)
		return state.races >= 4
	end },
	{ id = "rebirth", words = "You can REBIRTH! You start over, but from now on you earn way more money.", now = function(state)
		return state.rebirths == 0 and state.money >= Economy.rebirthPrice(0)
	end },
}
task.spawn(function()
	while true do
		task.wait(12)
		local state = State.now
		if state and state.tips.prizes and not Opening.busy and not Opening.after and not player:GetAttribute("Racing") and #state.holding == 0 and not Panels.opened() and not Talk.talking() then
			for _, lesson in LESSONS do
				if not state.tips[lesson.id] and lesson.now(state) then
					Talk.say(lesson.words, 8);
					(Remotes:WaitForChild("Ask") :: RemoteEvent):FireServer("tip", lesson.id)
					break
				end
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
