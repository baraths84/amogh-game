--!strict
-- The fight before the story, as you see it: a rock over the sunset, an aura far
-- bigger than yours, and the Hush. src/server/Opening.luau decides when it's cut.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Chrome = require(script.Parent.Chrome)
local Fight = require(script.Parent.Fight)
local Glow = require(script.Parent.Glow)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local rgb = Color3.fromRGB
local v = Vector3.new
local GOLD, PALE, DARK = rgb(255, 176, 74), rgb(255, 236, 190), rgb(150, 128, 214)
local STONE, MOSS = rgb(112, 98, 92), rgb(92, 114, 56)
local WIDE = 26 -- from the middle to the edge you can't walk past
local ANSWER = 5 -- seconds to wait for the server before going on without the fight
local LONGEST = 24
local CUT = 1.7

local player = Players.LocalPlayer
local deep = Sounds.phonk("Deep", Workspace)
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Opening") :: RemoteEvent
local Opening = {}

local function rootOf(): BasePart?
	local character = player.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	return if part and part:IsA("BasePart") then part else nil
end

local function piece(name: string, size: Vector3, color: Color3, material: Enum.Material, at: CFrame, folder: Folder): BasePart
	local part = Glow.solid(name, size, color, folder, false)
	part.Material = material
	part.Anchored, part.CanCollide = true, false
	part.CFrame = at
	return part
end

-- A broken crag with a ruined gate on it. Its top is half a stud over at.
local function rock(at: Vector3): Folder
	local folder = Instance.new("Folder")
	folder.Name = "OpeningRock"
	folder.Parent = Workspace
	local top = at.Y + 0.5
	local floor = piece("Floor", v(WIDE * 2 + 8, 4, WIDE * 2 + 8), MOSS, Enum.Material.Ground, CFrame.new(at.X, top - 2, at.Z), folder)
	floor.CanCollide, floor.Transparency = true, 1
	local turf = piece("Turf", v(1.4, WIDE * 2 - 1, WIDE * 2 - 1), MOSS, Enum.Material.Grass, CFrame.new(at.X, top - 0.7, at.Z) * CFrame.Angles(0, 0, math.pi / 2), folder);
	(turf :: Part).Shape = Enum.PartType.Cylinder
	for i = 0, 21 do -- a broken edge of rock all the way round it
		local angle, size = i * math.pi / 11, 6 + i * 7 % 5
		piece("Rim", v(size, 4 + i * 5 % 4, size * 0.8), STONE, Enum.Material.Rock, CFrame.new(at.X + math.cos(angle) * (WIDE - 0.6), top - 1.9 + i * 3 % 4 * 0.3, at.Z + math.sin(angle) * (WIDE - 0.6)) * CFrame.Angles(0.12 * (i % 3 - 1), -angle + i * 0.4, 0.1 * (i % 2)), folder)
	end
	for i = 0, 11 do
		local angle, low = i * math.pi / 6, i % 3
		local out = WIDE * (0.74 - low * 0.14)
		piece("Rock", v(17, 15 + low * 8, 15), STONE, Enum.Material.Rock, CFrame.new(at.X + math.cos(angle) * out, top - 9 - low * 5, at.Z + math.sin(angle) * out) * CFrame.Angles(0.1 * (low - 1), i * 0.9, 0.08 * low), folder)
	end
	piece("Root", v(20, 34, 20), STONE, Enum.Material.Rock, CFrame.new(at.X, top - 24, at.Z) * CFrame.Angles(0.1, 0.6, 0.06), folder)
	for i = 0, 7 do -- walls you can't see, so nobody falls off
		local angle = i * math.pi / 4
		local wall = piece("Edge", v(1, 40, WIDE), STONE, Enum.Material.Rock, CFrame.new(at.X, top + 18, at.Z) * CFrame.Angles(0, angle, 0) * CFrame.new(WIDE - 2, 0, 0), folder)
		wall.CanCollide, wall.Transparency, wall.CastShadow = true, 1, false
	end
	-- What's left of a shrine, behind where the Hush stands
	local red, slate = rgb(150, 52, 42), rgb(58, 56, 66)
	for side = -1, 1, 2 do
		piece("Post", v(2, 17 + side * 2, 2), red, Enum.Material.Wood, CFrame.new(at.X + side * 9, top + 8 + side, at.Z - 20) * CFrame.Angles(0, 0, side * 0.05), folder)
	end
	piece("Beam", v(15, 1.8, 2.4), red, Enum.Material.Wood, CFrame.new(at.X + 5, top + 16.4, at.Z - 20) * CFrame.Angles(0, 0, -0.09), folder)
	piece("Cap", v(17, 1.1, 3.4), slate, Enum.Material.Slate, CFrame.new(at.X + 5.4, top + 18, at.Z - 20) * CFrame.Angles(0, 0, -0.09), folder)
	piece("Fallen", v(13, 1.8, 2.4), red, Enum.Material.Wood, CFrame.new(at.X - 12, top + 0.8, at.Z - 14) * CFrame.Angles(0, 0.7, 0.05), folder)
	for i, spot in { v(-19, 1.4, -4), v(18, 1.8, -8), v(19, 1, 8), v(-17, 0.8, 12), v(13, 1.2, -18) } do
		piece("Boulder", v(4 + i % 3, 3 + i % 2 * 1.6, 4), STONE, Enum.Material.Rock, CFrame.new(at.X + spot.X, top + spot.Y - 0.8, at.Z + spot.Z) * CFrame.Angles(i * 0.2, i, 0.2), folder)
	end
	return folder
end

-- A champion's aura, around your feet for as long as the fight lasts
local function champion(folder: Folder): (number) -> ()
	local lotus, sigil = Glow.lotus(10, 5.4, GOLD, folder), Glow.sigil(6.6, GOLD, folder)
	local inner = Glow.lotus(8, 3, PALE, folder)
	local fire = Glow.hidden("Fire", folder)
	fire.Size = v(5, 0.4, 5)
	Glow.blaze(fire, GOLD, 1.2)
	return function(_)
		local root = rootOf()
		if root then
			local floor, time = root.Position - v(0, 2.7, 0), os.clock()
			lotus.CFrame = CFrame.new(floor) * CFrame.Angles(0, time * 0.5, 0)
			sigil.CFrame = CFrame.new(floor + v(0, 0.1, 0)) * CFrame.Angles(0, -time * 0.35, 0)
			inner.CFrame = CFrame.new(floor + v(0, 0.2, 0)) * CFrame.Angles(0, -time * 0.8, 0)
			fire.CFrame = CFrame.new(floor)
		end
	end
end

local function hush(): Vector3?
	for _, one in Workspace:WaitForChild("Bots"):GetChildren() do
		if one:GetAttribute("Arena") == "Opening" .. player.UserId then
			return one:GetAttribute("Position") :: Vector3?
		end
	end
	return nil
end

-- Turns the camera to the Hush, once the server has put you on the rock
local function face(at: Vector3, stillWanted: () -> boolean)
	local camera, deadline = Workspace.CurrentCamera, os.clock() + 2
	while stillWanted() and os.clock() < deadline do
		local root = rootOf()
		if root and (root.Position - at).Magnitude < WIDE * 2 then
			local foe = at + v(0, 6, -11)
			local back = root.Position - v(foe.X, root.Position.Y, foe.Z)
			camera.CFrame = CFrame.lookAt(root.Position + back.Unit * 12 + v(0, 5, 0), foe)
			return
		end
		task.wait()
	end
end

-- The Hush stops being gentle: the camera is dragged toward it, and it swallows the light.
local function swallow(screen: ScreenGui, at: Vector3, stillWanted: () -> boolean)
	deep()
	local camera = Workspace.CurrentCamera
	local foe = hush() or at + v(0, 4, -8)
	local from = camera.CFrame
	local dark = Ui.frame("Dark", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.1, 1.1), Vector2.new(0.5, 0.5), screen)
	dark.BackgroundColor3, dark.BackgroundTransparency, dark.ZIndex = rgb(8, 10, 28), 1, 8
	Glow.swell(foe, DARK, 30, CUT, 0.35)
	for i = 1, 3 do
		Glow.ripple(foe - v(0, 2, 0), DARK, 8 + i * 7, CUT * (0.5 + i * 0.16), nil, 0.3)
	end
	Glow.sparks(foe, DARK, 40, 26)
	camera.CameraType = Enum.CameraType.Scriptable
	local back = v(from.Position.X - foe.X, 0, from.Position.Z - foe.Z)
	local goal = CFrame.lookAt(foe + (if back.Magnitude > 0.1 then back.Unit else v(0, 0, 1)) * 5 + v(0, 0.6, 0), foe + v(0, 2.6, 0))
	TweenService:Create(dark, TweenInfo.new(CUT * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, CUT * 0.5), { BackgroundTransparency = 0 }):Play()
	local began = os.clock()
	while os.clock() - began < CUT and stillWanted() do
		local along = math.min(1, (os.clock() - began) / CUT)
		camera.CFrame = from:Lerp(goal, along * along)
		task.wait()
	end
end

-- Plays the fight, and returns once it has been cut short, or can't be played.
-- The dark is left on the screen for the story to begin from.
function Opening.play(screen: ScreenGui, shade: Frame, stillWanted: () -> boolean)
	local at: Vector3?, cutNow = nil, false
	local listening = remote.OnClientEvent:Connect(function(what: string, where: Vector3?)
		if what == "Rock" then
			at = where
		elseif what == "Cut" then
			cutNow = true
		end
	end)
	local deadline = os.clock() + ANSWER
	while not rootOf() and stillWanted() and os.clock() < deadline do
		task.wait(0.1)
	end
	remote:FireServer("Start")
	while not at and stillWanted() and os.clock() < deadline do
		task.wait(0.05)
	end
	local place = at
	if place and stillWanted() then
		local folder = rock(place)
		local glow = champion(folder)
		local moving = RunService.PreSimulation:Connect(glow)
		remote:FireServer("Ready")
		Fight.legend = true -- your blasts are as big as they get
		local words = Ui.frame("Battle", UDim2.fromScale(0.5, 0.2), UDim2.fromOffset(900, 130), Vector2.new(0.5, 0.5), screen)
		words.BackgroundTransparency, words.ZIndex = 1, 7
		Chrome.line("Name", UDim2.fromOffset(0, 0), UDim2.fromOffset(900, 80), 62, words)("THE LAST BATTLE")
		local how = Ui.label("How", UDim2.fromOffset(220, 84), UDim2.fromOffset(460, 40), 26, words)
		how.TextColor3, how.TextStrokeTransparency = PALE, 0.2
		how.Text = if UserInputService.TouchEnabled then "TAP TO BLAST THE HUSH!" elseif UserInputService.GamepadEnabled and not UserInputService.MouseEnabled then "R2 TO BLAST THE HUSH!" else "CLICK TO BLAST THE HUSH!"
		how.BackgroundColor3, how.BackgroundTransparency = Ui.Ink, 0.3 -- so it reads over the sunset
		Ui.round(how, 8)
		face(place, stillWanted)
		TweenService:Create(shade, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		local began = os.clock()
		while not cutNow and stillWanted() and os.clock() - began < LONGEST do
			if words.Visible and os.clock() - began > 4.5 then
				words.Visible = false
			end
			task.wait(0.05)
		end
		words:Destroy()
		if stillWanted() then
			swallow(screen, place, stillWanted)
		end
		shade.BackgroundTransparency = 0
		moving:Disconnect()
		folder:Destroy()
		Fight.legend = false
	end
	local dark = screen:FindFirstChild("Dark")
	if dark then
		dark:Destroy()
	end
	if not stillWanted() and Workspace.CurrentCamera then
		Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end
	remote:FireServer("End")
	listening:Disconnect()
end

return Opening
