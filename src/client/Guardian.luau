--!strict
-- Draws the island bosses, giants of rock and bone who share one skeleton: asleep
-- in the lair, awake and fighting, and where each attack is about to land.
-- Bosses.luau has their colors, and FEATURES below makes each one its own beast.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Bosses = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Bosses"))
local Glow = require(script.Parent.Glow)
local Sounds = require(script.Parent.Sounds)

local rgb = Color3.fromRGB
local SOOT, DANGER = rgb(20, 16, 22), rgb(255, 60, 44)
local who = Bosses.List[1] -- the boss in the lair, and its colors
local STONE, DARK, BONE, AWAKE = who.rock, who.dark, who.bone, who.color
local VIEW_DISTANCE = 330
local HIP = 9.4
local FLOOR = 0.62

-- Angles for each bone. Positive swings an arm or leg forward.
type Pose = {
	drop: number, lean: number, twist: number, nod: number,
	leftArm: number, rightArm: number, spread: number, elbow: number,
	leftLeg: number, rightLeg: number, leftKnee: number, rightKnee: number,
}
type Piece = { part: BasePart, bone: string, offset: CFrame }

local SLEEP: Pose = {
	drop = 5.2, lean = -0.5, twist = 0, nod = -0.55,
	leftArm = 0.75, rightArm = 0.75, spread = 0.12, elbow = 0.7,
	leftLeg = 1.5, rightLeg = 1.5, leftKnee = -1.35, rightKnee = -1.35,
}

local map = Workspace:WaitForChild("Map")
local zones = map:WaitForChild("Zones")
local center = Vector3.zero -- where the boss lives

local Guardian = {}
local folder: Folder? = nil
local pieces: { Piece } = {}
local lights: { BasePart } = {}
local pose = table.clone(SLEEP)
local yaw = -math.pi / 2 -- facing the bridge
local action, actionAt, actionSeconds = "", 0, 1
local lit = false
local lastHealth = 1
local hitAt = 0
local jaw, roarUntil, shakeUntil = 0, 0, 0
local heartLight: PointLight? = nil
local fumes: { ParticleEmitter } = {} -- only while it's awake
local thud: () -> ()

-- kind is light for burning cracks, round for smooth shapes, or nothing for rock.
local function add(bone: string, size: Vector3, offset: CFrame, color: Color3, kind: string?): BasePart
	local part: BasePart = Glow.solid("Boss", size, color, folder :: Folder, kind ~= nil and string.find(kind, "round") ~= nil)
	if kind and string.find(kind, "light") then
		part.Material = Enum.Material.Neon
		table.insert(lights, part)
	else
		part.Material = if color == BONE then Enum.Material.Limestone elseif kind then Enum.Material.Basalt else Enum.Material.Slate
		part.CastShadow = true
	end
	table.insert(pieces, { part = part, bone = bone, offset = offset })
	return part
end

-- A curved spike. It gets thinner toward the end, and each piece bends by curl.
local function spike(bone: string, base: CFrame, long: number, thick: number, curl: CFrame, color: Color3, tip: Color3, count: number)
	local at = base
	for i = 1, count do
		local length = long / count
		local wide = thick * (1 - (i - 1) / count * 0.85)
		add(bone, Vector3.new(wide, length * 1.5, wide), at * CFrame.new(0, length * 0.5, 0), if i > count * 0.6 then tip else color, "round")
		at = at * CFrame.new(0, length, 0) * curl
	end
end

local function wing(side: number, bone: string, root: CFrame, feathers: number, long: number, color: Color3, tip: Color3)
	for i = 1, feathers do
		local rise = 1.15 - i * 0.28
		local length = long * (1.05 - i * 0.07)
		local at = root * CFrame.Angles(0, side * -0.5, side * rise)
		add(bone, Vector3.new(length, 2.1, 0.5), at * CFrame.new(side * length * 0.5, 0, i * 0.12), color, "round")
		add(bone, Vector3.new(length * 0.34, 1.5, 0.56), at * CFrame.new(side * length * 0.86, 0, i * 0.12), tip, "round")
	end
end

-- What each boss has that the others don't
local FEATURES: { [string]: () -> () } = {
	Stone = function()
		for _, side in { -1, 1 } do -- great curling horns
			spike("head", CFrame.new(side * 1.7, 3.1, 0) * CFrame.Angles(0, 0, side * -1.25), 7.4, 1.6, CFrame.Angles(-0.08, 0, side * 0.36), DARK, BONE, 6)
			spike("head", CFrame.new(side * 2, 1, 0.2) * CFrame.Angles(-0.5, 0, side * -1.9), 2.6, 0.8, CFrame.Angles(-0.2, 0, side * 0.5), DARK, BONE, 3)
		end
	end,
	Fire = function()
		for i = -3, 3 do -- a crown of flames, and fangs like sabers
			spike("head", CFrame.new(i * 0.62, 3.6 - math.abs(i) * 0.2, 0.2) * CFrame.Angles(0.35, 0, i * -0.2), 4.6 - math.abs(i) * 0.6, 1, CFrame.Angles(0.12, 0, i * 0.03), AWAKE, rgb(255, 226, 120), 4)
		end
		for _, side in { -1, 1 } do
			spike("head", CFrame.new(side * 1.25, 0.5, -2.3) * CFrame.Angles(math.pi, 0, side * 0.1), 3.4, 0.8, CFrame.Angles(-0.14, 0, 0), BONE, rgb(250, 236, 210), 4)
			spike("jaw", CFrame.new(side * 1.5, 0, -1.4) * CFrame.Angles(-0.4, 0, side * -0.7), 3, 0.8, CFrame.Angles(0, 0, side * 0.3), DARK, BONE, 3)
			for i = 1, 3 do -- vents that glow on its forearms
				add(if side == -1 then "leftHand" else "rightHand", Vector3.new(2.6, 0.4, 0.5), CFrame.new(side * 0.6, -0.4 - i * 1.1, -1.75), AWAKE, "light round")
			end
		end
	end,
	Water = function()
		for _, side in { -1, 1 } do -- fins that fan out from its head, back and arms
			for i = -2, 2 do
				local at = CFrame.new(side * 2.1, 2 + i * 0.3, 0.5) * CFrame.Angles(0, side * -0.35, side * i * 0.42)
				add("head", Vector3.new(4.4 - math.abs(i) * 0.6, 0.5, 0.5), at * CFrame.new(side * 1.9, 0, 0), STONE, "round")
				add("head", Vector3.new(3.6 - math.abs(i) * 0.5, 1.5, 0.2), at * CFrame.new(side * 1.8, 0.6, 0.1), AWAKE:Lerp(STONE, 0.45), "round")
			end
			local arm = if side == -1 then "leftHand" else "rightHand"
			for i = 1, 4 do
				add(arm, Vector3.new(3 - i * 0.4, 0.4, 1.6), CFrame.new(side * (2.8 - i * 0.1), -i * 1.1, 0.8) * CFrame.Angles(0, side * 0.3, side * 0.55), AWAKE:Lerp(STONE, 0.45), "round")
			end
		end
		for i = 1, 7 do -- a sail down its back, and a beard of feelers
			add("torso", Vector3.new(0.4, 5.4 - math.abs(i - 3) * 0.7, 2), CFrame.new(0, 11.4 - i * 1.5, 4.2) * CFrame.Angles(0.7, 0, 0), if i % 2 == 0 then AWAKE:Lerp(STONE, 0.35) else STONE, "round")
			spike("jaw", CFrame.new((i - 4) * 0.42, -0.6, -1.9 + math.abs(i - 4) * 0.22) * CFrame.Angles(math.pi, 0, (i - 4) * 0.08), 4.2 - math.abs(i - 4) * 0.5, 0.62, CFrame.Angles(-0.22 + i % 2 * 0.36, 0, 0), STONE, AWAKE, 5)
		end
	end,
	Wind = function()
		for _, side in { -1, 1 } do
			wing(side, "torso", CFrame.new(side * 2.6, 8.2, 3.2), 7, 15, STONE, BONE)
			for i = 1, 3 do -- swept-back crest
				spike("head", CFrame.new(side * (0.5 + i * 0.5), 3.4 - i * 0.5, 0.8) * CFrame.Angles(1 + i * 0.14, 0, side * -0.2 * i), 5.4 - i * 0.8, 0.95, CFrame.Angles(-0.1, 0, 0), STONE, AWAKE, 4)
			end
		end
		spike("head", CFrame.new(0, 1.7, -2.1) * CFrame.Angles(-math.pi / 2 + 0.1, 0, 0), 3.8, 2.3, CFrame.Angles(-0.34, 0, 0), rgb(232, 190, 104), rgb(150, 110, 60), 4) -- a hooked beak
	end,
	Storm = function()
		for _, side in { -1, 1 } do -- two pairs of tusks
			spike("jaw", CFrame.new(side * 1.4, 0, -1.9) * CFrame.Angles(-0.9, 0, side * -0.75), 7, 1.25, CFrame.Angles(0.26, 0, side * 0.2), BONE, rgb(255, 250, 230), 6)
			spike("jaw", CFrame.new(side * 1.7, 0, -0.7) * CFrame.Angles(-0.4, 0, side * -1.2), 3.6, 0.8, CFrame.Angles(0.16, 0, side * 0.26), BONE, rgb(255, 250, 230), 4)
			for bolt = 0, 1 do -- bolts standing off its shoulders
				local at = CFrame.new(side * (3 + bolt * 2.4), 9.4, 1.6) * CFrame.Angles(0.1, 0, side * (-0.25 - bolt * 0.4))
				for i = 0, 3 do
					add("torso", Vector3.new(0.62 - i * 0.1, 2.3, 0.5), at * CFrame.new((i % 2 - 0.5) * 0.9, 1 + i * 1.7, 0) * CFrame.Angles(0, 0, (i % 2 - 0.5) * 1.1), AWAKE, "light")
				end
			end
		end
		for i = -2, 2 do -- raised bristles
			spike("head", CFrame.new(i * 0.55, 3.4, 0.6) * CFrame.Angles(0.7, 0, i * -0.16), 3.4 - math.abs(i) * 0.4, 0.8, CFrame.Angles(0.08, 0, 0), DARK, AWAKE, 3)
		end
	end,
}

local function build()
	who = Bosses.find(Workspace:GetAttribute("Boss") :: string?)
	STONE, DARK, BONE, AWAKE = who.rock, who.dark, who.bone, who.color
	pieces, lights, fumes = {}, {}, {}
	local new = Instance.new("Folder")
	new.Name = "Boss"
	folder = new
	local v, at, turn = Vector3.new, CFrame.new, CFrame.Angles
	-- A narrow waist under a huge chest, with a furnace burning behind its ribs
	add("torso", v(5, 3.8, 3.8), at(0, 0.8, 0), DARK)
	add("torso", v(10.6, 5.2, 5.6), at(0, 5.6, 0.5) * turn(0.05, 0, 0.03), DARK)
	add("torso", v(12, 3, 5.4), at(0, 8.2, 0.7) * turn(0.12, 0, -0.03), STONE)
	add("torso", v(6.4, 5.6, 1), at(0, 4.8, -2.2), SOOT)
	local heart = add("torso", v(3, 3.8, 1.6), at(0, 5.3, -2.35), AWAKE, "light round")
	for _, side in { -1, 1 } do
		add("torso", v(3.8, 2.7, 1.5), at(side * 2.9, 7.7, -2.35) * turn(-0.2, side * -0.25, side * 0.18), STONE)
		for i = 1, 4 do -- ribs that curve around to the front
			local y = 7 - i * 1.15
			add("torso", v(3.5 - i * 0.2, 0.62, 0.7), at(side * 2.35, y, -2.7) * turn(0, side * 0.42, side * 0.28), BONE, "round")
			add("torso", v(1.4, 0.5, 0.6), at(side * 0.85, y - 0.42, -3.2) * turn(0, side * 0.1, side * 0.2), BONE, "round")
		end
		for i, crack in { { 4.4, 7.3, 2.6, 0.7 }, { 4.2, 5.2, 2.2, -0.5 }, { 1.7, 1.6, 2.4, 0.4 } } do
			add("torso", v(0.26, crack[3], 0.2), at(side * crack[1], crack[2], -2.36 + i * 0.1) * turn(0, 0, side * crack[4]), AWAKE, "light")
		end
		for i = 1, 3 do -- spikes on each shoulder
			spike("torso", at(side * (3.4 + i * 1.2), 9.1 - i * 0.3, 1.1) * turn(0.15, 0, side * (-0.15 - i * 0.28)), 4.4 - i * 0.6, 1.3, turn(0.05, 0, side * -0.1), DARK, BONE, 3)
		end
	end
	for i = 1, 5 do -- a row of blades down its spine
		spike("torso", at(0, 10 - i * 1.7, 2.9 + math.sin(i) * 0.2) * turn(0.9 + i * 0.1, 0, 0), 5 - math.abs(i - 2) * 0.8, 1.5, turn(-0.14, 0, 0), DARK, AWAKE, 3)
	end
	-- A horned skull with burning eyes
	add("head", v(4.6, 4, 4.4), at(0, 2, 0.1), BONE, "round")
	add("head", v(4.4, 1.2, 1.9), at(0, 2.75, -1.35) * turn(-0.3, 0, 0), DARK)
	add("head", v(2.6, 1.9, 2.2), at(0, 0.8, -1.75), BONE, "round")
	for i, y in { 1.5, 1 } do -- nose holes
		add("head", v(0.5 - i * 0.05, 0.7, 0.3), at(if i == 1 then -0.32 else 0.32, 1.25, -2.68) * turn(0, 0, if i == 1 then -0.3 else 0.3), SOOT, "round")
		add("head", v(0.18, y, 0.14), at(if i == 1 then -1.35 else 1.6, 3, -1.95) * turn(0, 0, i - 1.4), AWAKE, "light") -- cracks in the bone
	end
	add("jaw", v(3.1, 0.9, 2.5), at(0, -0.35, -1.25), BONE, "round")
	add("jaw", v(2.4, 0.5, 2), at(0, 0.02, -1.2), AWAKE, "light round") -- fire in its mouth
	for i = -2, 2 do
		local tall = if math.abs(i) == 2 then 1.15 else 0.7
		add("head", v(0.42, tall, 0.4), at(i * 0.48, 0.1 - tall * 0.2, -2.55 + math.abs(i) * 0.22), BONE, "round")
		add("jaw", v(0.38, tall * 0.8, 0.36), at(i * 0.5 + 0.12, 0.2, -2.2 + math.abs(i) * 0.2), BONE, "round")
	end
	for _, side in { -1, 1 } do
		add("head", v(1.5, 1.2, 0.8), at(side * 1.05, 1.95, -1.75) * turn(0, side * -0.25, side * 0.35), SOOT, "round")
		add("head", v(0.85, 0.42, 0.4), at(side * 1.02, 1.92, -2.12) * turn(0, side * -0.25, side * 0.45), AWAKE, "light round")
		add("head", v(2.1, 0.62, 0.9), at(side * 1.05, 2.62, -2) * turn(0, side * -0.2, side * 0.45), DARK) -- a furious brow
	end
	for _, side in { "left", "right" } do
		local x = if side == "left" then -1 else 1
		add(side .. "Arm", v(4.6, 4, 4.6), at(x * 0.6, 0.2, 0) * turn(0.2, 0.3, x * 0.3), STONE)
		add(side .. "Arm", v(2.6, 4.6, 2.6), at(x * 0.6, -3.1, 0), DARK)
		add(side .. "Arm", v(0.26, 2.6, 0.2), at(x * 0.6, -3, -1.34) * turn(0, 0, x * -0.3), AWAKE, "light")
		add(side .. "Hand", v(3.7, 4.8, 3.7), at(x * 0.6, -2.3, 0) * turn(0, 0.15, 0), STONE)
		add(side .. "Hand", v(0.3, 3.4, 0.2), at(x * 0.9, -2.2, -1.9) * turn(0, 0.15, x * 0.35), AWAKE, "light")
		add(side .. "Hand", v(4, 2.4, 3.6), at(x * 0.6, -5.4, 0) * turn(0.1, 0.2, 0), DARK)
		spike(side .. "Hand", at(x * 2.2, -1.2, 0.6) * turn(0.5, 0, x * -1.1), 2.8, 1, turn(0, 0, x * 0.2), DARK, BONE, 3)
		for i = 0, 3 do -- claws
			spike(side .. "Hand", at(x * 0.6 + (i - 1.5) * 0.98, -6.2, -0.9) * turn(math.pi + 0.25, 0, (i - 1.5) * 0.12), 3.1, 0.95, turn(-0.3, 0, 0), DARK, BONE, 4)
		end
		add(side .. "Leg", v(3.6, 4.9, 3.9), at(0, -2.2, 0), DARK)
		add(side .. "Leg", v(0.26, 2.8, 0.2), at(x * 0.7, -2, -2) * turn(0, 0, x * 0.4), AWAKE, "light")
		add(side .. "Foot", v(3.6, 4.2, 3.7), at(0, -1.9, 0) * turn(0, x * 0.1, 0), STONE)
		add(side .. "Foot", v(4.4, 1.4, 5), at(0, -4, -0.5), DARK)
		spike(side .. "Foot", at(0, -0.6, -1.6) * turn(-0.7, 0, 0), 2.4, 1.1, turn(0.1, 0, 0), DARK, BONE, 3) -- knees
		for i = -1, 1 do
			spike(side .. "Foot", at(i * 1.35, -4.1, -2.7) * turn(-math.pi / 2 - 0.1, 0, i * -0.15), 1.9, 0.95, turn(-0.15, 0, 0), BONE, BONE, 2)
		end
	end
	FEATURES[who.id]()
	local glow = Instance.new("PointLight")
	glow.Color = AWAKE
	glow.Range = 34
	glow.Brightness = 1.6
	glow.Enabled = false
	glow.Parent = heart
	heartLight = glow
	-- Smoke pours off its back, and fire leaks from its chest.
	local back = Glow.hidden("Boss", new)
	back.Size = v(8, 2, 3)
	table.insert(pieces, { part = back, bone = "torso", offset = at(0, 9, 1.6) })
	table.insert(fumes, Glow.mist(back, SOOT, 16, 6))
	for _, emitter in Glow.blaze(heart, AWAKE, 0.7) do
		table.insert(fumes, emitter)
	end
	for _, emitter in fumes do
		emitter.Enabled = false
	end
	new.Parent = Workspace
end

local function light(on: boolean)
	lit = on
	if heartLight then
		heartLight.Enabled = on
	end
	for _, emitter in fumes do
		emitter.Enabled = on
	end
	for _, part in lights do
		TweenService:Create(part, TweenInfo.new(1.2), { Color = if on then AWAKE else AWAKE:Lerp(DARK, 0.7), Transparency = if on then 0 else 0.35 }):Play()
	end
end

local function goalPose(now: number, awake: boolean): Pose
	if not awake then
		local calm = table.clone(SLEEP)
		calm.lean += math.sin(now * 0.8) * 0.025 -- slow breaths
		calm.drop += math.sin(now * 0.8) * 0.1
		return calm
	end
	local sway = math.sin(now * 1.4)
	local stand: Pose = {
		drop = 1.1 + sway * 0.2, lean = -0.24, twist = sway * 0.08, nod = 0.12, -- hunched, like it's about to pounce
		leftArm = 0.45 + sway * 0.12, rightArm = 0.45 - sway * 0.12, spread = 0.34, elbow = 0.6,
		leftLeg = 0.2, rightLeg = -0.1, leftKnee = -0.3, rightKnee = -0.15,
	}
	if now < roarUntil then
		stand.leftArm, stand.rightArm, stand.spread, stand.elbow = -0.35, -0.35, 1, 0.9
		stand.lean, stand.nod, stand.drop = 0.22, 0.45, 0.3
		return stand
	end
	local along = (now - actionAt) / actionSeconds
	if action == "" or along > 1.35 then
		return stand
	end
	local landing = along >= 0.88
	if action == "Slam" then
		stand.leftArm, stand.rightArm = if landing then 1.1 else 2.9, if landing then 1.1 else 2.9
		stand.elbow = if landing then 0 else 0.5
		stand.lean = if landing then -0.65 else 0.2
		stand.drop = if landing then 2 else 0
		if landing then
			stand.leftLeg, stand.rightLeg, stand.leftKnee, stand.rightKnee = 0.8, 0.5, -0.9, -0.8
		end
	elseif action == "Wave" then -- one great stomp
		stand.rightLeg = if landing then 0.1 else 1.5
		stand.rightKnee = if landing then -0.1 else -1.3
		stand.lean = if landing then -0.3 else 0.12
		stand.spread = 0.8
	elseif action == "Rocks" then -- calls stones out of the sky
		stand.leftArm, stand.rightArm, stand.spread = 2.7, 2.7, 0.5
		stand.nod, stand.lean = 0.45, 0.15
	elseif action == "Fall" then
		return SLEEP
	end
	return stand
end

local function place()
	local at, turn = CFrame.new, CFrame.Angles
	local p = pose
	local hips = at(center + Vector3.new(0, HIP - p.drop, 0)) * turn(0, yaw, 0)
	local torso = hips * turn(p.lean, p.twist, 0)
	local bones: { [string]: CFrame } = { torso = torso, head = torso * at(0, 9.4, -0.8) * turn(p.nod, -p.twist, 0) }
	bones.jaw = bones.head * at(0, 0.5, -0.2) * turn(-jaw, 0, 0) * at(0, -0.5, 0.2)
	for _, side in { "left", "right" } do
		local x = if side == "left" then -1 else 1
		local swing = if side == "left" then p.leftArm else p.rightArm
		local arm = torso * at(x * 5.6, 7, 0) * turn(swing, 0, x * p.spread)
		bones[side .. "Arm"] = arm
		bones[side .. "Hand"] = arm * at(0, -5.2, 0) * turn(p.elbow, 0, 0)
		local leg = hips * at(x * 2.5, 0, 0) * turn(if side == "left" then p.leftLeg else p.rightLeg, 0, x * 0.08)
		bones[side .. "Leg"] = leg
		bones[side .. "Foot"] = leg * at(0, -4.6, 0) * turn(if side == "left" then p.leftKnee else p.rightKnee, 0, 0)
	end
	local parts: { BasePart }, places: { CFrame } = {}, {}
	for i, piece in pieces do
		parts[i], places[i] = piece.part, bones[piece.bone] * piece.offset
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Its record on the server, while it's awake
function Guardian.record(): Instance?
	local bots = Workspace:FindFirstChild("Bots")
	for _, bot in if bots then bots:GetChildren() else {} do
		if bot:GetAttribute("Kind") == "Guardian" then
			return bot
		end
	end
	return nil
end

-- From 0 to 1, or nil while it sleeps
function Guardian.health(): number?
	local record = Guardian.record()
	if not record then
		return nil
	end
	return math.clamp((record:GetAttribute("Health") :: number? or 0) / math.max(1, record:GetAttribute("MaxHealth") :: number? or 1), 0, 1)
end

local function nearestPlayer(): Vector3?
	local best: Vector3?, reach = nil, 60
	for _, someone in Players:GetPlayers() do
		local root = someone.Character and someone.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and (root.Position - center).Magnitude < reach then
			best, reach = root.Position, (root.Position - center).Magnitude
		end
	end
	return best
end

-- The ground shakes for everyone close by, and settles quickly.
local function shake(now: number)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or shakeUntil == 0 then
		return
	end
	local left = shakeUntil - now
	if left <= 0 then
		shakeUntil = 0
		humanoid.CameraOffset = Vector3.zero
		return
	end
	local power = math.min(left, 0.5) * 0.9
	humanoid.CameraOffset = Vector3.new(math.sin(now * 47) * power, math.sin(now * 59) * power, 0)
end

local function boom(seconds: number)
	thud()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and (root.Position - center).Magnitude < 70 then
		shakeUntil = os.clock() + seconds
	end
end

local function update(elapsed: number)
	local health = Guardian.health()
	local awake = health ~= nil
	local next = Bosses.find(Workspace:GetAttribute("Boss") :: string?)
	if folder and next.id ~= who.id and not awake then -- the next one wakes on its own island
		folder:Destroy()
		folder = nil
	end
	if not folder then
		local home = (zones:WaitForChild(Bosses.zone(next)) :: BasePart).Position
		center = Vector3.new(home.X, 1.1, home.Z)
	end
	local camera = Workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - center).Magnitude > VIEW_DISTANCE then
		return
	end
	local now = os.clock()
	if not folder then
		build()
		light(false)
	end
	if awake ~= lit then
		light(awake)
		if awake then
			action = ""
			roarUntil = now + 2.2
			for i = 0, 2 do
				task.delay(i * 0.35, function()
					Glow.ripple(center + Vector3.new(0, i * 3, 0), AWAKE, 34 - i * 5, 1.6, nil, 0.55)
				end)
			end
			Glow.blast(center + Vector3.new(0, 12, 0), AWAKE, 9)
			Glow.sparks(center + Vector3.new(0, 8, 0), AWAKE, 50, 40)
			boom(1.4)
		end
	end
	if health and health < lastHealth - 0.0001 and now - hitAt > 0.12 then
		hitAt = now
		Glow.sparks(center + Vector3.new(math.random(-4, 4), 9 + math.random(-2, 4), math.random(-4, 4)), AWAKE, 6, 16)
	end
	lastHealth = health or 1
	local target = if awake then nearestPlayer() else center + Vector3.new(10, 0, 0)
	if target then
		local goal = math.atan2(center.X - target.X, center.Z - target.Z)
		yaw += ((goal - yaw + math.pi) % (2 * math.pi) - math.pi) * math.min(1, elapsed * 2)
	end
	local goal = goalPose(now, awake or (action == "Fall" and now - actionAt < 2)) :: any
	local mine = pose :: any
	-- Heavy things move slowly, except when a blow lands.
	local quick = if action ~= "" and (now - actionAt) / actionSeconds > 0.85 then 16 else 4
	for name, value in goal do
		mine[name] += (value - mine[name]) * math.min(1, elapsed * quick)
	end
	-- Its jaw hangs open to roar, and while it swings.
	local open = if now < roarUntil then 0.75 + math.sin(now * 22) * 0.05 elseif awake and action ~= "" and now - actionAt < actionSeconds then 0.5 elseif awake then 0.12 + math.sin(now * 1.4) * 0.05 else 0
	jaw += (open - jaw) * math.min(1, elapsed * 9)
	place()
	shake(now)
end

-- Attacks --------------------------------------------------------------------

local function disc(at: Vector3, radius: number, color: Color3, faint: number): BasePart
	local new = Glow.hidden("Danger", Workspace)
	new.Shape = Enum.PartType.Cylinder
	new.Material = Enum.Material.Neon
	new.Color = color
	new.Transparency = faint
	new.Size = Vector3.new(0.1, radius * 2, radius * 2)
	new.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2)
	return new
end

local function near(at: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - at).Magnitude < 170
end

-- Shows where a blow will land. The inside fills up until it does.
local function warnAt(at: Vector3, seconds: number, radius: number)
	local edge = disc(at, radius, DANGER, 0.78)
	local fill = disc(at + Vector3.new(0, 0.06, 0), 0.5, DANGER, 0.5)
	TweenService:Create(fill, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = Vector3.new(0.1, radius * 2, radius * 2) }):Play()
	task.delay(seconds, function()
		edge:Destroy()
		fill:Destroy()
		Glow.ripple(at, AWAKE, radius * 1.4, 0.6, nil, 0.4)
		Glow.sparks(at + Vector3.new(0, 1, 0), AWAKE, 16, radius * 3)
		Glow.blast(at + Vector3.new(0, 1, 0), AWAKE, radius * 0.5)
	end)
end

local function dropRock(at: Vector3, seconds: number, radius: number)
	local rock = Glow.solid("Boulder", Vector3.new(radius, radius * 0.9, radius) * 1.1, STONE, Workspace, false)
	rock.Material = Enum.Material.CrackedLava
	Glow.blaze(rock, AWAKE, 0.6)
	rock.CFrame = CFrame.new(at + Vector3.new(0, 90, 0)) * CFrame.Angles(1, 2, 0.5)
	task.delay(math.max(0, seconds - 0.6), function()
		TweenService:Create(rock, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			CFrame = CFrame.new(at + Vector3.new(0, radius * 0.3, 0)) * CFrame.Angles(0.3, 1, 0.2),
		}):Play()
	end)
	task.delay(seconds + 0.5, function()
		TweenService:Create(rock, TweenInfo.new(0.5), { Transparency = 1 }):Play()
		task.wait(0.55)
		rock:Destroy()
	end)
end

local WAVE_PIECES = 40
local function shockwave(speed: number)
	local parts: { BasePart } = {}
	for i = 1, WAVE_PIECES do
		local part = Glow.hidden("Shockwave", Workspace)
		part.Material = Enum.Material.Neon
		part.Color = if i % 2 == 0 then DANGER else AWAKE
		part.Transparency = 0.25
		parts[i] = part
	end
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.PreSimulation:Connect(function()
		local radius = (os.clock() - started) * speed
		if radius > 36 then
			connection:Disconnect()
			for _, part in parts do
				part:Destroy()
			end
			return
		end
		local places = {}
		local width = 2 * math.pi * math.max(radius, 1) / WAVE_PIECES
		for i, part in parts do
			local angle = i * 2 * math.pi / WAVE_PIECES
			part.Size = Vector3.new(0.7, 1.5 + math.sin(i * 1.7) * 0.4, width)
			places[i] = CFrame.new(center.X, FLOOR + 0.6, center.Z) * CFrame.Angles(0, angle, 0) * CFrame.new(radius, 0, 0)
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

local function attack(kind: string, places: { Vector3 }, seconds: number, size: number)
	if not near(center) then
		return
	end
	local rocks = kind == "Slam" and size < 8
	action, actionAt, actionSeconds = if rocks then "Rocks" else kind, os.clock(), math.max(seconds, 0.6)
	if kind == "Slam" then
		for _, place in places do
			local at = Vector3.new(place.X, FLOOR, place.Z)
			warnAt(at, seconds, size)
			if rocks then
				dropRock(at, seconds, size)
			end
		end
		task.delay(seconds, function()
			boom(0.45)
		end)
	elseif kind == "Wave" then
		Glow.ripple(Vector3.new(center.X, FLOOR, center.Z), DANGER, 12, seconds, nil, 0.6)
		task.delay(seconds, function()
			boom(0.7)
			shockwave(size)
		end)
	elseif kind == "Fall" then
		boom(1)
		for i = 0, 4 do
			task.delay(i * 0.25, function()
				Glow.ripple(center + Vector3.new(0, i * 3, 0), AWAKE, 26 - i * 3, 1.2, nil, 0.5)
				Glow.sparks(center + Vector3.new(0, 3 + i * 3, 0), AWAKE, 30, 34)
				Glow.blast(center + Vector3.new(0, 3 + i * 3, 0), AWAKE, 8 - i)
			end)
		end
	end
end

function Guardian.start()
	thud = Sounds.phonk("Thud", Players.LocalPlayer:WaitForChild("PlayerGui"))
	local fx = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GuardianFx") :: RemoteEvent
	fx.OnClientEvent:Connect(attack)
	RunService.PreSimulation:Connect(update)
end

return Guardian
