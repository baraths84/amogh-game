--!strict
-- Starts everything on a player's screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Plots = require(Shared:WaitForChild("Plots"))
local Zones = require(Shared:WaitForChild("Zones"))
local Arrow = require(script.Arrow)
local Displays = require(script.Displays)
local Friends = require(script.Friends)
local Hud = require(script.Hud)
local LimitedView = require(script.LimitedView)
local Panels = require(script.Panels)
local RaceView = require(script.RaceView)
local Runner = require(script.Runner)
local Valleys = require(script.Valleys)
local Sounds = require(script.Sounds)
local StormView = require(script.StormView)
local State = require(script.State)
local TrainerView = require(script.TrainerView)
local TruckView = require(script.TruckView)
local Ui = require(script.Ui)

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
TruckView.start()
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
	if not state or RaceView.dreaming then
		return
	elseif player:GetAttribute("Racing") then
		if not RaceView.pointing then
			Arrow.to(nil)
		end
		Hud.goal(nil)
	elseif player:GetAttribute("Trained") then -- the words over the treadmill are enough
		Arrow.to(nil)
		Hud.goal(nil)
	elseif #state.holding > 0 then
		Hud.goal("Put your brainrots in your base!")
		Arrow.to((Plots.place(state.plot) * CFrame.new(Plots.CollectZone)).Position, "COLLECT ZONE")
	elseif not state.tips.race then
		Arrow.to(entry.Position, "WALK IN TO RACE!")
		Hud.goal("Race for your first brainrot!")
	else
		Arrow.to(nil)
		local _, reached = Zones.at(state.best)
		local next = reached + 1
		Hud.goal(if Zones.List[next] then `Reach {Zones.List[next].name}!` else "You reached every valley!")
	end
end
State.watch(guide)
RaceView.woke = guide
player:GetAttributeChangedSignal("Racing"):Connect(guide)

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
