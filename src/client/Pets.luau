--!strict
-- Draws the spirit pets, all of them our own animals: the ones following players, and the ones you haven't
-- found yet, waiting at their spots.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local List = require(Shared:WaitForChild("Pets"))
local Skills = require(Shared:WaitForChild("Skills"))
local Animals = require(script.Parent.Animals)
local Costumes = require(script.Parent.Costumes)
local Fur = require(script.Parent.Fur)
local Glow = require(script.Parent.Glow)

local VIEW_DISTANCE = 130
local GROWTH = { 1, 1.12, 1.25, 1.4 } -- how big a pet is at each stage
local INK, WHITE = Color3.fromRGB(30, 26, 48), Color3.new(1, 1, 1)
local ROSE = Color3.fromRGB(255, 160, 160)
local SHADOW = Color3.fromRGB(26, 24, 40)
local rgb, v, tilt = Color3.fromRGB, Vector3.new, CFrame.Angles

local player = Players.LocalPlayer
type Body = Fur.Body
local add, HEAD = Fur.add, Fur.Head
local Pets = {}
local following: { [Player]: { [string]: Body } } = {}
-- Where each of them walks: beside you, then your other side, then behind
local SPOTS = { CFrame.new(2.8, 1.3, 2.4), CFrame.new(-2.8, 1.3, 2.4), CFrame.new(0, 1.3, 4.6) }
local waiting: { [string]: Body } = {}

-- What a pet gains at levels 5, 10 and 20: a gem, circling lights, then a crown
local function grown(body: Body, stage: number)
	local accent = body.pet.accent
	if stage >= 2 then
		add(body, v(0.24, 0.32, 0.14), accent:Lerp(WHITE, 0.25), HEAD * CFrame.new(0, 0.4, -0.58) * tilt(0.5, 0, 0), 0, true)
	end
	if stage >= 3 then
		for i = 1, 3 do
			local angle = i / 3 * math.pi * 2
			add(body, v(0.24, 0.24, 0.24), accent:Lerp(WHITE, 0.3), CFrame.new(math.cos(angle) * 1.5, 0, math.sin(angle) * 1.5), 0, true)
			body.pieces[#body.pieces].orbit = true
		end
	end
	if stage >= 4 then
		local gold = rgb(255, 208, 84)
		for i = 1, 6 do
			local around = HEAD * CFrame.new(0, 0.72, 0) * tilt(0, i / 6 * math.pi * 2, 0)
			add(body, v(0.34, 0.14, 0.1), gold, around * CFrame.new(0, 0, -0.32))
			add(body, v(0.13, 0.4, 0.1), gold, around * CFrame.new(0, 0.18, -0.32))
			add(body, v(0.12, 0.12, 0.12), accent, around * CFrame.new(0, 0.4, -0.32), 0, true)
		end
	end
	local size = GROWTH[stage]
	for _, piece in body.pieces do
		piece.part.Size *= size
		piece.offset = piece.offset - piece.offset.Position * (1 - size)
	end
	for _, eye in body.eyes do
		eye.size *= size
	end
end

-- Radiant pets are paler, and little stars of every color drift around them.
local function shine(body: Body)
	for _, piece in body.pieces do
		if piece.part.Material ~= Enum.Material.Neon and piece.part.Color ~= INK then
			piece.part.Color = piece.part.Color:Lerp(rgb(255, 250, 226), 0.3)
		end
	end
	for i = 1, 8 do
		local angle = i / 8 * math.pi * 2
		local tint = Color3.fromHSV(i / 8, 0.4, 1)
		add(body, v(0.15, 0.4, 0.15), tint, CFrame.new(math.cos(angle) * 1.7, math.sin(i * 2.4) * 0.7, math.sin(angle) * 1.7) * tilt(0, -angle, math.pi / 4), 0, true)
		body.pieces[#body.pieces].orbit = true
	end
end

local function build(pet: List.Pet, stage: number, at: Vector3, near: boolean, radiant: boolean): Body
	local folder = Instance.new("Folder")
	folder.Name = "Pet_" .. pet.id
	local body: Body = { folder = folder, pet = pet, stage = stage, radiant = radiant, pieces = {}, eyes = {}, at = at, yaw = 0, seed = math.random() * 6, hopAt = -10, gains = 0, pace = 0 }
	local coat = Animals[pet.base or pet.id]
	local dark = pet.side == "Shadow"
	local color = pet.color
	-- Body, sitting up
	local main = add(body, v(1.06, 1.3, 1.02), color, CFrame.new(0, -0.18, 0.02) * tilt(0.3, 0, 0))
	add(body, v(1.16, 0.96, 1.1), color, CFrame.new(0, -0.5, 0.36))
	add(body, v(0.7, 0.96, 0.4), coat.belly, CFrame.new(0, -0.3, -0.36) * tilt(0.15, 0, 0))
	for _, side in { -1, 1 } do
		if not coat.bird then
			add(body, v(0.36, 0.98, 0.38), color, CFrame.new(side * 0.25, -0.62, -0.42)).Name = "Leg"
			body.pieces[#body.pieces].swing = side
			add(body, v(0.38, 0.28, 0.46), coat.paws, CFrame.new(side * 0.25, -1.06, -0.5)).Name = "Paw"
			body.pieces[#body.pieces].swing = side
			add(body, v(0.52, 0.74, 0.8), color, CFrame.new(side * 0.44, -0.66, 0.3))
			body.pieces[#body.pieces].swing = -side
		else
			add(body, v(0.14, 0.5, 0.14), coat.paws, CFrame.new(side * 0.25, -0.92, 0.04))
		end
		add(body, v(0.36, 0.26, 0.56), coat.paws, CFrame.new(side * (if coat.bird then 0.25 else 0.48), -1.06, if coat.bird then -0.1 else 0.04))
		body.pieces[#body.pieces].swing = -side
	end
	-- A big head with a soft face
	add(body, v(1.56, 1.34, 1.32), color, HEAD)
	add(body, v(1.28, 0.7, 0.72), coat.belly, HEAD * CFrame.new(0, -0.3, -0.36))
	if not coat.bird then
		add(body, v(0.62, 0.42, 0.5), coat.belly, HEAD * CFrame.new(0, -0.24, -0.58))
		add(body, v(0.17, 0.12, 0.1), INK, HEAD * CFrame.new(0, -0.12, -0.83))
		add(body, v(0.16, 0.04, 0.06), INK, HEAD * CFrame.new(0, -0.32, -0.81))
	end
	for _, side in { -1, 1 } do
		add(body, v(0.42, 0.34, 0.4), color:Lerp(coat.belly, 0.4), HEAD * CFrame.new(side * 0.62, -0.24, -0.14) * tilt(0, 0, side * -0.4))
		local socket = HEAD * CFrame.new(side * 0.4, 0.04, -0.535) * tilt(0, side * -0.42, if dark then side * 0.3 else 0)
		local function eye(size: Vector3, tint: Color3, x: number, y: number, z: number, neon: boolean?)
			local part = add(body, size, tint, socket * CFrame.new(x, y, z), 0, neon)
			table.insert(body.eyes, { part = part, size = size })
		end
		eye(if dark then v(0.36, 0.34, 0.14) else v(0.34, 0.5, 0.14), INK, 0, 0, 0)
		eye(if dark then v(0.29, 0.25, 0.12) else v(0.27, 0.32, 0.12), coat.eyes, 0, if dark then -0.01 else -0.07, -0.035, dark)
		eye(if dark then v(0.07, 0.24, 0.08) else v(0.13, 0.2, 0.09), INK, 0, if dark then 0 else -0.04, -0.075)
		eye(v(0.1, 0.13, 0.06), WHITE, 0.06, 0.1, -0.09)
		if dark then -- a heavy, angry brow
			add(body, v(0.46, 0.14, 0.2), color:Lerp(INK, 0.4), socket * CFrame.new(0, 0.2, -0.02))
		else
			add(body, v(0.22, 0.12, 0.08), ROSE, HEAD * CFrame.new(side * 0.55, -0.22, -0.5) * tilt(0, side * -0.6, 0))
			add(body, v(0.2, 0.06, 0.08), coat.belly, HEAD * CFrame.new(side * 0.32, 0.42, -0.52))
		end
	end
	coat.extras(body, color, pet.accent)
	local dress = pet.costume and Costumes[pet.costume]
	if dress then
		dress(body, pet.accent)
	end
	if radiant then
		shine(body)
	end
	grown(body, stage)
	if near then
		if dark then
			Glow.mist(main, pet.accent:Lerp(INK, 0.35), 3 + stage * 2, 1.5)
		else
			Glow.motes(main, pet.color:Lerp(WHITE, 0.5), stage * 4)
		end
	end
	folder.Parent = Workspace
	return body
end

local function place(body: Body, at: Vector3, yaw: number, parts: { BasePart }, places: { CFrame })
	local now = os.clock() + body.seed
	local hop = math.clamp((os.clock() - body.hopAt) / 0.5, 0, 1)
	local lift = math.sin(now * 2.4) * 0.18 + math.sin(hop * math.pi) * 1.3 + math.abs(math.sin(now * 7)) * 0.35 * body.pace
	local base = CFrame.new(at + Vector3.new(0, lift, 0))
		* tilt(0, yaw + (if hop < 1 then hop * math.pi * 2 else 0), 0)
		* tilt(math.sin(now * 1.7) * 0.04 - body.pace * 0.18, 0, math.sin(now * 1.3) * 0.05)
	for i, piece in body.pieces do
		table.insert(parts, piece.part)
		local spot = base * piece.offset
		if piece.orbit then
			spot = base * tilt(0, now * 1.6, 0) * piece.offset * CFrame.new(0, math.sin(now * 2 + i) * 0.3, 0)
		elseif piece.wiggle ~= 0 then
			spot *= tilt(0, 0, math.sin(now * 4 + i) * piece.wiggle)
		elseif piece.swing ~= 0 then
			spot = base * CFrame.new(0, 0, math.sin(now * 14) * piece.swing * 0.28 * body.pace) * piece.offset
		end
		table.insert(places, spot)
	end
	local shut = now % 3.4 < 0.13
	for _, eye in body.eyes do
		eye.part.Size = if shut then Vector3.new(eye.size.X, 0.05, eye.size.Z) else eye.size
	end
end

-- One to move around yourself, for the films
function Pets.puppet(pet: List.Pet, stage: number, folder: Instance): (at: Vector3, yaw: number) -> ()
	local body = build(pet, stage, Vector3.zero, true, false)
	body.folder.Parent = folder
	return function(at, yaw)
		local parts: { BasePart }, places: { CFrame } = {}, {}
		place(body, at, yaw, parts, places)
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local wild: Body? = nil
local function update(elapsed: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local parts: { BasePart }, places: { CFrame } = {}, {}
	for _, who in Players:GetPlayers() do
		local root = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
		local bodies = following[who] or {}
		following[who] = bodies
		local near = root ~= nil
			and root:IsA("BasePart")
			and who:GetAttribute("Station") == nil -- out of the way of the workout screen
			and (camera.CFrame.Position - root.Position).Magnitude < VIEW_DISTANCE
		local levels = `,{who:GetAttribute("PetXp") :: string? or ""},`
		local shining = `,{who:GetAttribute("Radiant") :: string? or ""},`
		local out = if near then List.out(who:GetAttribute("Pet") :: string? or "") else {}
		local wanted: { [string]: boolean } = {}
		local gains = math.floor(who:GetAttribute("Aura") :: number? or 0) + (who:GetAttribute("Knockouts") :: number? or 0)
		for slot, pet in out do
			if not root or not root:IsA("BasePart") then
				break
			end
			wanted[pet.id] = true
			local xp = tonumber((string.match(levels, `,{pet.id}=(%d+)`))) or 0
			local stage = List.stage((List.level(xp)))
			local radiant = string.find(shining, `,{pet.id},`, 1, true) ~= nil
			local body: Body? = bodies[pet.id]
			local goal = (root.CFrame * SPOTS[slot]).Position
			local at = goal
			if body and (body.stage ~= stage or body.radiant ~= radiant) then
				at = body.at
				if stage > body.stage or radiant then
					Glow.sparks(body.at, body.pet.accent, 40, 22) -- grown up
				end
				body.folder:Destroy()
				body = nil
			end
			local mine = body or build(pet, stage, at, who == player, radiant)
			bodies[pet.id] = mine
			if (mine.at - goal).Magnitude > 40 then
				mine.at = goal
			end
			local step = (goal - mine.at) * math.min(1, elapsed * (5.6 - slot * 0.6))
			mine.at += step
			mine.pace += (math.clamp(step.Magnitude / math.max(elapsed, 0.001) / 12, 0, 1) - mine.pace) * math.min(1, elapsed * 8)
			-- It looks where it's going, or the way you face.
			local look = if step.Magnitude > elapsed * 3 then step else root.CFrame.LookVector
			local turn = (math.atan2(-look.X, -look.Z) - mine.yaw + math.pi) % (2 * math.pi) - math.pi
			mine.yaw += turn * math.min(1, elapsed * 7)
			if gains > mine.gains and os.clock() - mine.hopAt > 3 then
				mine.hopAt = os.clock() + slot * 0.12 -- a happy little spin, one after the other
			end
			mine.gains = gains
			place(mine, mine.at, mine.yaw, parts, places)
		end
		for id, body in bodies do
			if not wanted[id] then
				body.folder:Destroy()
				bodies[id] = nil :: any
			end
		end
	end
	local id, spot = string.match(Workspace:GetAttribute("Wild") :: string? or "", "^(.-),(%d+)$")
	local loose = if id and player:GetAttribute("WildCaught") ~= Workspace:GetAttribute("Wild") then List.find(id) else nil
	if wild and wild.pet ~= loose then
		Glow.sparks(wild.at, wild.pet.accent, 24, 18)
		wild.folder:Destroy()
		wild = nil
	end
	if loose and spot then
		-- It hovers in small circles, and glows so you can spot it.
		local turn = os.clock() * 0.7
		local at = Skills.wildSpot(tonumber(spot) or 1) + Vector3.new(math.cos(turn) * 2.5, 0.6, math.sin(turn) * 2.5)
		local mine = wild or build(loose, 2, at, true, false)
		if not wild then
			Glow.motes(mine.pieces[1].part, loose.accent, 14)
			wild = mine
		end
		mine.at = at
		mine.pace = 0.5
		place(mine, at, math.atan2(math.sin(turn), -math.cos(turn)), parts, places)
	end
	local owned = "," .. (player:GetAttribute("Owned") :: string? or "") .. ","
	for _, pet in List.List do
		local at = pet.at
		local body = waiting[pet.id]
		local wanted = at ~= nil
			and player:GetAttribute("Loaded") == true
			and not string.find(owned, "," .. List.key(pet) .. ",", 1, true)
			and (camera.CFrame.Position - at).Magnitude < VIEW_DISTANCE
		if body and not wanted then
			Glow.sparks(body.at, pet.color, 24, 18)
			body.folder:Destroy()
			waiting[pet.id] = nil
		elseif wanted and at then
			local mine = body or build(pet, 1, at, true, false)
			waiting[pet.id] = mine
			local toward = camera.CFrame.Position - at
			place(mine, at, math.atan2(-toward.X, -toward.Z), parts, places)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- A picture of a pet, for the menus. A hidden one is only a dark shape.
function Pets.picture(pet: List.Pet, stage: number, view: ViewportFrame, radiant: boolean?, hidden: boolean?)
	view:ClearAllChildren()
	local body = build(pet, stage, Vector3.zero, false, radiant == true)
	for _, piece in body.pieces do
		piece.part.CFrame = piece.offset
		if hidden then
			piece.part.Color = SHADOW
			piece.part.Material = Enum.Material.SmoothPlastic
		end
	end
	body.folder.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(Vector3.new(-2.4, 1.1, -6.2) * GROWTH[stage], Vector3.new(0, 0.18, 0) * GROWTH[stage])
	camera.Parent = view
	view.CurrentCamera = camera
end

function Pets.start()
	RunService.PreSimulation:Connect(update)
	Players.PlayerRemoving:Connect(function(who)
		for _, body in following[who] or {} do
			body.folder:Destroy()
		end
		following[who] = nil
	end)
end

return Pets
