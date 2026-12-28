--!strict
-- Starts everything on a player's screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Plots = require(Shared:WaitForChild("Plots"))
local Arrow = require(script.Arrow)
local Displays = require(script.Displays)
local Friends = require(script.Friends)
local Hud = require(script.Hud)
local Panels = require(script.Panels)
local RaceView = require(script.RaceView)
local Runner = require(script.Runner)
local Skies = require(script.Skies)
local Sounds = require(script.Sounds)
local State = require(script.State)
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
Skies.show(1)
-- Phones and tablets do without the grass blades and pebbles, and run smoother
if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
	task.spawn(function()
		local track = Workspace:WaitForChild("Map"):WaitForChild("Track")
		local scenery = track:WaitForChild("Scenery", 20)
		local small = scenery and scenery:WaitForChild("Small", 20)
		if small then
			small:Destroy()
		end
	end)
end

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
	if not state or player:GetAttribute("Racing") then
		Arrow.to(nil)
	elseif #state.holding > 0 then
		Arrow.to((Plots.place(state.plot) * CFrame.new(Plots.CollectZone)).Position, "PUT THEM IN YOUR BASE!")
	elseif not state.tips.race then
		Arrow.to(entry.Position, "JOIN A RACE FOR BRAINROTS!")
	else
		Arrow.to(nil)
	end
end
State.watch(guide)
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
