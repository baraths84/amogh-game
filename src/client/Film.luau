--!strict
-- Plays a short film on your own screen: black bars, one line of words at a time,
-- and a camera that moves through sets built for the moment. The game's films are
-- in Descent.luau (going down to the Under) and Lands.luau (the quick tour).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Glow = require(script.Parent.Glow)
local Music = require(script.Parent.Music)
local Ui = require(script.Parent.Ui)
local Voice = require(script.Parent.Voice)

local rgb = Color3.fromRGB
local FADE = 0.55
local FLAME = rgb(255, 206, 140)

-- A scene can build things in a folder, and is told how far along it is, from 0 to 1
export type Step = (along: number, elapsed: number) -> ()
export type Scene = {
	text: string,
	title: string?, -- a place's name, in big letters
	seconds: number,
	camera: (along: number) -> CFrame,
	build: ((folder: Folder) -> Step?)?,
}
export type Reel = {
	name: string,
	scenes: { Scene },
	speaker: string, -- whose voice reads the lines
	stillWanted: () -> boolean,
	tasks: { string }?, -- shown one by one in the last scene
}

local Film = {}
local playing: string? = nil
local shake = 0

function Film.ease(along: number): number
	return along * along * (3 - 2 * along)
end

-- How far through a part of a scene we are: 0 before from, 1 after to
function Film.span(along: number, from: number, to: number): number
	return math.clamp((along - from) / (to - from), 0, 1)
end

function Film.glide(from: Vector3, to: Vector3, at: Vector3, atEnd: Vector3?): (number) -> CFrame
	return function(along: number)
		local soft = Film.ease(along)
		return CFrame.lookAt(from:Lerp(to, soft), at:Lerp(atEnd or at, soft))
	end
end

function Film.block(name: string, size: Vector3, color: Color3, material: Enum.Material, folder: Folder, round: boolean?): BasePart
	local part = Glow.solid(name, size, color, folder, round == true)
	part.Material = material
	part.Anchored, part.CanCollide = true, false
	return part
end

-- A slow roll of the camera, for something heavy landing
function Film.jolt(strength: number)
	shake = strength
end

function Film.playing(name: string?): boolean
	return playing ~= nil and (name == nil or playing == name)
end

local function tween(item: Instance, seconds: number, goal: { [string]: any })
	TweenService:Create(item, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

local function rootOf(): BasePart?
	local character = Players.LocalPlayer.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	return if part and part:IsA("BasePart") then part else nil
end

-- Plays it, and returns once it's over or skipped: true if it was seen to the
-- end. Stops if stillWanted says no.
function Film.play(reel: Reel): boolean
	if playing then
		return false
	end
	playing, shake = reel.name, 0
	local seen = true
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local screen = Instance.new("ScreenGui")
	screen.Name = reel.name
	screen.IgnoreGuiInset, screen.ResetOnSpawn, screen.DisplayOrder = true, false, 6
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local shade = Ui.frame("Shade", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.1, 1.1), Vector2.new(0.5, 0.5), screen)
	shade.BackgroundColor3, shade.BackgroundTransparency, shade.ZIndex = rgb(6, 3, 5), 0, 2
	for _, top in { true, false } do -- black bars, like a film
		local bar = Ui.frame("Bar", UDim2.fromScale(0, if top then 0 else 0.87), UDim2.fromScale(1, 0.13), Vector2.zero, screen)
		bar.BackgroundColor3, bar.BackgroundTransparency, bar.ZIndex = rgb(6, 3, 5), 0, 3
	end
	local line = Ui.label("Line", UDim2.fromScale(0.12, 0.73), UDim2.fromScale(0.76, 0.12), 38, screen)
	line.TextScaled, line.TextWrapped, line.ZIndex, line.TextTransparency = true, true, 4, 1
	local most = Instance.new("UITextSizeConstraint")
	most.MaxTextSize = 42
	most.Parent = line
	local ink = Instance.new("UIStroke")
	ink.Thickness, ink.Color, ink.Transparency = 2.5, rgb(16, 6, 8), 1
	ink.Parent = line
	local title = Ui.label("Title", UDim2.fromScale(0.1, 0.15), UDim2.fromScale(0.8, 0.13), 60, screen)
	title.TextScaled, title.ZIndex, title.TextTransparency, title.TextColor3 = true, 4, 1, FLAME
	local list: { TextLabel } = {}
	for i, task_ in reel.tasks or {} do
		local row = Ui.label("Task" .. i, UDim2.fromScale(0.06, 0.2 + i * 0.09), UDim2.fromScale(0.5, 0.07), 26, screen)
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Text = `{i}.  {task_}`
		row.TextColor3, row.TextTransparency, row.TextStrokeTransparency, row.ZIndex = FLAME, 1, 1, 4
		list[i] = row
	end
	local skipped = false
	local skip = Ui.button("Skip" .. reel.name, UDim2.new(1, -14, 0, 14), UDim2.fromOffset(120, 44), Vector2.new(1, 0), Ui.Panel, screen)
	skip.Text, skip.ZIndex = "SKIP", 8
	skip.Activated:Connect(function()
		skipped = true
	end)
	local onward = false -- a press anywhere goes to the next scene
	local press = Instance.new("TextButton")
	press.Name, press.Size, press.Text = "Press", UDim2.fromScale(1, 1), ""
	press.BackgroundTransparency, press.ZIndex = 1, 7
	press.Activated:Connect(function()
		onward = true
	end)
	press.Parent = screen
	screen.Parent = gui
	local hud = gui:FindFirstChild("Hud")
	if hud and hud:IsA("ScreenGui") then
		hud.Enabled = false
	end
	local root = rootOf()
	if root then
		root.Anchored = true -- nobody wanders off while they can't see
	end
	Music.duck(true)

	local set = Instance.new("Folder")
	set.Name = reel.name .. "Set"
	set.Parent = Workspace
	local scene: Scene, step: Step?, began = reel.scenes[1], nil :: Step?, os.clock()
	local length = 1
	local filming = RunService.PreSimulation:Connect(function(elapsed)
		local along = math.min(1, (os.clock() - began) / length)
		if step then
			step(along, elapsed)
		end
		local camera = Workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Scriptable
			shake = math.max(0, shake - elapsed * 1.6)
			local jolt = shake * shake * 0.6 -- a slow roll, not a rattle
			camera.CFrame = scene.camera(along) * CFrame.Angles(math.sin(os.clock() * 13) * jolt * 0.03, 0, math.sin(os.clock() * 11) * jolt * 0.03)
		end
	end)
	local function wanted(): boolean
		return not skipped and reel.stillWanted()
	end
	local function hold(seconds: number): boolean
		local stop = os.clock() + seconds
		while os.clock() < stop do
			if not wanted() then
				return false
			elseif onward then
				break
			end
			task.wait(0.05)
		end
		return wanted()
	end

	for number, new in reel.scenes do
		step = nil
		set:ClearAllChildren()
		scene, length, began = new, new.seconds, os.clock()
		step = if new.build then new.build(set) else nil
		line.Text, title.Text = new.text, new.title or ""
		tween(shade, FADE, { BackgroundTransparency = 1 })
		tween(line, FADE, { TextTransparency = 0 })
		tween(title, FADE, { TextTransparency = 0 })
		tween(ink, FADE, { Transparency = 0.1 })
		Voice.say(reel.speaker, new.text)
		if number == #reel.scenes then
			for i, row in list do
				task.delay((i - 1) * new.seconds / 3 + 0.3, function()
					if row.Parent then
						tween(row, 0.4, { TextTransparency = 0, TextStrokeTransparency = 0.2 })
					end
				end)
			end
		end
		if not hold(new.seconds - FADE) then
			seen = false
			break
		end
		onward = false
		tween(shade, FADE, { BackgroundTransparency = 0 })
		tween(line, FADE, { TextTransparency = 1 })
		tween(title, FADE, { TextTransparency = 1 })
		tween(ink, FADE, { Transparency = 1 })
		if not hold(FADE) then
			seen = false
			break
		end
	end

	filming:Disconnect()
	step = nil
	set:Destroy()
	screen:Destroy()
	Voice.stop()
	Music.duck(false)
	if root then
		root.Anchored = false
	end
	if hud and hud:IsA("ScreenGui") then
		hud.Enabled = true
	end
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
	end
	playing = nil
	return seen
end

-- Has the lines read ahead of time
function Film.rehearse(scenes: { Scene }, speaker: string)
	for _, scene in scenes do
		Voice.prepare(speaker, scene.text)
	end
end

return Film
