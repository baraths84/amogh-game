--!strict
-- The film when you first go down to the Under: how half the world fell, who went
-- after it, what was waiting, and what you're here to do. Everything in it is
-- built for the moment on your own screen, and gone again afterwards.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Deep = require(Shared:WaitForChild("Deep"))
local Wilds = require(Shared:WaitForChild("Wilds"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local Faces = require(script.Parent.Faces)
local Glow = require(script.Parent.Glow)
local Music = require(script.Parent.Music)
local People = require(script.Parent.People)
local Sounds = require(script.Parent.Sounds)
local Terrors = require(script.Parent.Terrors)
local Ui = require(script.Parent.Ui)
local Voice = require(script.Parent.Voice)

local rgb = Color3.fromRGB
local FLAME, SMOKE = rgb(255, 206, 140), rgb(52, 40, 42)
local HEART = Worlds.Heart
local X = HEART.X
local STAGE = Vector3.new(X, 560, 0) -- far above the water, where the closing gate is filmed
local FADE = 0.55

-- A scene gets a folder to build in, and is told how far along it is, from 0 to 1
type Step = (along: number, elapsed: number) -> ()
type Scene = {
	text: string,
	seconds: number,
	camera: (along: number) -> CFrame,
	build: (folder: Folder) -> Step?,
}

local Descent = {}
local playing = false
local shake = 0

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(X + x, y, z)
end

local function ease(along: number): number
	return along * along * (3 - 2 * along)
end

-- How far through a part of a scene we are: 0 before from, 1 after to
local function span(along: number, from: number, to: number): number
	return math.clamp((along - from) / (to - from), 0, 1)
end

local function glide(from: Vector3, to: Vector3, at: Vector3, atEnd: Vector3?): (number) -> CFrame
	return function(along: number)
		local soft = ease(along)
		return CFrame.lookAt(from:Lerp(to, soft), at:Lerp(atEnd or at, soft))
	end
end

local function block(name: string, size: Vector3, color: Color3, material: Enum.Material, folder: Folder, round: boolean?): BasePart
	local part = Glow.solid(name, size, color, folder, round == true)
	part.Material = material
	part.Anchored, part.CanCollide = true, false
	return part
end

-- A piece of the islands above, with a house and a tree still on it. at says
-- where the whole thing is.
local function island(folder: Folder): (at: CFrame) -> ()
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	local function add(name: string, size: Vector3, color: Color3, material: Enum.Material, offset: CFrame, round: boolean?)
		table.insert(parts, block(name, size, color, material, folder, round))
		table.insert(offsets, offset)
	end
	for i = 0, 6 do
		local angle = i * 0.9
		local out = if i == 0 then 0 else 9
		add("Rock", Vector3.new(17, 13 + i % 3 * 5, 16), rgb(112, 98, 92), Enum.Material.Rock, CFrame.new(math.cos(angle) * out, -9 - i % 3 * 2, math.sin(angle) * out) * CFrame.Angles(0.1 * i, i, 0.08 * i))
	end
	add("Turf", Vector3.new(29, 3, 29), rgb(92, 114, 56), Enum.Material.Grass, CFrame.new(0, -1.2, 0))
	add("Turf", Vector3.new(27, 3, 27), rgb(92, 114, 56), Enum.Material.Grass, CFrame.new(0, -1.1, 0) * CFrame.Angles(0, math.pi / 4, 0))
	add("House", Vector3.new(9, 6, 8), rgb(196, 182, 164), Enum.Material.Plaster, CFrame.new(-4, 3.2, 2))
	for side = -1, 1, 2 do
		add("Roof", Vector3.new(11, 0.7, 6), rgb(150, 58, 48), Enum.Material.ClayRoofTiles, CFrame.new(-4, 7.7, 2 + side * 2.3) * CFrame.Angles(side * 0.65, 0, 0))
	end
	add("Window", Vector3.new(1.8, 1.8, 0.2), FLAME, Enum.Material.Neon, CFrame.new(-2, 3.6, 6.1))
	add("Trunk", Vector3.new(1.3, 8, 1.3), rgb(98, 72, 56), Enum.Material.Wood, CFrame.new(7, 4, -3) * CFrame.Angles(0, 0, -0.1))
	for i = 0, 3 do
		add("Leaves", Vector3.new(6, 4.4, 6), rgb(214, 140, 160), Enum.Material.LeafyGrass, CFrame.new(7.6 + math.cos(i * 1.6) * 2.4, 8.8 + i % 2 * 1.6, -3 + math.sin(i * 1.6) * 2.4), true)
	end
	return function(at)
		local places: { CFrame } = {}
		for i, offset in offsets do
			places[i] = at * offset
		end
		People.move(parts, places)
	end
end

local function pose(who: People.Person, base: CFrame, how: People.Pose)
	local parts: { BasePart }, places: { CFrame } = {}, {}
	People.place(who, base, how, parts, places)
	People.move(parts, places)
end

local function actor(id: string, folder: Folder, dark: boolean?): People.Person
	local look = table.clone(Faces[id])
	if dark then
		local ink = rgb(14, 10, 14)
		look.skin, look.hair, look.top, look.trim, look.legs, look.shoes = ink, ink, ink, ink, ink, ink
	end
	local who = People.build("Actor", look)
	who.folder.Parent = folder
	return who
end

local function beastly(kind: string, folder: Folder): (at: CFrame, time: number, anger: number, pace: number) -> ()
	local of = Wilds.Kinds[kind]
	local pieces = Terrors.build(of, folder)
	local state = Terrors.state(2)
	return function(at, time, anger, pace)
		state.time, state.anger, state.pace = time, anger, pace
		local parts: { BasePart }, places: { CFrame } = {}, {}
		Terrors.place(pieces, of.size, state, at, parts, places)
		People.move(parts, places)
	end
end

local thud: () -> ()
local gong: () -> ()

local SCENES: { Scene } = {
	{
		text = "Under every sky, there is a place the sun never found.",
		seconds = 4.6,
		camera = glide(v(70, 150, 230), v(26, 34, 168), v(0, 60, 0), v(0, 22, 0)),
		build = function(folder)
			local bits: { { part: BasePart, at: Vector3, spin: number } } = {}
			for i = 1, 16 do -- crumbs of the world above, still coming down
				local size = 1 + i % 4 * 1.1
				local part = block("Crumb", Vector3.new(size, size * 0.8, size * 1.2), SMOKE, Enum.Material.Rock, folder)
				bits[i] = { part = part, at = v(-20 + i * 37 % 100, 150 + i * 53 % 90, 90 + i * 29 % 90), spin = i }
			end
			return function(along: number)
				for _, bit in bits do
					bit.part.CFrame = CFrame.new(bit.at - Vector3.new(0, along * 130, 0)) * CFrame.Angles(along * 3 + bit.spin, bit.spin, along * 2)
				end
			end
		end,
	},
	{
		text = "When the Hush broke the world, half of it came down here.",
		seconds = 5.4,
		camera = function(along)
			local fall = span(along, 0, 0.72) ^ 1.8
			local eye = v(16, 9, 236):Lerp(v(22, 12, 244), ease(along))
			return CFrame.lookAt(eye, v(-34, 8 + 150 * (1 - fall), 168))
		end,
		build = function(folder)
			local place = island(folder)
			local small = island(folder)
			local landed = false
			return function(along: number)
				local fall = span(along, 0, 0.72) ^ 1.8
				local sink = span(along, 0.72, 1)
				place(CFrame.new(v(-34, 160 - 156 * fall - sink * 5, 168)) * CFrame.Angles(0.2 + fall * 0.35, 0.4, -fall * 0.3 - sink * 0.12))
				small(CFrame.new(v(-150, 230 - 150 * along, 90)) * CFrame.Angles(along, 1, 0.4))
				if along > 0.72 and not landed then
					landed = true
					shake = 1
					thud()
					for i = 1, 3 do
						Glow.ripple(v(-34, -1.4, 168), rgb(190, 120, 100), 26 + i * 18, 1 + i * 0.4, nil, 0.55)
					end
					Glow.sparks(v(-34, 3, 176), rgb(220, 150, 120), 40, 34)
				end
			end
		end,
	},
	{
		text = "A few brave friends jumped in after it.",
		seconds = 4.6,
		camera = function(along)
			local soft = ease(along)
			return CFrame.lookAt(STAGE + Vector3.new(9 - soft * 14, -7 + soft * 4, 15), STAGE + Vector3.new(0, 1, 0))
		end,
		build = function(folder)
			local jumpers: { People.Person } = {}
			for i, id in { "kairo", "suri", "mira", "oren", "taro", "ines" } do
				jumpers[i] = actor(id, folder)
			end
			local wind: { BasePart } = {}
			for i = 1, 26 do
				wind[i] = block("Wind", Vector3.new(0.05, 5 + i % 4 * 2, 0.05), if i % 3 == 0 then FLAME else rgb(200, 150, 140), Enum.Material.Neon, folder)
				wind[i].Transparency = 0.55
			end
			local time = 0
			return function(_: number, elapsed: number)
				time += elapsed
				for i, who in jumpers do
					local how = People.idle(i)
					local flap = math.sin(time * 9 + i * 2) * 0.12
					how.leftArm, how.rightArm = 2.1 + flap, 2.2 - flap
					how.spread, how.step, how.lean = 0.9, 0.3, 0
					how.leftKnee, how.rightKnee = 0.9 + flap, 0.6 - flap
					how.leftLeg, how.rightLeg = -0.3, -0.1
					local angle = i / 6 * math.pi * 2
					local at = STAGE + Vector3.new(math.cos(angle) * 6.4, math.sin(time * 1.6 + i) * 0.7 + (i % 3 - 1) * 1.7, math.sin(angle) * 4.4)
					pose(who, CFrame.new(at) * CFrame.Angles(0, angle * 0.5, 0) * CFrame.Angles(-1.05, 0, math.sin(time + i) * 0.12), how)
				end
				for i, line in wind do
					local rise = (time * 46 + i * 17) % 60 - 30
					line.CFrame = CFrame.new(STAGE + Vector3.new(math.cos(i * 2.4) * (8 + i % 5 * 3), rise, math.sin(i * 2.4) * (8 + i % 5 * 3) - 5))
				end
			end
		end,
	},
	{
		text = "They lit four lanterns, so the lost could find their way.",
		seconds = 5.2,
		camera = glide(v(-126, 8, 70), v(-120, 17, 78), v(-96, 8, 42), v(30, 10, -30)),
		build = function(folder)
			local flames: { { ball: BasePart, light: PointLight, at: number } } = {}
			for i, place in Worlds.Lanterns do
				local ball = block("Flame", Vector3.new(2.6, 3.2, 2.6), FLAME, Enum.Material.Neon, folder, true)
				ball.CFrame = CFrame.new(place + Vector3.new(0, 7, 0))
				ball.Transparency = 1
				local light = Instance.new("PointLight")
				light.Color, light.Range, light.Brightness = FLAME, 50, 0
				light.Parent = ball
				flames[i] = { ball = ball, light = light, at = 0.14 + i * 0.13 }
			end
			local keeper = actor("mira", folder)
			local time = 0
			return function(along: number, elapsed: number)
				time += elapsed
				for i, flame in flames do
					local lit = span(along, flame.at, flame.at + 0.1)
					if lit > 0 and flame.ball.Transparency >= 1 then
						Glow.ripple(Worlds.Lanterns[i] + Vector3.new(0, 7, 0), FLAME, 16, 1.2, nil, 0.4)
						Glow.sparks(Worlds.Lanterns[i] + Vector3.new(0, 7, 0), FLAME, 24, 14)
					end
					flame.ball.Transparency = 1 - lit * 0.9
					flame.light.Brightness = lit * 1.6
				end
				local how = People.idle(0)
				how.rightArm, how.rightElbow = 2.5 - span(along, 0.3, 0.45) * 2, 0.3
				how.nod = -0.2
				local at = Worlds.Lanterns[1] + Vector3.new(-5, 0, 4)
				pose(keeper, CFrame.lookAt(at, Vector3.new(X - 98, at.Y, 44)), how)
			end
		end,
	},
	{
		text = "But the Hush had fallen too. And it was hungry.",
		seconds = 5,
		camera = glide(v(3, 5, 34), v(-2, 9, 25), v(0, 14, -40), v(0, 40, -90)),
		build = function(folder)
			local of = Wilds.Kinds.toll
			local giant = table.clone(of)
			giant.size = 13
			local pieces = Terrors.build(giant, folder)
			local state = Terrors.state(1)
			local roared = false
			return function(along: number, elapsed: number)
				state.time += elapsed * 0.55
				state.anger = ease(span(along, 0.55, 0.85))
				local rise = ease(span(along, 0.05, 0.6))
				local parts: { BasePart }, places: { CFrame } = {}, {}
				Terrors.place(pieces, giant.size, state, CFrame.new(v(0, -46 + rise * 62, -112)) * CFrame.Angles(-0.2 * state.anger, math.pi, 0), parts, places)
				People.move(parts, places)
				if along > 0.6 and not roared then
					roared = true
					shake = 0.8
					gong()
				end
			end
		end,
	},
	{
		text = "One of them shut the last gate. From the inside.",
		seconds = 5.6,
		camera = glide(STAGE + Vector3.new(0, 5, 34), STAGE + Vector3.new(0, 4, 21), STAGE + Vector3.new(0, 8, 0), STAGE + Vector3.new(0, 4.5, 0)),
		build = function(folder)
			local floor = block("Floor", Vector3.new(120, 1, 120), rgb(30, 24, 26), Enum.Material.Slate, folder)
			floor.CFrame = CFrame.new(STAGE - Vector3.new(0, 0.5, 0))
			local glow = block("Beyond", Vector3.new(30, 34, 1), rgb(255, 170, 96), Enum.Material.Neon, folder)
			glow.CFrame = CFrame.new(STAGE + Vector3.new(0, 15, -14))
			local doors: { BasePart } = {}
			for i, side in { -1, 1 } do
				local wall = block("Wall", Vector3.new(70, 80, 5), rgb(34, 26, 28), Enum.Material.Slate, folder)
				wall.CFrame = CFrame.new(STAGE + Vector3.new(side * 45, 30, -5))
				doors[i] = block("Door", Vector3.new(10.2, 26, 1.8), rgb(58, 44, 40), Enum.Material.CorrodedMetal, folder)
			end
			local lintel = block("Lintel", Vector3.new(26, 40, 5), rgb(34, 26, 28), Enum.Material.Slate, folder)
			lintel.CFrame = CFrame.new(STAGE + Vector3.new(0, 45, -5))
			local lamp = Instance.new("PointLight")
			lamp.Color, lamp.Range = rgb(255, 170, 96), 46
			lamp.Parent = glow
			local who = actor("suri", folder, true)
			local stride, shut = 0, false
			return function(along: number, elapsed: number)
				local walk = span(along, 0, 0.42)
				local close = ease(span(along, 0.46, 0.9))
				stride += elapsed * 7
				local at = STAGE + Vector3.new(0, 0, 7 - walk * 14)
				local how = if walk < 1 then People.stride(stride, 7, 1, 0) else People.idle(0)
				local back = ease(span(along, 0.42, 0.52)) -- one look back at you
				if walk >= 1 then
					how.nod = 0.12
				end
				pose(who, CFrame.new(at) * CFrame.Angles(0, back * math.pi, 0), how)
				for i, side in { -1, 1 } do
					doors[i].CFrame = CFrame.new(STAGE + Vector3.new(side * (15.4 - close * 10.3), 13, -4))
				end
				lamp.Brightness = 2.4 * (1 - close)
				if close >= 0.99 and not shut then
					shut = true
					shake = 0.7
					thud()
				end
			end
		end,
	},
	{
		text = "A hundred years went by. Down here, things grew teeth.",
		seconds = 5,
		camera = function(along)
			return CFrame.lookAt(v(13, 5.5, 100), v(-8 + 10 * ease(along), 4, 74))
		end,
		build = function(folder)
			local crawl = beastly("strider", folder)
			local crawl2 = beastly("strider", folder)
			local bite = beastly("gnaw", folder)
			local time, growled = 0, false
			return function(along: number, elapsed: number)
				time += elapsed
				local far = span(along, 0, 0.75)
				crawl(CFrame.new(v(-34 + far * 44, 2.8, 66)) * CFrame.Angles(0, -math.pi / 2, 0), time, 0, 1)
				crawl2(CFrame.new(v(28 - far * 40, 2.8, 52)) * CFrame.Angles(0, math.pi / 2, 0), time + 1, 0, 1)
				-- It comes up right in front, looks at you, and lunges.
				local up, lunge = ease(span(along, 0.42, 0.66)), span(along, 0.8, 0.96) ^ 2
				local from = v(5, -5 + up * 9.4, 84)
				local at = from:Lerp(v(12.2, 4.9, 97.6), lunge)
				bite(CFrame.lookAt(at, v(13, at.Y, 100)), time, ease(span(along, 0.64, 0.84)), lunge)
				if along > 0.64 and not growled then
					growled = true
					gong()
				end
			end
		end,
	},
	{
		text = "Free the four who stayed. Light the lanterns. Open the last gate.",
		seconds = 7.5,
		camera = function(along)
			-- Out from the arrival gate: to a tall light, a lantern, then the gate itself
			local stops = {
				{ from = v(-6, 14, 142), at = v(-152, 24, 58) },
				{ from = v(-60, 13, 74), at = v(-98, 8, 44) },
				{ from = v(0, 10, 42), at = v(0, 15, -32) },
			}
			local third = math.min(3, 1 + along * 3 // 1)
			local now, nextStop = stops[third], stops[math.min(3, third + 1)]
			local soft = ease(span(along * 3 - (third - 1), 0.62, 1))
			return CFrame.lookAt(now.from:Lerp(nextStop.from, soft), now.at:Lerp(nextStop.at, soft))
		end,
		build = function(folder)
			for _, echo in Deep.Echoes do
				local beam = block("TallLight", Vector3.new(160, 2.4, 2.4), echo.color, Enum.Material.Neon, folder);
				(beam :: Part).Shape = Enum.PartType.Cylinder
				beam.Transparency = 0.6
				beam.CFrame = CFrame.new(echo.at + Vector3.new(0, 80, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			end
			return nil
		end,
	},
}
local TASKS = { "FREE THE FOUR ECHOES", "LIGHT THE FOUR LANTERNS", "FACE WHAT'S AT THE LAST GATE" }

function Descent.playing(): boolean
	return playing
end

local function tween(item: Instance, seconds: number, goal: { [string]: any })
	TweenService:Create(item, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

local function rootOf(): BasePart?
	local character = Players.LocalPlayer.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	return if part and part:IsA("BasePart") then part else nil
end

-- Plays it, and returns once it's over or skipped. Stops if stillWanted says no.
function Descent.play(stillWanted: () -> boolean)
	if playing then
		return
	end
	playing = true
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	thud, gong = Sounds.phonk("Thud", gui), Sounds.phonk("Deep", gui, 0.8)
	local screen = Instance.new("ScreenGui")
	screen.Name = "Descent"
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
	local list: { TextLabel } = {}
	for i, task_ in TASKS do
		local row = Ui.label("Task" .. i, UDim2.fromScale(0.06, 0.2 + i * 0.09), UDim2.fromScale(0.5, 0.07), 26, screen)
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Text = `{i}.  {task_}`
		row.TextColor3, row.TextTransparency, row.TextStrokeTransparency, row.ZIndex = FLAME, 1, 1, 4
		list[i] = row
	end
	local skipped = false
	local skip = Ui.button("SkipDescent", UDim2.new(1, -14, 0, 14), UDim2.fromOffset(120, 44), Vector2.new(1, 0), Ui.Panel, screen)
	skip.Text, skip.ZIndex = "SKIP", 8
	skip.Activated:Connect(function()
		skipped = true
	end)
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
	set.Name = "DescentSet"
	set.Parent = Workspace
	local scene: Scene, step: Step?, began = SCENES[1], nil :: Step?, os.clock()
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
		return not skipped and stillWanted()
	end
	local function hold(seconds: number): boolean
		local stop = os.clock() + seconds
		while os.clock() < stop do
			if not wanted() then
				return false
			end
			task.wait(0.05)
		end
		return wanted()
	end

	for number, new in SCENES do
		step = nil
		set:ClearAllChildren()
		scene, length, began = new, new.seconds, os.clock()
		step = new.build(set)
		line.Text = new.text
		tween(shade, FADE, { BackgroundTransparency = 1 })
		tween(line, FADE, { TextTransparency = 0 })
		tween(ink, FADE, { Transparency = 0.1 })
		Voice.say("Story", new.text)
		if number == #SCENES then
			for i, row in list do
				task.delay((i - 1) * new.seconds / 3 + 0.3, function()
					if row.Parent then
						tween(row, 0.4, { TextTransparency = 0, TextStrokeTransparency = 0.2 })
					end
				end)
			end
		end
		if not hold(new.seconds - FADE) then
			break
		end
		tween(shade, FADE, { BackgroundTransparency = 0 })
		tween(line, FADE, { TextTransparency = 1 })
		tween(ink, FADE, { Transparency = 1 })
		if not hold(FADE) then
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
	playing = false
end

-- Has the first lines read ahead of time, before you jump in
function Descent.rehearse()
	for _, scene in SCENES do
		Voice.prepare("Story", scene.text)
	end
end

return Descent
