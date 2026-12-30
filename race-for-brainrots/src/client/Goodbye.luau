--!strict
-- The send-off at the end of the opening: confetti, a fanfare, and Barath's own sound and picture
-- when Config.GoodbyeSound and Config.GoodbyePicture have a number.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Hud = require(script.Parent.Hud)
local Runner = require(script.Parent.Runner)
local Sounds = require(script.Parent.Sounds)

local COLORS = { Color3.fromRGB(255, 96, 96), Color3.fromRGB(255, 214, 72), Color3.fromRGB(96, 220, 110), Color3.fromRGB(86, 170, 255), Color3.fromRGB(200, 110, 246) }

local Goodbye = {}

-- Starts it. The answer is a function that takes it all away again.
function Goodbye.play(): () -> ()
	local things: { Instance } = {}
	local root = Runner.body()
	if root then
		local spot = Instance.new("Attachment")
		spot.Position = root.Position + Vector3.new(0, 11, 0)
		spot.Parent = Workspace.Terrain
		table.insert(things, spot)
		for _, color in COLORS do
			local paper = Instance.new("ParticleEmitter")
			paper.Name = "Confetti"
			paper.Texture = "rbxasset://textures/whiteCircle.png"
			paper.Color = ColorSequence.new(color)
			paper.Size = NumberSequence.new(0.32)
			paper.Lifetime = NumberRange.new(2.4, 3.6)
			paper.Speed = NumberRange.new(9, 20)
			paper.SpreadAngle = Vector2.new(70, 70)
			paper.Acceleration = Vector3.new(0, -13, 0)
			paper.Drag = 1.6
			paper.Rotation, paper.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-260, 260)
			paper.Rate = 0
			paper.Parent = spot
			paper:Emit(24)
		end
	end
	if Config.GoodbyeSound ~= 0 then
		local sound = Instance.new("Sound")
		sound.Name = "Goodbye"
		sound.SoundId = `rbxassetid://{Config.GoodbyeSound}`
		sound.Volume = 0.8
		sound.Parent = SoundService
		sound:Play()
		task.delay(15, function()
			sound:Destroy()
		end)
	else
		Sounds.play("Win")
		task.delay(0.35, Sounds.play, "Go", 0.7, 1.2)
	end
	if Config.GoodbyePicture ~= 0 then
		local picture = Instance.new("ImageLabel")
		picture.Name = "Goodbye"
		picture.BackgroundTransparency = 1
		picture.AnchorPoint = Vector2.new(0.5, 0.5)
		picture.Position, picture.Size = UDim2.fromScale(0.5, 0.36), UDim2.fromOffset(300, 300)
		picture.ScaleType = Enum.ScaleType.Fit
		picture.Image = `rbxassetid://{Config.GoodbyePicture}`
		picture.Parent = Hud.gui
		table.insert(things, picture)
	end
	return function()
		for _, one in things do
			one:Destroy()
		end
	end
end

return Goodbye
