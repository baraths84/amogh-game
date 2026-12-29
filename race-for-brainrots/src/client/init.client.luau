--!strict
-- Starts everything on a player's screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Plots = require(Shared:WaitForChild("Plots"))
local Zones = require(Shared:WaitForChild("Zones"))
local Arcade = require(script.Arcade)
local Arrow = require(script.Arrow)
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
local TrainerView = require(script.TrainerView)
local TruckView = require(script.TruckView)
local Ui = require(script.Ui)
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
Runner.start()
Arrow.start(Ui.Font)
Displays.start()
RaceView.begin()
StormView.start()
task.spawn(TrainerView.start)
task.spawn(LimitedView.start)
task.spawn(WheelView.start)
task.spawn(WeekView.start)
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
local function guide()
	local state = State.now
	if not state then
		return
	elseif player:GetAttribute("Racing") then
		if not RaceView.pointing then
			Arrow.to(nil)
		end
		Hud.goal(nil)
	elseif Opening.busy then
		Arrow.to(EggView.where)
		Hud.goal(if EggView.where then "Hatch your egg!" else nil, true)
	elseif state.egg == 1 and #state.holding == 0 then -- not a word about the race before the egg
		Arrow.to(nil)
		Hud.goal(nil)
	elseif EggView.where then
		Arrow.to(EggView.where)
		Hud.goal("Open your Lucky Block!", true)
	elseif player:GetAttribute("Trained") then -- the words over the treadmill are enough
		Arrow.to(nil)
		Hud.goal(nil)
	elseif #state.holding > 0 then
		Hud.goal("Take them to your base!", true)
		Arrow.to((Plots.place(state.plot) * CFrame.new(Plots.CollectZone)).Position)
	elseif (state.races == 0 and not state.tips.prizes) or Opening.after then
		Arrow.to(entry.Position)
		Hud.goal("Race to get more of these!")
	else
		Arrow.to(nil)
		local _, reached = Zones.at(state.best)
		local next = reached + 1
		Hud.goal(if Zones.List[next] then `Reach {Zones.List[next].name}!` else "You reached every valley!")
	end
end
State.watch(guide)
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
