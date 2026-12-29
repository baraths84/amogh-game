--!strict
-- Draws a disaster around you: what falls from the sky, the volcano, the tornado, and softer light.
-- Only parts near you, moved together, and fewer on a phone. Nothing flashes and nothing touches you.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Looks = require(Shared:WaitForChild("Looks"))
local Storms = require(Shared:WaitForChild("Storms"))
local Rig = require(script.Parent.Rig)

local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local REACH, HIGH = 60, 52 -- studs around you, and above you

-- What falls: how many, how fast, and which way the wind blows it
type Fall = { count: number, shape: string, size: Vector3, colors: { Color3 }, speed: number, wind: Vector3, material: string?, turns: boolean?, tail: boolean?, clear: number? }
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local FALLS: { [string]: Fall } = {
	soaked = { count = 170, shape = "Block", size = Vector3.new(0.24, 5, 0.24), colors = { rgb(150, 205, 255), rgb(110, 180, 250) }, speed = 95, wind = Vector3.new(8, 0, 0), clear = 0.25 },
	windy = { count = 40, shape = "Block", size = Vector3.new(1.3, 0.2, 0.9), colors = { rgb(120, 200, 90), rgb(226, 190, 90), rgb(240, 255, 246) }, speed = 9, wind = Vector3.new(60, 0, 14), turns = true },
	frozen = { count = 190, shape = "Block", size = Vector3.new(0.45, 0.45, 0.45), colors = { rgb(255, 255, 255), rgb(226, 242, 255) }, speed = 20, wind = Vector3.new(26, 0, 6), turns = true },
	lava = { count = 34, shape = "Ball", size = Vector3.new(2, 2, 2), colors = { rgb(255, 130, 30), rgb(255, 180, 50), rgb(90, 64, 62) }, speed = 42, wind = Vector3.new(12, 0, 0), material = "Neon" },
	cosmic = { count = 18, shape = "Ball", size = Vector3.new(3.2, 3.2, 3.2), colors = { rgb(150, 70, 240), rgb(236, 90, 220) }, speed = 75, wind = Vector3.new(48, 0, 20), material = "Neon", tail = true },
	sandy = { count = 150, shape = "Block", size = Vector3.new(1.6, 0.16, 0.16), colors = { rgb(236, 200, 128), rgb(214, 172, 104) }, speed = 8, wind = Vector3.new(78, 0, 10), clear = 0.2 },
	foggy = { count = 26, shape = "Ball", size = Vector3.new(26, 9, 26), colors = { rgb(236, 240, 248), rgb(216, 224, 238) }, speed = 0.4, wind = Vector3.new(5, 0, 2), clear = 0.86 },
	slimy = { count = 80, shape = "Ball", size = Vector3.new(0.8, 1.5, 0.8), colors = { rgb(112, 220, 60), rgb(150, 244, 90) }, speed = 50, wind = Vector3.new(3, 0, 0) },
	bubbly = { count = 60, shape = "Ball", size = Vector3.new(2, 2, 2), colors = { rgb(190, 240, 255), rgb(255, 214, 246), rgb(214, 255, 226) }, speed = -7, wind = Vector3.new(4, 0, 2), clear = 0.55 },
	sugary = { count = 90, shape = "Cylinder", size = Vector3.new(1.3, 0.7, 0.7), colors = { rgb(255, 92, 130), rgb(255, 214, 80), rgb(110, 210, 255), rgb(140, 230, 110), rgb(255, 255, 255) }, speed = 26, wind = Vector3.new(6, 0, 0), turns = true },
	blossom = { count = 130, shape = "Block", size = Vector3.new(0.9, 0.12, 0.7), colors = { rgb(255, 170, 204), rgb(255, 214, 230), rgb(255, 240, 246) }, speed = 9, wind = Vector3.new(22, 0, 8), turns = true },
	charged = { count = 130, shape = "Block", size = Vector3.new(0.24, 4.4, 0.24), colors = { rgb(255, 240, 120), rgb(150, 190, 240), rgb(150, 190, 240) }, speed = 85, wind = Vector3.new(16, 0, 0), clear = 0.25 },
	prisma = { count = 150, shape = "Block", size = Vector3.new(0.32, 4, 0.32), colors = { rgb(255, 92, 92), rgb(255, 166, 62), rgb(255, 230, 84), rgb(110, 224, 100), rgb(90, 176, 255), rgb(180, 120, 255) }, speed = 60, wind = Vector3.new(8, 0, 0), clear = 0.2 },
	golden = { count = 70, shape = "Cylinder", size = Vector3.new(0.3, 1.7, 1.7), colors = { rgb(255, 206, 60), rgb(255, 232, 130) }, speed = 30, wind = Vector3.new(4, 0, 0), turns = true },
	shadow = { count = 40, shape = "Ball", size = Vector3.new(2.4, 2.4, 2.4), colors = { rgb(60, 46, 92), rgb(86, 64, 128) }, speed = -5, wind = Vector3.new(5, 0, 3), clear = 0.45 },
	aurora = { count = 60, shape = "Ball", size = Vector3.new(0.4, 0.4, 0.4), colors = { rgb(140, 255, 214), rgb(190, 150, 255) }, speed = 4, wind = Vector3.new(4, 0, 2), material = "Neon", clear = 0.2 },
	ghostly = { count = 22, shape = "Ball", size = Vector3.new(2.6, 3.4, 2.6), colors = { rgb(244, 248, 255), rgb(222, 232, 250) }, speed = -2, wind = Vector3.new(12, 0, 5), clear = 0.4 },
	void = { count = 50, shape = "Block", size = Vector3.new(0.7, 0.7, 0.7), colors = { rgb(190, 90, 255), rgb(240, 200, 255), rgb(90, 60, 140) }, speed = -26, wind = Vector3.new(-14, 0, -14), material = "Neon", turns = true },
	huss = { count = 26, shape = "Cylinder", size = Vector3.new(5.4, 1.2, 1.2), colors = { rgb(214, 164, 104), rgb(168, 112, 62) }, speed = 34, wind = Vector3.zero, turns = true },
}

-- How grey the air gets
local GREY: { [string]: number } = { soaked = 0.42, windy = 0.34, frozen = 0.42, foggy = 0.4, charged = 0.36, shadow = 0.3, ghostly = 0.3 }

local StormView = {}
local roofs: { Vector3 } = {} -- the bases near the race have one
local folder: Folder? = nil
local steps: { (number, number) -> () } = {} -- each moves everything of one that's here
local tint: ColorCorrectionEffect

local function part(shape: string, size: Vector3, color: Color3, material: string?, clear: number?): BasePart
	local new = Instance.new("Part")
	new.Anchored, new.CanCollide, new.CanTouch, new.CanQuery, new.CastShadow = true, false, false, false, false
	if shape ~= "Block" then
		new.Shape = (Enum.PartType :: any)[shape]
	end
	new.Size, new.Color = size, color
	new.Material = (Enum.Material :: any)[material or "SmoothPlastic"]
	new.TopSurface, new.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	new.Transparency = clear or 0
	new.Parent = folder
	return new
end

-- many is how many disasters share the sky, so together they never draw more than one does
local function falling(rules: Fall, many: number): (number, number) -> ()
	local count = math.ceil(rules.count * (if phone then 0.45 else 1) / many)
	local random = Random.new(math.floor(os.clock() * 1000))
	local parts: { BasePart }, places: { CFrame } = {}, {}
	local spots: { Vector3 }, turns: { number } = {}, {}
	local way = (rules.wind - Vector3.new(0, rules.speed, 0)).Unit
	for i = 1, count do
		parts[i] = part(rules.shape, rules.size, rules.colors[1 + i % #rules.colors], rules.material, rules.clear)
		spots[i] = Vector3.new(random:NextNumber() * REACH * 2, random:NextNumber() * HIGH, random:NextNumber() * REACH * 2)
		turns[i] = random:NextNumber() * 6
	end
	if rules.tail then
		for i = 1, count do
			parts[count + i] = part("Cylinder", Vector3.new(13, 1.3, 1.3), rules.colors[1 + i % #rules.colors], rules.material, 0.55)
		end
	end
	return function(dt, time)
		local from = (Workspace.CurrentCamera :: Camera).CFrame.Position
		for i = 1, count do
			local at = spots[i] + rules.wind * dt - Vector3.new(0, rules.speed * dt, 0)
			local y = at.Y % HIGH
			-- Around you wherever you go: whatever leaves on one side comes in on the other
			spots[i] = Vector3.new(at.X, y, at.Z)
			local x = (at.X - from.X) % (REACH * 2) - REACH + from.X
			local z = (at.Z - from.Z) % (REACH * 2) - REACH + from.Z
			for _, roof in roofs do -- it stays dry inside
				if y < roof.Y and (x - roof.X) ^ 2 + (z - roof.Z) ^ 2 < 26 ^ 2 then
					y = -60
					break
				end
			end
			local place = CFrame.new(x, y, z)
			if rules.turns then
				place *= CFrame.Angles(time * 4 + turns[i], turns[i], time * 3 + turns[i])
			elseif rules.shape == "Block" then
				place *= CFrame.Angles(0, 0, math.atan2(rules.wind.X, rules.speed))
			end
			places[i] = place
			if rules.tail then
				local middle = place.Position - way * 7
				places[count + i] = CFrame.lookAt(middle, middle + way) * CFrame.Angles(0, math.pi / 2, 0)
			end
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Something big in the distance that keeps up with you
local function far(parts: { BasePart }, shape: (number) -> { CFrame }, x: number, ahead: number): (number, number) -> ()
	local z: number? = nil
	return function(_, time: number)
		local from = (Workspace.CurrentCamera :: Camera).CFrame.Position
		if not z or math.abs(z - (from.Z - ahead)) > 450 then
			z = from.Z - ahead
		end
		local places = shape(time)
		for i, place in places do
			places[i] = CFrame.new(x, 0, z :: number) * place
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local UP = CFrame.Angles(0, 0, math.pi / 2)
local FRONT = CFrame.Angles(0, math.pi / 2, 0) -- a round thing that faces you
local side = -1 -- the Husatron looks over the other hills if the volcano is on his
local BIG: { [string]: () -> (number, number) -> () } = {
	lava = function()
		local parts: { BasePart }, places: { CFrame } = {}, {}
		for i = 0, 7 do
			table.insert(parts, part("Cylinder", Vector3.new(24, 250 - i * 27, 250 - i * 27), if i % 2 == 0 then rgb(74, 58, 62) else rgb(88, 70, 72)))
			table.insert(places, CFrame.new(0, i * 23, 0) * UP)
		end
		table.insert(parts, part("Cylinder", Vector3.new(6, 54, 54), rgb(255, 140, 40), "Neon"))
		table.insert(places, CFrame.new(0, 175, 0) * UP)
		for i = 0, 2 do -- lava down the side you see
			for k = 0, 4 do
				local out = 32 + k * 15
				local turn = -0.5 + i * 0.5
				table.insert(parts, part("Ball", Vector3.new(24, 24, 24), if k % 2 == 0 then rgb(255, 130, 30) else rgb(255, 170, 50), "Neon"))
				table.insert(places, CFrame.new(math.cos(turn) * out, 164 - k * 25, math.sin(turn) * out + 6))
			end
		end
		for i = 1, 5 do -- smoke
			table.insert(parts, part("Ball", Vector3.new(1, 1, 1) * (34 + i * 9), rgb(120, 112, 118), nil, 0.25))
		end
		local still = #places
		return far(parts, function(time)
			local now = table.clone(places)
			for i = 1, 5 do
				now[still + i] = CFrame.new(math.sin(time * 0.4 + i) * 8 + i * 9, 190 + i * 24, 0)
			end
			return now
		end, -330, 260)
	end,
	windy = function()
		local parts: { BasePart } = {}
		for i = 0, 13 do
			local wide = 9 + i * i * 0.42 + i * 2
			parts[i + 1] = part("Cylinder", Vector3.new(9, wide, wide), if i % 2 == 0 then rgb(206, 220, 214) else rgb(180, 198, 194), nil, 0.2)
		end
		return far(parts, function(time)
			local now = {}
			for i = 0, 13 do
				now[i + 1] = CFrame.new(math.sin(time * 0.25) * 25 + math.sin(time * 3 - i * 0.5) * (2 + i * 0.7), 4 + i * 8, math.cos(time * 3 - i * 0.5) * (2 + i * 0.7) + math.cos(time * 0.2) * 60) * CFrame.Angles(0, 0, math.sin(time * 2 + i) * 0.08) * UP
			end
			return now
		end, -135, 150)
	end,
	-- The moon in front of the sun, with a soft edge of light
	shadow = function()
		local parts = { part("Cylinder", Vector3.new(4, 128, 128), rgb(255, 214, 140), "Neon", 0.45), part("Cylinder", Vector3.new(5, 108, 108), rgb(36, 28, 56)) }
		return far(parts, function()
			return { CFrame.new(0, 190, -4) * FRONT, CFrame.new(0, 190, 0) * FRONT }
		end, 120, 420)
	end,
	-- Slow curtains of light
	aurora = function()
		local parts: { BasePart } = {}
		for i = 0, 27 do
			parts[i + 1] = part("Block", Vector3.new(17, 62, 1), rgb(90, 250, 190):Lerp(rgb(170, 110, 255), (math.sin(i * 0.5) + 1) / 2), "Neon", 0.6)
		end
		return far(parts, function(time)
			local now = {}
			for i = 0, 27 do
				local band = i // 14
				now[i + 1] = CFrame.new((i % 14 - 6.5) * 16.5, 165 + band * 40 + math.sin(time * 0.3 + i * 0.5) * 12, band * -40 + math.sin(time * 0.24 + i * 0.7) * 16) * CFrame.Angles(0, math.cos(i * 0.7 + time * 0.24) * 0.5, 0)
			end
			return now
		end, 0, 380)
	end,
	-- A dark ball in the sky with a slow bright ring
	void = function()
		local parts: { BasePart } = { part("Ball", Vector3.new(84, 84, 84), rgb(12, 6, 24)) }
		for i = 1, 30 do
			parts[i + 1] = part("Block", Vector3.new(26, 3, 9), if i % 3 == 0 then rgb(255, 190, 250) else rgb(180, 84, 255), "Neon", 0.15)
		end
		return far(parts, function(time)
			local now = { CFrame.new(0, 190, 0) }
			for i = 1, 30 do
				local a, out = i * math.pi / 15 + time * 0.3, 74 + i % 3 * 12
				now[i + 1] = CFrame.new(0, 190, 0) * CFrame.Angles(0.35, 0, 0.25) * CFrame.new(math.cos(a) * out, 0, math.sin(a) * out) * CFrame.Angles(0, math.pi / 2 - a, 0)
			end
			return now
		end, 60, 380)
	end,
	huss = function()
		local where = side
		local rig = Rig.new(Looks.get("husatron"), folder :: Folder, 17) -- looks down at everyone from behind the hills
		local z: number? = nil
		return function(_: number, time: number)
			local from = (Workspace.CurrentCamera :: Camera).CFrame.Position
			local now: number = z or 1e9
			if math.abs(now - (from.Z - 260)) > 450 then
				now = from.Z - 260
				z = now
			end
			local at = Vector3.new(210 * where, -14, now)
			Rig.pose(rig, CFrame.lookAt(at, Vector3.new(0, -14, at.Z + 200)), Rig.idle(time * 0.4))
		end
	end,
}

local function findRoofs()
	table.clear(roofs)
	local bases = Workspace:FindFirstChild("Bases")
	for _, base in if bases then bases:GetChildren() else {} do
		local roof = base:FindFirstChild("Roof") :: BasePart?
		if roof then
			table.insert(roofs, roof.Position)
		end
	end
end

local function show(ids: { string })
	table.clear(steps)
	if folder then
		folder:Destroy()
		folder = nil
	end
	-- The light is in between that of all of them
	local red, green, blue, grey = 0, 0, 0, 0
	for _, id in ids do
		local color = Storms.ById[id].tint
		red, green, blue, grey = red + color.R, green + color.G, blue + color.B, grey + (GREY[id] or 0)
	end
	local many = #ids
	TweenService:Create(tint, TweenInfo.new(3), if many > 0
		then { TintColor = Color3.new(red / many, green / many, blue / many), Saturation = -grey / many }
		else { TintColor = Color3.new(1, 1, 1), Saturation = 0 }):Play()
	if many == 0 then
		return
	end
	findRoofs()
	local new = Instance.new("Folder")
	new.Name = "Storm"
	new.Parent = Workspace
	folder = new
	side = if table.find(ids, "lava") then 1 else -1
	for _, id in ids do
		table.insert(steps, falling(FALLS[id], many))
		if BIG[id] then
			table.insert(steps, BIG[id]())
		end
	end
end

local function real(): { string }
	local ids = {}
	for _, one in Storms.read(Workspace:GetAttribute("Storms")) do
		table.insert(ids, one.storm.id)
	end
	return ids
end

-- A few seconds of one, only on this screen
function StormView.mini(id: string, seconds: number)
	if #real() > 0 then
		return -- there's a real one
	end
	show({ id })
	task.delay(seconds, function()
		show(real())
	end)
end

function StormView.start()
	tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "StormTint"
	tint.Parent = Lighting
	local shown = ""
	local function look()
		local ids = real()
		local words = table.concat(ids, " ")
		if words ~= shown then -- one that only starts over looks the same
			shown = words
			show(ids)
		end
	end
	Workspace:GetAttributeChangedSignal("Storms"):Connect(look)
	look()
	local waited = 0
	RunService.PreRender:Connect(function(dt)
		waited += dt
		if #steps > 0 and (not phone or waited >= 1 / 32) then -- half as often on a phone
			for _, step in steps do
				step(math.min(waited, 0.1), os.clock())
			end
			waited = 0
		elseif #steps == 0 then
			waited = 0
		end
	end)
end

return StormView
