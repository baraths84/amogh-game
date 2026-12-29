--!strict
-- Draws the aura sparks: lightning that jumps off you, a burst along the ground every few
-- seconds, and glowing pieces that fly around you. For everyone nearby, with less of it on
-- phones. Every flash is small and fades softly, and only a few come in a second.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Auras = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Auras"))
local AuraStyles = require(script.Parent.AuraStyles)
local Panels = require(script.Parent.Panels)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local VoltView = require(script.Parent.VoltView)
local Hud = require(script.Parent.Hud)

local FAR = 140 -- studs from the camera
local FEET = 2.9 -- how far the middle of a character is above the ground
local STEPS = 5 -- pieces in one bolt
local RING = 10 -- pieces in the ring on the ground
local LASTS = 0.3 -- seconds one bolt is there
local BURST = 3.6 -- seconds from one burst to the next

type Bolt = { parts: { BasePart }, points: { Vector3 }, age: number, wait: number }
type Glow = {
	id: string, aura: Auras.Aura, folder: Model, extras: { Instance }, sparks: ParticleEmitter?,
	bolts: { Bolt }, shards: { BasePart }, ring: { BasePart }, burst: number, parts: { BasePart }, frames: { CFrame },
	own: AuraStyles.Draw?, -- draws what only this one has
}

local AuraView = {}
local glows: { [Model]: Glow } = {}
local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local AWAY = CFrame.new(0, -500, 0)

local function piece(parent: Instance, size: Vector3, color: Color3): BasePart
	local new = Instance.new("Part")
	new.Name = "Glow"
	new.Anchored = true
	new.CanCollide, new.CanTouch, new.CanQuery, new.CastShadow = false, false, false, false
	new.Material = Enum.Material.Neon
	new.Color, new.Size, new.CFrame = color, size, AWAY
	new.Parent = parent
	return new
end

local function emitter(root: BasePart, aura: Auras.Aura, flames: boolean): ParticleEmitter
	local new = Instance.new("ParticleEmitter")
	new.Name = "AuraSparks"
	new.LightEmission, new.LightInfluence = 1, 0
	new.ZOffset = -1 -- behind them, so you still see who it is
	if flames then
		new.Texture = "rbxasset://textures/particles/fire_main.dds"
		new.Color = ColorSequence.new(aura.main, aura.dark)
		new.Size = NumberSequence.new(3.4, 0.6)
		new.Transparency = NumberSequence.new(0.45, 1)
		new.Lifetime = NumberRange.new(0.5, 0.9)
		new.Speed = NumberRange.new(5, 9)
		new.Rate = if phone then 8 else 22
	else
		new.Color = ColorSequence.new(aura.light, aura.main)
		new.Size = NumberSequence.new(0.55, 0)
		new.Lifetime = NumberRange.new(0.4, 0.8)
		new.Speed = NumberRange.new(4, 10)
		new.SpreadAngle = Vector2.new(180, 180)
		new.Rate = if phone then 5 else 14
	end
	new.EmissionDirection = Enum.NormalId.Top
	new.Parent = root
	return new
end

local function remove(character: Model)
	local glow = glows[character]
	if glow then
		glows[character] = nil
		glow.folder:Destroy()
		for _, one in glow.extras do
			one:Destroy()
		end
	end
end

local function add(character: Model, root: BasePart, id: string): Glow
	local aura = Auras.ById[id]
	local folder = Instance.new("Model")
	folder.Name = "Aura"
	local glow: Glow = { id = id, aura = aura, folder = folder, extras = {}, sparks = nil, bolts = {}, shards = {}, ring = {}, burst = 0, parts = {}, frames = {} }
	local function keep(part: BasePart): BasePart
		table.insert(glow.parts, part)
		table.insert(glow.frames, AWAY)
		return part
	end
	for i = 1, if phone then math.ceil(aura.bolts / 2) else aura.bolts do
		local bolt: Bolt = { parts = {}, points = {}, age = LASTS, wait = i * 0.35 }
		for _ = 1, STEPS do
			table.insert(bolt.parts, keep(piece(folder, Vector3.new(0.2, 0.2, 1), aura.light:Lerp(aura.main, 0.35))))
		end
		table.insert(glow.bolts, bolt)
	end
	for i = 1, aura.shards do
		table.insert(glow.shards, keep(piece(folder, Vector3.new(0.34, 1.05, 0.34), if i % 2 == 0 then aura.dark else aura.main)))
	end
	for _ = 1, RING do
		table.insert(glow.ring, keep(piece(folder, Vector3.new(1, 0.12, 0.3), aura.main)))
	end
	if aura.style then
		glow.own = AuraStyles.List[aura.style](aura, phone, function(size, color, neon, shape)
			local new = keep(piece(folder, size, color))
			if not neon then
				new.Material = Enum.Material.SmoothPlastic
			end
			if shape then
				(new :: Part).Shape = shape
			end
			return new
		end)
	end
	glow.sparks = emitter(root, aura, false)
	table.insert(glow.extras, glow.sparks :: Instance)
	if aura.flames then
		local feet = Instance.new("Attachment")
		feet.Name = "AuraFeet"
		feet.Position = Vector3.new(0, -2.4, 0)
		feet.Parent = root
		local flames = emitter(root, aura, true)
		flames.Parent = feet
		table.insert(glow.extras, feet)
	end
	if not phone then
		local light = Instance.new("PointLight")
		light.Name = "AuraLight"
		light.Color, light.Range, light.Brightness, light.Shadows = aura.main, 11, 1.2, false
		light.Parent = root
		table.insert(glow.extras, light)
	end
	folder.Parent = Workspace
	glows[character] = glow
	return glow
end

local random = Random.new()

-- A crooked line from somewhere on the body outwards. Its places are as seen from the body,
-- so it runs along with them.
local function strike(bolt: Bolt, wide: number)
	local angle = random:NextNumber(0, math.pi * 2)
	local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local from = out * 1.3 + Vector3.new(0, random:NextNumber(-1.6, 2), 0)
	local to = out * random:NextNumber(3.6, 5.2) * wide + Vector3.new(0, if random:NextNumber() < 0.4 then -FEET else random:NextNumber(-1, 5), 0)
	local side = Vector3.new(-out.Z, 0, out.X)
	table.clear(bolt.points)
	for i = 0, STEPS do
		local share = i / STEPS
		local off = if i == 0 or i == STEPS then 0 else 1
		bolt.points[i + 1] = from:Lerp(to, share) + side * random:NextNumber(-0.8, 0.8) * off + Vector3.new(0, random:NextNumber(-0.6, 0.6) * off, 0)
	end
	bolt.age = 0
end

local function draw(glow: Glow, root: CFrame, time: number, dt: number)
	local at = root.Position
	local n = 0
	local function put(frame: CFrame)
		n += 1
		glow.frames[n] = frame
	end
	glow.burst += dt
	local bang = glow.burst >= BURST
	if bang then
		glow.burst = 0
		if glow.sparks then
			glow.sparks:Emit(if phone then 6 else 16)
		end
	end
	for _, bolt in glow.bolts do
		bolt.age += dt
		bolt.wait -= dt
		if bolt.wait <= 0 or bang then
			bolt.wait = random:NextNumber(0.7, 1.5)
			strike(bolt, if bang then 1.35 else 1)
		end
		local there = bolt.age < LASTS
		local share = math.clamp(bolt.age / LASTS, 0, 1)
		for i, part in bolt.parts do
			if there then
				local a, b = at + bolt.points[i], at + bolt.points[i + 1]
				local thick = 0.26 * (1 - share * 0.6) * (1.15 - i * 0.12)
				part.Size = Vector3.new(thick, thick, (b - a).Magnitude + thick * 0.6)
				part.Transparency = share * share
				put(CFrame.lookAt((a + b) / 2, b))
			else
				put(AWAY)
			end
		end
	end
	for i in glow.shards do
		local turn = time * 1.9 + i * math.pi * 2 / #glow.shards
		local wave = math.sin(time * 2.3 + i * 1.9)
		put(CFrame.new(at + Vector3.new(math.cos(turn) * (2.9 + wave * 0.3), 0.3 + wave * 1.3, math.sin(turn) * (2.9 + wave * 0.3))) * CFrame.Angles(0.35, -turn, 0.5 + time))
	end
	-- The ring turns close to the feet, and shoots outwards when there's a burst
	local shot = math.clamp(glow.burst / 0.55, 0, 1)
	local far = if shot < 1 then 1.8 + 5.4 * (1 - (1 - shot) ^ 2) else 1.8
	local clear = if shot < 1 then 0.1 + shot * 0.9 else 1 - math.clamp((glow.burst - 0.55) / 0.8, 0, 1) * 0.65
	for i, part in glow.ring do
		local turn = time * 1.1 + i * math.pi * 2 / RING
		part.Size = Vector3.new(far * 0.4, 0.12, 0.26)
		part.Transparency = clear
		put(CFrame.new(at + Vector3.new(math.cos(turn) * far, -FEET + 0.18, math.sin(turn) * far)) * CFrame.Angles(0, math.pi / 2 - turn, 0))
	end
	if glow.own then
		glow.own(put, root, time, math.max(0, 1 - glow.burst / 0.9))
	end
	Workspace:BulkMoveTo(glow.parts, glow.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function AuraView.start()
	local worn: string? = nil
	-- A spark they never had before is thrown to them first, and only shows once it's in them
	local had: { [string]: boolean }? = nil
	local coming: string? = nil
	State.watch(function(state)
		if not had then
			had = table.clone(state.auras)
		end
	end)
	local function get(id: string)
		if had then
			had[id] = true
		end
		coming = id
		if Panels.opened() == "Auras" then
			Panels.close() -- to see it
		end
		local aura = Auras.ById[id]
		VoltView.toss(aura, function()
			if coming == id then
				coming = nil
			end
			if not Players.LocalPlayer:GetAttribute("Racing") then
				Hud.toast(`{aura.name} is yours! {aura.times}x speed`, "big")
			end
		end)
	end
	RunService.PreRender:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		local time = os.clock()
		local seen: { [Model]: boolean } = {}
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local id = character and character:GetAttribute("Aura")
			local mine = player == Players.LocalPlayer
			local owned = had
			if mine and owned and root and type(id) == "string" and Auras.ById[id] and not owned[id] then
				get(id)
			end
			if mine and coming ~= nil and coming == id then
				id = nil
			end
			if character and root and type(id) == "string" and Auras.ById[id] and camera and (mine or (root.Position - camera.CFrame.Position).Magnitude < FAR) then
				local glow = glows[character]
				if glow and glow.id ~= id then
					remove(character)
					glow = nil :: any
				end
				if not glow then
					glow = add(character, root, id)
					if mine and worn ~= nil and worn ~= id then -- a new one comes with a bang
						glow.burst = BURST
						Sounds.play("Boost", 0.9, 0.8)
					end
				end
				draw(glow, root.CFrame, time, math.min(dt, 0.1))
				seen[character] = true
			end
			if mine and character then
				worn = if type(id) == "string" then id else ""
			end
		end
		for character in glows do
			if not seen[character] then
				remove(character)
			end
		end
	end)
end

return AuraView
