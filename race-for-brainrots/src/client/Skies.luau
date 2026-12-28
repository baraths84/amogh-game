--!strict
-- Each valley has its own light. It changes slowly as you run from one to the next.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Zones = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Zones"))

local Skies = {}
local current = 0

function Skies.show(index: number)
	if index == current then
		return
	end
	current = index
	local light = Zones.List[index].light
	local slowly = TweenInfo.new(2.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	-- Around midnight the short way is backwards
	if math.abs(Lighting.ClockTime - light.clock) > 12 then
		Lighting.ClockTime = light.clock
	end
	TweenService:Create(Lighting, slowly, { ClockTime = light.clock, Brightness = light.bright, Ambient = light.ambient, OutdoorAmbient = light.ambient }):Play()
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if air then
		TweenService:Create(air, slowly, { Color = light.haze, Density = light.density }):Play()
	end
	local tint = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if tint then
		TweenService:Create(tint, slowly, { TintColor = light.tint }):Play()
	end
end

return Skies
