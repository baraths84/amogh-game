--!strict
-- Snow that falls gently wherever you look, but not indoors and not on top of a calamity.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local HIGH = 30

local SnowView = {}
function SnowView.start()
	if not Config.Winter then
		return
	end
	local cloud = Instance.new("Part")
	cloud.Name = "SnowCloud"
	cloud.Anchored, cloud.CanCollide, cloud.CanTouch, cloud.CanQuery, cloud.CastShadow = true, false, false, false, false
	cloud.Transparency = 1
	cloud.Size = Vector3.new(120, 1, 120)
	local snow = Instance.new("ParticleEmitter")
	snow.Name = "Flakes"
	snow.EmissionDirection = Enum.NormalId.Bottom
	snow.Rate = if UserInputService.TouchEnabled then 16 else 45
	snow.Lifetime = NumberRange.new(5, 7)
	snow.Speed = NumberRange.new(7, 10)
	snow.SpreadAngle = Vector2.new(12, 12)
	snow.Size = NumberSequence.new(0.34)
	snow.Color = ColorSequence.new(Color3.fromRGB(250, 252, 255))
	snow.LightInfluence = 1
	snow.Parent = cloud
	cloud.Parent = Workspace
	local rest = 0
	RunService.PreRender:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local ahead = camera.CFrame.LookVector
		cloud.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(ahead.X * 35, HIGH, ahead.Z * 35))
		rest -= dt
		if rest <= 0 then
			rest = 0.4
			local roof = Workspace:Raycast(camera.CFrame.Position, Vector3.new(0, HIGH, 0))
			snow.Enabled = roof == nil and Workspace:GetAttribute("Storm") == nil
		end
	end)
end

return SnowView
