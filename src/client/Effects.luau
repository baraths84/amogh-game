--!strict
-- The VISUAL EFFECTS switch: with it off, nothing sparkles, smokes or trails, which
-- also helps slower phones. The game stays playable, because warnings, health bars
-- and blasts aren't particles.
local Workspace = game:GetService("Workspace")

local Glow = require(script.Parent.Glow)

local Effects = {}
local off = false
local stopped: { [any]: boolean } = {} -- what was running when it was turned off
local listening: RBXScriptConnection? = nil

local function stop(item: Instance)
	if item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") or item:IsA("Smoke") or item:IsA("Fire") or item:IsA("Sparkles") then
		local effect = item :: any
		if effect.Enabled then
			stopped[effect] = true
			effect.Enabled = false
		end
		if item:IsA("ParticleEmitter") then
			item:Clear()
		end
	end
end

function Effects.set(on: boolean)
	if on ~= off then
		return -- nothing changes
	end
	off = not on
	Glow.soft, Glow.off = off or Glow.lite, off
	if off then
		listening = Workspace.DescendantAdded:Connect(function(item)
			task.defer(stop, item) -- once whoever made it is done setting it up
		end)
		for _, item in Workspace:GetDescendants() do
			stop(item)
		end
	else
		if listening then
			listening:Disconnect()
			listening = nil
		end
		for effect in stopped do
			if effect.Parent then
				effect.Enabled = true
			end
		end
		table.clear(stopped)
	end
end

function Effects.on(): boolean
	return not off
end

return Effects
