--!strict
-- Keeps the game smooth on weaker devices, without anyone having to ask for it.
-- Phones and tablets start with lighter effects (Glow.lite). If any device still
-- runs slowly for a while, it also gives up shadows and the smallest decorations.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Glow = require(script.Parent.Glow)

local SETTLE = 12 -- seconds after joining before speed counts, while things still load
local WINDOW = 5 -- seconds measured at a time
local SLOW = 34 -- frames a second
local STRIKES = 2 -- slow windows in a row before anything changes
local LONGEST = 0.5 -- a frame longer than this is the app being away, not slowness
local PER_FRAME = 40 -- decorations taken out at once
-- Small things nobody would miss, and that no other script looks for
local TRIM = {
	VineLeaf = true, Blade = true, Berry = true, Stem = true, Flower = true, FenceSpike = true, BarkMark = true,
	LockerVent = true, KiteTailFlag = true, MushroomStem = true, MushroomCap = true, CoralMouth = true, CoralTip = true,
}

local Lite = {}
Lite.saving = false -- has it given up shadows too?

function Lite.lighten()
	Glow.lite = true
	Glow.soft = true
end

function Lite.save()
	if Lite.saving then
		return
	end
	Lite.saving = true
	Lite.lighten()
	Lighting.GlobalShadows = false
	task.spawn(function()
		local taken = 0
		for _, item in Workspace:WaitForChild("Map"):GetDescendants() do
			if TRIM[item.Name] and item:IsA("BasePart") and not item.CanCollide then
				item:Destroy()
				taken += 1
				if taken % PER_FRAME == 0 then
					task.wait()
				end
			end
		end
	end)
end

function Lite.start()
	if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
		Lite.lighten()
	end
	local from = os.clock() + SETTLE
	local frames, seconds, strikes = 0, 0, 0
	local watching: RBXScriptConnection
	watching = RunService.PreSimulation:Connect(function(elapsed)
		if os.clock() < from or elapsed > LONGEST then
			return
		end
		frames += 1
		seconds += elapsed
		if seconds < WINDOW then
			return
		end
		strikes = if frames / seconds < SLOW then strikes + 1 else 0
		frames, seconds = 0, 0
		if strikes >= STRIKES then
			watching:Disconnect()
			Lite.save()
		end
	end)
end

return Lite
