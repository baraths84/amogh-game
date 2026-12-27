--!strict
-- The living world: water runs, leaves sway and birds circle.
-- It's quiet, it only happens near you, and settings can turn its sounds off.
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Glow = require(script.Parent.Glow)
local Sounds = require(script.Parent.Sounds)

local PHONE = UserInputService.TouchEnabled
local WATER_NEAR = 170
local LEAVES_NEAR = if PHONE then 45 else 85
local MOST_LEAVES = if PHONE then 70 else 220
local STEP = 1 / 30
local FOAM = Color3.fromRGB(236, 250, 255)
local AWAY = CFrame.new(0, -420, 0)

type Water = { at: Vector3, strips: { BasePart }, place: (index: number, now: number) -> CFrame }
type Leaf = { part: BasePart, home: CFrame, sway: number, offset: number }

local Nature = {}
local folder: Folder
local group: SoundGroup
local waters: { Water } = {}
local leaves: { Leaf } = {}
local moving: { Leaf } = {}
local birds: { { parts: { BasePart }, flock: number, place: number } } = {}
local rustle: BasePart
local rustleSound: Sound

local function piece(name: string, size: Vector3, color: Color3, clear: number): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Transparency = clear
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.CFrame = AWAY
	part.Parent = folder
	return part
end

-- A sound that loops where it is, softer the farther you are. low and high shape
-- the sounds that come with Roblox into water, wind and fire.
local function loop(name: string, at: Vector3, volume: number, speed: number, reach: number, low: number, high: number): (BasePart, Sound)
	local source = piece("SoundSource", Vector3.new(1, 1, 1), FOAM, 1)
	source.CFrame = CFrame.new(at)
	local sound = Sounds.new(name, volume, source)
	sound.SoundGroup = group
	sound.Looped = true
	sound.PlaybackSpeed = speed * (0.95 + math.random() * 0.1)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 7
	sound.RollOffMaxDistance = reach
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain, tone.MidGain, tone.HighGain = low, 0, high
	tone.Parent = sound
	sound:Play()
	return source, sound
end

local function strips(count: number, size: Vector3): { BasePart }
	local list = {}
	for i = 1, count do
		list[i] = piece("Foam", size * (0.75 + (i * 37 % 10) / 20), FOAM, 0.35 + (i % 3) * 0.12)
	end
	return list
end

-- A waterfall: foam slides down both faces.
local function fall(sheet: BasePart)
	local size = sheet.Size
	local alongX = size.X > size.Z
	local wide, deep = math.max(size.X, size.Z), math.min(size.X, size.Z)
	local count = math.clamp(math.floor(size.Y / 5), 5, 14)
	local tall = math.min(6, size.Y * 0.2)
	table.insert(waters, {
		at = sheet.Position + Vector3.new(0, size.Y / 2, 0),
		strips = strips(count, if alongX then Vector3.new(0.28, tall, 0.08) else Vector3.new(0.08, tall, 0.28)),
		place = function(i: number, now: number): CFrame
			local down = (now * (0.34 + (i % 4) * 0.05) + i * 0.381) % 1
			local side = ((i * 0.618) % 1 - 0.5) * (wide - 0.8)
			local face = (if i % 2 == 0 then 1 else -1) * (deep / 2 + 0.05)
			return sheet.CFrame * CFrame.new(if alongX then side else face, (0.5 - down) * (size.Y - tall), if alongX then face else side)
		end,
	})
end

-- A stream: foam runs along it, toward the waterfall it feeds.
local function run(stream: BasePart, toward: Vector3)
	local size = stream.Size
	local way = if stream.CFrame.LookVector:Dot(toward - stream.Position) > 0 then -1 else 1
	table.insert(waters, {
		at = stream.Position,
		strips = strips(9, Vector3.new(0.22, 0.06, 2.4)),
		place = function(i: number, now: number): CFrame
			local along = (now * (0.13 + (i % 3) * 0.03) + i * 0.27) % 1
			local side = ((i * 0.618) % 1 - 0.5) * (size.X - 1) + math.sin(now * 1.3 + i) * 0.2
			return stream.CFrame * CFrame.new(side, size.Y / 2 + 0.05, (along - 0.5) * (size.Z - 2.4) * way)
		end,
	})
end

-- A pond: foam circles slowly, and rings spread now and then.
local function swirl(pond: BasePart)
	local radius, top = pond.Size.Y / 2, pond.Position.Y + pond.Size.X / 2 + 0.05
	table.insert(waters, {
		at = pond.Position,
		strips = strips(math.clamp(math.floor(radius), 5, 16), Vector3.new(0.18, 0.05, 1.9)),
		place = function(i: number, now: number): CFrame
			local out = radius * (0.3 + 0.62 * ((i * 0.618) % 1))
			local angle = i * 2.4 + now * 1.5 / math.max(3, out)
			return CFrame.new(pond.Position.X + math.sin(angle) * out, top, pond.Position.Z + math.cos(angle) * out)
				* CFrame.Angles(0, angle + math.pi / 2, 0)
		end,
	})
	task.spawn(function()
		while pond.Parent do
			task.wait(2.5 + math.random() * 3)
			local camera = Workspace.CurrentCamera
			if camera and (camera.CFrame.Position - pond.Position).Magnitude < 90 then
				local angle, out = math.random() * 6.28, math.random() * radius * 0.6
				Glow.ripple(Vector3.new(pond.Position.X + math.sin(angle) * out, top, pond.Position.Z + math.cos(angle) * out), FOAM, 2.6, 1.6, nil, 0.7)
			end
		end
	end)
end

local function wake()
	local sheets: { BasePart }, streams: { BasePart } = {}, {}
	local lastSound: Vector3? = nil
	for _, part in Workspace:WaitForChild("Map"):GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		local name = part.Name
		if name == "Sheet" then
			table.insert(sheets, part)
			fall(part)
			local top = part.Position + Vector3.new(0, part.Size.Y / 2, 0)
			-- Several sheets side by side share one sound.
			if not lastSound or (lastSound - top).Magnitude > 25 then
				lastSound = top
				loop("action_swim", top, 0.5, 0.62, 80, 4, -4)
			end
		elseif name == "Stream" then
			table.insert(streams, part)
		elseif name == "Pond" or name == "Pool" then
			swirl(part)
			loop("action_swim", part.Position, 0.28, 0.8, 24 + part.Size.Y, -6, 0)
		elseif name == "LavaLake" then
			loop("action_swim", part.Position, 0.6, 0.28, 110, 10, -30)
		elseif string.sub(name, 1, 6) == "Leaves" or name == "Firefly" or name == "PaperStreamer" then
			table.insert(leaves, {
				part = part,
				home = part.CFrame,
				sway = if name == "Firefly" then 1.6 elseif name == "PaperStreamer" then 0.18 else math.clamp(part.Size.X * 0.03, 0.08, 0.4),
				offset = part.Position.X * 0.07 + part.Position.Z * 0.05 + part.Position.Y * 0.02,
			})
		end
	end
	for _, stream in streams do
		local nearest, best = stream.Position, math.huge
		for _, sheet in sheets do
			local gap = (sheet.Position - stream.Position) * Vector3.new(1, 0, 1)
			if gap.Magnitude < best then
				nearest, best = sheet.Position, gap.Magnitude
			end
		end
		run(stream, Vector3.new(nearest.X, stream.Position.Y, nearest.Z))
	end
end

-- Wind on Gale Isle, and thunder a long way off over Storm Isle
local function weather()
	local zones = Workspace:WaitForChild("Map"):WaitForChild("Zones")
	local gale, storm = zones:FindFirstChild("GuardianWind"), zones:FindFirstChild("GuardianStorm")
	if gale and gale:IsA("BasePart") then
		loop("action_falling", gale.Position, 0.35, 0.8, 130, -6, -10)
	end
	if storm and storm:IsA("BasePart") then
		local _, thunder = loop("action_falling", storm.Position, 0, 0.24, 200, 10, -40)
		task.spawn(function()
			while true do
				task.wait(9 + math.random() * 14)
				for i = 0, 20 do -- it rolls in and fades
					thunder.Volume = math.sin(i / 20 * math.pi) * 0.9
					task.wait(0.12)
				end
			end
		end)
	end
end

local function hatch()
	for flock = 1, 2 do
		for place = 1, if PHONE then 3 else 5 do
			local color = if flock == 1 then Color3.fromRGB(250, 244, 238) else Color3.fromRGB(70, 62, 92)
			local body = piece("Bird", Vector3.new(0.45, 0.4, 1.7), color, 0)
			table.insert(birds, {
				parts = { body, piece("Wing", Vector3.new(1.9, 0.09, 0.8), color, 0), piece("Wing", Vector3.new(1.9, 0.09, 0.8), color, 0) },
				flock = flock,
				place = place,
			})
		end
	end
end

-- Which leaves are close enough to bother moving
local function look(eye: Vector3)
	moving = {}
	local nearest, best = nil :: Vector3?, 60
	for _, leaf in leaves do
		local away = (leaf.home.Position - eye).Magnitude
		if not Glow.soft and away < LEAVES_NEAR + leaf.part.Size.X and #moving < MOST_LEAVES then
			table.insert(moving, leaf)
		end
		if away < best and leaf.sway < 0.5 then
			nearest, best = leaf.home.Position, away
		end
	end
	if nearest then
		rustle.CFrame = CFrame.new(nearest)
	end
end

local function update(eye: Vector3)
	local now = os.clock()
	local parts: { BasePart }, places: { CFrame } = {}, {}
	local function put(part: BasePart, place: CFrame)
		table.insert(parts, part)
		table.insert(places, place)
	end
	for _, water in waters do
		if (water.at - eye).Magnitude < WATER_NEAR then
			for i, strip in water.strips do
				put(strip, water.place(i, now))
			end
		end
	end
	-- Gusts come and go, and the leaves are louder in them.
	local gust = 0.6 + 0.4 * math.sin(now * 0.31) * math.sin(now * 0.17 + 1)
	rustleSound.Volume = 0.05 + 0.16 * gust
	for _, leaf in moving do
		local t = now * 1.1 + leaf.offset
		local push = Vector3.new(math.sin(t), math.sin(t * 1.7) * 0.35, math.cos(t * 0.8) * 0.6) * (leaf.sway * gust)
		put(leaf.part, leaf.home + push)
	end
	for _, bird in birds do
		local way = if bird.flock == 1 then 1 else -1
		local radius = 120 + bird.flock * 40 + (bird.place % 2) * 6
		local angle = way * now * 0.07 + bird.flock * 2 - way * (bird.place // 2) * 0.055
		local height = 58 + bird.flock * 14 + math.sin(now * 0.5 + bird.place) * 2
		local at = Vector3.new(math.cos(angle) * radius, height, math.sin(angle) * radius)
		local ahead = Vector3.new(-math.sin(angle), 0, math.cos(angle)) * way
		local base = CFrame.lookAt(at, at + ahead) * CFrame.Angles(0, 0, -way * 0.2)
		-- They flap for a while, then glide.
		local flap = if math.sin(now * 0.6 + bird.place * 1.3) > -0.2 then math.sin(now * 9 + bird.place) * 0.6 else 0.12
		put(bird.parts[1], base)
		put(bird.parts[2], base * CFrame.Angles(0, 0, flap) * CFrame.new(1.05, 0, 0))
		put(bird.parts[3], base * CFrame.Angles(0, 0, -flap) * CFrame.new(-1.05, 0, 0))
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Turns its sounds on or off, and says which
function Nature.toggle(): boolean
	group.Volume = if group.Volume > 0 then 0 else 1
	return group.Volume > 0
end

function Nature.start()
	folder = Instance.new("Folder")
	folder.Name = "Nature"
	folder.Parent = Workspace
	group = Instance.new("SoundGroup")
	group.Name = "Nature"
	group.Volume = 1
	group.Parent = SoundService
	rustle, rustleSound = loop("action_falling", Vector3.new(0, 10, 0), 0.1, 1.7, 60, -30, 4)
	wake()
	weather()
	hatch()
	local nextLook, nextStep = 0, 0
	RunService.PreSimulation:Connect(function()
		local camera = Workspace.CurrentCamera
		local now = os.clock()
		if not camera or now < nextStep then
			return
		end
		nextStep = now + STEP
		local eye = camera.CFrame.Position
		if now >= nextLook then
			nextLook = now + 0.5
			look(eye)
		end
		update(eye)
	end)
end

return Nature
