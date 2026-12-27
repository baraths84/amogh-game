--!strict
-- Smooth, anime-style people for Kairo, the runners and the bots: how they're built, how they
-- dress, and how they move.
local Workspace = game:GetService("Workspace")

local Glow = require(script.Parent.Glow)

type Joint = Motor6D | AnimationConstraint
-- A real Roblox avatar. lift is how far its root is above its feet.
type Rig = { root: BasePart, lift: number, feet: { BasePart }, floor: number?, joints: { [string]: Joint } }
type Piece = { part: BasePart, joint: string, offset: CFrame }
export type Look = {
	skin: Color3,
	hair: Color3,
	eyes: Color3,
	top: Color3,
	trim: Color3,
	legs: Color3,
	shoes: Color3,
	style: string, -- hair: Short, Long, Bun, Afro, Spikes, Cap, Beanie or Topknot
	outfit: string, -- Hoodie, Tee, Vest, Jacket or Ninja
	shorts: boolean,
	scale: number,
	band: Color3?, -- an armband and belt in the team's color
}
export type Person = {
	folder: Folder,
	head: BasePart,
	torso: BasePart,
	scale: number,
	pieces: { Piece },
	parts: { BasePart },
	rig: Rig?,
}
-- Joint angles in radians. For arms and legs, positive swings forward.
export type Pose = {
	leftLeg: number,
	rightLeg: number,
	leftKnee: number,
	rightKnee: number,
	leftArm: number,
	rightArm: number,
	leftElbow: number,
	rightElbow: number,
	spread: number, -- arms out to the sides
	step: number, -- legs out to the sides, for strafing
	lean: number, -- forward
	twist: number,
	nod: number,
	drop: number, -- how far the hips sink
}

local SUNK, DEEPEST = 0.3, 6 -- how far under the floor counts as sunk

local People = {}

local rgb = Color3.fromRGB
local SKIN = { rgb(244, 208, 178), rgb(222, 178, 142), rgb(190, 138, 100), rgb(150, 102, 70), rgb(110, 74, 52), rgb(78, 52, 40) }
local HAIR = { rgb(34, 28, 28), rgb(74, 50, 36), rgb(116, 78, 46), rgb(176, 136, 78), rgb(120, 52, 36), rgb(150, 150, 156) }
local TOPS = { rgb(62, 92, 150), rgb(140, 52, 52), rgb(58, 104, 78), rgb(52, 54, 64), rgb(188, 186, 178), rgb(168, 118, 48), rgb(96, 70, 128), rgb(48, 110, 120) }
local LEGS = { rgb(44, 48, 62), rgb(58, 70, 98), rgb(34, 34, 40), rgb(96, 88, 74), rgb(74, 78, 88) }
local SHOES = { rgb(200, 198, 190), rgb(36, 36, 42), rgb(150, 56, 52), rgb(70, 92, 140) }
local IRIS = { rgb(92, 150, 214), rgb(110, 172, 110), rgb(176, 112, 62), rgb(146, 104, 196), rgb(206, 90, 90), rgb(70, 176, 178) }
local STYLES = { "Short", "Long", "Bun", "Afro", "Spikes", "Cap", "Beanie" }
local OUTFITS = { "Hoodie", "Tee", "Vest", "Jacket" }
local INK, WHITE = rgb(38, 34, 38), rgb(228, 226, 216)

-- The same number always gives the same person, on every screen.
function People.look(seed: number, scale: number, band: Color3?): Look
	local random = Random.new(seed * 7919)
	local function pick<T>(list: { T }): T
		return list[random:NextInteger(1, #list)]
	end
	return {
		skin = pick(SKIN),
		hair = pick(HAIR),
		eyes = IRIS[seed % #IRIS + 1],
		top = pick(TOPS),
		trim = pick(TOPS),
		legs = pick(LEGS),
		shoes = pick(SHOES),
		style = pick(STYLES),
		outfit = pick(OUTFITS),
		shorts = random:NextNumber() < 0.35,
		scale = scale,
		band = band,
	}
end

function People.runner(seed: number): Look
	local look = People.look(seed, 1)
	look.outfit = if seed % 2 == 0 then "Vest" else "Tee"
	look.shorts = seed % 3 ~= 0
	return look
end

-- A person stands 6 studs tall, facing -Z, with their feet at the origin. Every
-- piece is a smooth oval that overlaps the next, so nobody looks blocky.
function People.build(name: string, look: Look): Person
	local folder = Instance.new("Folder")
	folder.Name = name
	local person: Person = { folder = folder, head = nil :: any, torso = nil :: any, scale = look.scale, pieces = {}, parts = {}, rig = nil }
	local function add(part: string, joint: string, at: Vector3, size: Vector3, color: Color3, turn: CFrame?, flat: boolean?): BasePart
		local new = Glow.solid(part, size * look.scale, color, folder, not flat)
		table.insert(person.pieces, { part = new, joint = joint, offset = CFrame.new(at * look.scale) * (turn or CFrame.identity) })
		table.insert(person.parts, new)
		return new
	end
	local v, tilt = Vector3.new, CFrame.Angles
	local shade = look.top:Lerp(INK, 0.28)

	local long = look.outfit == "Hoodie" or look.outfit == "Jacket" or look.outfit == "Ninja"
	local baggy = if look.outfit == "Ninja" then 1.18 else 1
	for side, x in { Left = -1, Right = 1 } :: { [string]: number } do
		local hip, knee, shoulder, elbow = side .. "Hip", side .. "Knee", side .. "Shoulder", side .. "Elbow"
		add(side .. "Thigh", hip, v(-x * 0.1, -0.44, 0), v(0.72 * baggy, 1.6, 0.8 * baggy), look.legs)
		add(side .. "Shin", knee, v(-x * 0.1, -0.42, 0.02), v(0.54, 1.4, 0.6), if look.shorts then look.skin else look.legs)
		add(side .. "Shoe", knee, v(-x * 0.1, -1.03, -0.15), v(0.56, 0.44, 1.08), look.shoes)
		add(side .. "Sole", knee, v(-x * 0.1, -1.14, -0.15), v(0.6, 0.18, 1.12), WHITE)
		if look.shorts then
			add(side .. "Hem", hip, v(-x * 0.1, -0.78, 0), v(0.8, 0.4, 0.86), look.legs:Lerp(INK, 0.2))
			add(side .. "Sock", knee, v(-x * 0.1, -0.78, 0), v(0.5, 0.4, 0.55), WHITE)
		end
		local sleeve = if look.outfit == "Vest" then look.skin else look.top
		add(side .. "UpperArm", shoulder, v(-x * 0.5, -0.36, 0), v(0.52, 1.35, 0.56), sleeve, tilt(0, 0, x * 0.1))
		add(side .. "Forearm", elbow, v(-x * 0.46, -0.32, 0), v(0.44, 1.12, 0.48), if long then look.top else look.skin)
		add(side .. "Hand", elbow, v(-x * 0.46, -0.9, 0), v(0.38, 0.48, 0.42), look.skin)
		add(side .. "Thumb", elbow, v(-x * 0.6, -0.84, -0.12), v(0.14, 0.28, 0.15), look.skin, tilt(0, 0, -x * 0.4))
		if long then
			add(side .. "Cuff", elbow, v(-x * 0.46, -0.66, 0), v(0.52, 0.26, 0.56), look.trim)
		end
		if look.band then
			add(side .. "Band", shoulder, v(-x * 0.5, -0.5, 0), v(0.6, 0.28, 0.64), look.band)
		end
		-- Big, bright eyes
		add("Eye", "Neck", v(x * 0.31, 0.5, -0.585), v(0.36, 0.46, 0.16), WHITE, tilt(0, -x * 0.32, 0))
		add("Iris", "Neck", v(x * 0.305, 0.47, -0.64), v(0.27, 0.38, 0.12), look.eyes, tilt(0, -x * 0.32, 0))
		add("Pupil", "Neck", v(x * 0.3, 0.48, -0.68), v(0.14, 0.23, 0.08), INK, tilt(0, -x * 0.32, 0))
		add("Glint", "Neck", v(x * 0.3 + 0.06, 0.58, -0.715), v(0.09, 0.11, 0.05), Color3.new(1, 1, 1))
		add("Lash", "Neck", v(x * 0.32, 0.72, -0.61), v(0.42, 0.1, 0.16), INK, tilt(0, -x * 0.32, x * 0.12))
		add("Brow", "Neck", v(x * 0.32, 0.88, -0.6), v(0.34, 0.07, 0.12), look.hair, tilt(0, -x * 0.32, -x * 0.12))
		add("Ear", "Neck", v(x * 0.7, 0.42, 0.02), v(0.16, 0.34, 0.26), look.skin)
	end

	person.torso = add("Torso", "Waist", v(0, 1.4, 0), v(1.52, 1.5, 0.96), look.top)
	add("Middle", "Waist", v(0, 0.76, 0), v(1.22, 1.7, 0.86), look.top)
	add("Hips", "Root", v(0, 0.02, 0), v(1.32, 0.95, 0.92), look.legs)
	add("Throat", "Waist", v(0, 2.16, 0), v(0.5, 0.7, 0.5), look.skin)
	for x = -1, 1, 2 do
		add("Shoulder", "Waist", v(x * 0.7, 1.72, 0), v(0.68, 0.64, 0.68), if look.outfit == "Vest" then look.skin else look.top)
	end
	if look.outfit == "Hoodie" then
		add("Hem", "Waist", v(0, 0.3, 0), v(1.36, 0.42, 0.98), shade)
		add("Pocket", "Waist", v(0, 0.74, -0.36), v(0.8, 0.46, 0.24), shade)
		add("Hood", "Waist", v(0, 1.98, 0.36), v(1.2, 0.7, 0.8), look.top)
		add("HoodFold", "Waist", v(0, 2, 0.02), v(1, 0.42, 0.98), shade)
		for x = -1, 1, 2 do
			add("Cord", "Waist", v(x * 0.18, 1.55, -0.48), v(0.08, 0.6, 0.08), WHITE)
		end
	elseif look.outfit == "Jacket" then
		add("Shirt", "Waist", v(0, 1.25, -0.12), v(0.62, 1.8, 0.8), WHITE)
		add("Collar", "Waist", v(0, 1.98, 0.04), v(1, 0.4, 0.92), look.trim)
		add("Hem", "Waist", v(0, 0.3, 0), v(1.36, 0.34, 0.98), look.trim)
	elseif look.outfit == "Ninja" then
		-- A wrapped top with a wide sash, shoulder guards and a scarf
		add("Shirt", "Waist", v(0, 1.7, -0.12), v(0.56, 0.8, 0.74), look.legs)
		for x = -1, 1, 2 do
			add("Lapel", "Waist", v(x * 0.23, 1.4, -0.41), v(0.17, 1.35, 0.24), look.trim, tilt(0.1, 0, x * 0.3))
			add("Guard", if x < 0 then "LeftShoulder" else "RightShoulder", v(-x * 0.46, 0, 0), v(0.8, 0.56, 0.84), look.top:Lerp(WHITE, 0.16))
			add("GuardEdge", if x < 0 then "LeftShoulder" else "RightShoulder", v(-x * 0.46, -0.15, 0), v(0.84, 0.22, 0.88), look.trim)
			add("Skirt", if x < 0 then "LeftHip" else "RightHip", v(-x * 0.06, -0.3, 0), v(0.92, 1.1, 1), look.top)
			for wrap = 1, 3 do
				add("Wrap", if x < 0 then "LeftKnee" else "RightKnee", v(-x * 0.1, -0.22 - wrap * 0.17, 0), v(0.6 - wrap * 0.03, 0.13, 0.66 - wrap * 0.03), look.trim:Lerp(look.legs, 0.5))
			end
		end
		add("Sash", "Waist", v(0, 0.42, 0), v(1.34, 0.6, 1), look.trim:Lerp(look.top, 0.35))
		add("SashKnot", "Waist", v(0.42, 0.42, -0.5), v(0.42, 0.4, 0.28), look.trim)
		add("SashEnd", "Root", v(0.55, -0.3, -0.56), v(0.26, 1.1, 0.14), look.trim, tilt(0, 0, 0.14))
		add("SashEnd", "Root", v(0.28, -0.2, -0.58), v(0.24, 0.85, 0.14), look.trim, tilt(0, 0, -0.1))
		add("ScarfWrap", "Waist", v(0, 2.1, 0), v(1.34, 0.56, 1.24), look.trim).Material = Enum.Material.Neon
		add("ScarfFold", "Waist", v(0.08, 1.92, -0.3), v(0.98, 0.42, 0.66), look.trim:Lerp(look.top, 0.25))
	else
		add("Emblem", "Waist", v(0, 1.42, -0.38), v(0.52, 0.48, 0.24), look.trim)
		add("Neckline", "Waist", v(0, 1.99, -0.02), v(0.74, 0.28, 0.74), look.trim)
		add("Hem", "Waist", v(0, 0.28, 0), v(1.32, 0.34, 0.94), shade)
	end
	if look.band then
		add("Belt", "Root", v(0, 0.3, 0), v(1.38, 0.26, 1), look.band)
	end

	person.head = add("Head", "Neck", v(0, 0.52, 0), v(1.44, 1.42, 1.38), look.skin)
	add("Chin", "Neck", v(0, 0.1, -0.02), v(0.9, 0.6, 0.86), look.skin)
	add("Nose", "Neck", v(0, 0.3, -0.69), v(0.1, 0.12, 0.12), look.skin:Lerp(INK, 0.1))
	add("Mouth", "Neck", v(0, 0.14, -0.585), v(0.2, 0.05, 0.06), look.skin:Lerp(rgb(120, 40, 40), 0.7))
	local hair, light = look.hair, look.hair:Lerp(WHITE, 0.16)
	-- A lock of hair. It is long, thin and leans.
	local function lock(x: number, y: number, z: number, wide: number, tall: number, pitch: number, roll: number, tint: Color3?)
		add("Lock", "Neck", v(x, y, z), v(wide, tall, wide * 0.8), tint or hair, tilt(pitch, 0, roll))
	end
	local function fringe()
		lock(-0.5, 0.92, -0.5, 0.36, 0.72, 0.35, -0.4)
		lock(-0.2, 1, -0.6, 0.38, 0.72, 0.4, -0.2, light)
		lock(0.12, 1.02, -0.6, 0.36, 0.66, 0.4, 0.25)
		lock(0.46, 0.94, -0.52, 0.38, 0.74, 0.35, 0.45, light)
		for x = -1, 1, 2 do
			lock(x * 0.68, 0.56, -0.26, 0.26, 0.92, 0.05, x * 0.06)
		end
	end
	if look.style == "Cap" or look.style == "Beanie" then
		add("Hat", "Neck", v(0, 0.92, 0.04), v(1.56, 1.14, 1.54), look.trim)
		add("HairBack", "Neck", v(0, 0.44, 0.34), v(1.38, 0.96, 0.94), hair)
		for x = -1, 1, 2 do
			lock(x * 0.66, 0.6, -0.3, 0.26, 0.7, 0.05, x * 0.08)
		end
		if look.style == "Cap" then
			add("Peak", "Neck", v(0, 0.94, -0.74), v(1.16, 0.2, 1), look.trim:Lerp(INK, 0.25), tilt(-0.12, 0, 0))
		else
			add("Fold", "Neck", v(0, 0.88, 0.02), v(1.6, 0.44, 1.58), look.trim:Lerp(INK, 0.3))
			add("Bobble", "Neck", v(0, 1.56, 0.06), v(0.42, 0.42, 0.42), WHITE)
		end
	elseif look.style == "Afro" then
		add("Hair", "Neck", v(0, 0.98, 0.26), v(2, 1.8, 1.74), hair)
		for i = 0, 7 do
			local angle = i * math.pi / 4
			add("Curl", "Neck", v(math.cos(angle) * 0.72, 1.2 + math.sin(i * 2) * 0.16, 0.22 + math.sin(angle) * 0.62), v(0.76, 0.74, 0.76), if i % 2 == 0 then hair else light)
		end
	else
		add("Hair", "Neck", v(0, 0.86, 0.12), v(1.6, 1.16, 1.5), hair)
		add("HairBack", "Neck", v(0, 0.48, 0.32), v(1.42, 1.16, 1), hair)
		fringe()
		if look.style == "Long" then
			for i = -2, 2 do
				lock(i * 0.28, -0.3, 0.56 - math.abs(i) * 0.08, 0.46, 1.9, -0.06, i * 0.05, if i % 2 == 0 then hair else light)
			end
		elseif look.style == "Bun" then
			add("Bun", "Neck", v(0, 1.42, 0.5), v(0.8, 0.76, 0.8), hair)
			add("Tie", "Neck", v(0, 1.2, 0.42), v(0.56, 0.2, 0.56), look.trim)
		elseif look.style == "Topknot" then
			add("Tie", "Neck", v(0, 1.38, 0.34), v(0.5, 0.28, 0.5), look.trim)
			for i, strand in { { 1.72, 0.52, 0.5, 0.8, -0.5 }, { 1.66, 0.86, 0.44, 1.05, -1.1 }, { 1.36, 1.14, 0.36, 1.05, -1.9 }, { 0.98, 1.26, 0.26, 0.9, -2.5 } } do
				lock(0, strand[1], strand[2], strand[3], strand[4], strand[5], 0, if i % 2 == 0 then light else hair)
			end
			for x = -1, 1, 2 do
				lock(x * 0.66, 0.2, -0.36, 0.2, 1.1, 0.05, x * 0.05)
			end
		elseif look.style == "Spikes" then
			for i = -2, 2 do -- swept back
				lock(i * 0.32, 1.38 - math.abs(i) * 0.12, 0.1, 0.42, 0.86, -0.5, -i * 0.3, if i % 2 == 0 then light else hair)
				lock(i * 0.3, 1.02 - math.abs(i) * 0.1, 0.62, 0.42, 0.86, -1.1, -i * 0.25)
			end
		else
			for i = -1, 1 do -- a messy crown
				lock(i * 0.36, 1.3 - math.abs(i) * 0.08, 0.16, 0.44, 0.6, -0.9, -i * 0.5, light)
			end
		end
	end
	for _, piece in person.pieces do
		if piece.part == person.torso or piece.part == person.head or string.find(piece.part.Name, "Thigh") then
			piece.part.CastShadow = true
		end
	end
	folder.Parent = Workspace
	return person
end

-- A thin dark outline, like a drawing
function People.ink(person: Person)
	local ink = Instance.new("Highlight")
	ink.FillTransparency = 1
	ink.OutlineColor = rgb(16, 14, 34)
	ink.OutlineTransparency = 0.25
	ink.DepthMode = Enum.HighlightDepthMode.Occluded
	ink.Adornee = person.folder
	ink.Parent = person.folder
end

-- Someone wearing a real avatar, copied from model. Nil if it isn't a full body.
function People.wear(name: string, model: Model, scale: number): Person?
	local body = model:Clone()
	local root, head, torso = body:FindFirstChild("HumanoidRootPart"), body:FindFirstChild("Head"), body:FindFirstChild("UpperTorso")
	local foot = body:FindFirstChild("LeftFoot")
	local humanoid = body:FindFirstChildOfClass("Humanoid")
	if
		not (root and root:IsA("BasePart") and head and head:IsA("BasePart") and torso and torso:IsA("BasePart"))
		or not (foot and foot:IsA("BasePart") and humanoid)
	then
		return nil
	end
	-- How high the middle of the body stands. The parts only settle into place in
	-- the world, so measuring them now can put someone's feet under the ground.
	local standing = if humanoid.HipHeight > 0.5
		then (humanoid.HipHeight + root.Size.Y / 2) * scale
		else (root.Position.Y - (foot.Position.Y - foot.Size.Y / 2)) * scale
	if scale ~= 1 then
		body:ScaleTo(body:GetScale() * scale)
	end
	humanoid.EvaluateStateMachine = false -- the poses here move the body instead
	humanoid.RequiresNeck = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff

	local folder = Instance.new("Folder")
	folder.Name = name
	local rig: Rig = { root = root, lift = standing, feet = {}, joints = {} }
	local person: Person = { folder = folder, head = head, torso = torso, scale = scale, pieces = {}, parts = {}, rig = rig }
	for _, item in body:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = item == root
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
			if string.find(item.Name, "Foot") then
				table.insert(rig.feet, item)
			end
			if item ~= root then
				table.insert(person.parts, item)
			end
		elseif item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			rig.joints[item.Name] = item :: Joint
		elseif item:IsA("LuaSourceContainer") then
			item:Destroy()
		end
	end
	body.Parent = folder
	folder.Parent = Workspace
	return person
end

function People.fade(person: Person, amount: number)
	for _, part in person.parts do
		part.Transparency = amount
		for _, item in part:GetChildren() do
			if item:IsA("Decal") then
				item.Transparency = amount
			end
		end
	end
end

-- Standing still, breathing. offset keeps a crowd from breathing together.
function People.idle(offset: number): Pose
	local breath = math.sin((os.clock() + offset) * 1.8)
	return {
		leftLeg = 0.03,
		rightLeg = -0.03,
		leftKnee = 0.04,
		rightKnee = 0.04,
		leftArm = breath * 0.04,
		rightArm = -breath * 0.04,
		leftElbow = 0.18,
		rightElbow = 0.18,
		spread = 0.06 + breath * 0.02,
		step = 0,
		lean = 0,
		twist = 0,
		nod = breath * 0.02,
		drop = 0.02 + breath * 0.02,
	}
end

-- One moment of walking or running. ahead is 1 when moving forwards, -1 when
-- backing away. side is 1 when stepping right.
function People.stride(phase: number, speed: number, ahead: number, side: number): Pose
	local run = math.clamp((speed - 6) / 14, 0, 1)
	local swing = math.sin(phase) * (0.5 + 0.4 * run) * ahead
	local lift = 0.35 + 0.9 * run
	return {
		leftLeg = swing + 0.1 * run,
		rightLeg = -swing + 0.1 * run,
		-- The knee bends while that leg comes forward.
		leftKnee = 0.12 + math.max(0, math.cos(phase)) * lift,
		rightKnee = 0.12 + math.max(0, -math.cos(phase)) * lift,
		leftArm = -swing * 0.9,
		rightArm = swing * 0.9,
		leftElbow = 0.35 + 1.1 * run,
		rightElbow = 0.35 + 1.1 * run,
		spread = 0.08,
		step = math.sin(phase) * 0.4 * side,
		lean = (0.04 + 0.14 * run) * ahead,
		twist = swing * 0.15,
		nod = 0,
		drop = 0.05 + math.abs(math.sin(phase)) * 0.12,
	}
end

-- How a person's joints sit when their feet are at base.
local function joints(base: CFrame, pose: Pose, scale: number): { [string]: CFrame }
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(Vector3.new(x, y, z) * scale)
	end
	local root = base * at(0, 2.2 - pose.drop, 0)
	local waist = root * CFrame.Angles(-pose.lean, pose.twist, 0)
	local all: { [string]: CFrame } = {
		Root = root,
		Waist = waist,
		Neck = waist * at(0, 2.22, 0) * CFrame.Angles(pose.lean * 0.7 - pose.nod, -pose.twist, 0),
	}
	all.LeftHip = root * at(-0.5, 0, 0) * CFrame.Angles(pose.leftLeg, 0, -pose.step)
	all.RightHip = root * at(0.5, 0, 0) * CFrame.Angles(pose.rightLeg, 0, pose.step)
	all.LeftKnee = all.LeftHip * at(0, -1, 0) * CFrame.Angles(-pose.leftKnee, 0, 0)
	all.RightKnee = all.RightHip * at(0, -1, 0) * CFrame.Angles(-pose.rightKnee, 0, 0)
	all.LeftShoulder = waist * at(-1.42, 1.85, 0) * CFrame.Angles(pose.leftArm, 0, -pose.spread)
	all.RightShoulder = waist * at(1.42, 1.85, 0) * CFrame.Angles(pose.rightArm, 0, pose.spread)
	all.LeftElbow = all.LeftShoulder * at(0, -0.9, 0) * CFrame.Angles(pose.leftElbow, 0, 0)
	all.RightElbow = all.RightShoulder * at(0, -0.9, 0) * CFrame.Angles(pose.rightElbow, 0, 0)
	return all
end

-- The same pose, for the joints of a real avatar
local function bend(rig: Rig, pose: Pose, scale: number)
	local turns: { [string]: CFrame } = {
		Root = CFrame.new(0, -pose.drop * scale, 0),
		Waist = CFrame.Angles(-pose.lean, pose.twist, 0),
		Neck = CFrame.Angles(pose.lean * 0.7 - pose.nod, -pose.twist, 0),
		LeftHip = CFrame.Angles(pose.leftLeg, 0, -pose.step),
		RightHip = CFrame.Angles(pose.rightLeg, 0, pose.step),
		LeftKnee = CFrame.Angles(-pose.leftKnee, 0, 0),
		RightKnee = CFrame.Angles(-pose.rightKnee, 0, 0),
		LeftShoulder = CFrame.Angles(pose.leftArm, 0, -pose.spread),
		RightShoulder = CFrame.Angles(pose.rightArm, 0, pose.spread),
		LeftElbow = CFrame.Angles(pose.leftElbow, 0, 0),
		RightElbow = CFrame.Angles(pose.rightElbow, 0, 0),
	}
	for name, turn in turns do
		local joint = rig.joints[name]
		if joint then
			joint.Transform = turn
		end
	end
end

-- If the lower foot has been under the floor since the last frame, stand taller.
-- Avatars come in every size, so this catches whatever the sums above miss.
local function unsink(rig: Rig, base: CFrame)
	local floor = rig.floor
	rig.floor = if base.UpVector.Y > 0.99 then base.Position.Y else nil
	if not floor or #rig.feet < 2 then
		return
	end
	local lowest = math.huge
	for _, foot in rig.feet do
		lowest = math.min(lowest, foot.Position.Y - foot.Size.Y / 2)
	end
	local under = floor - lowest
	if under > SUNK and under < DEEPEST then
		rig.lift += under * 0.2
	end
end

-- Eases one pose toward another, so nobody snaps between moves.
function People.blend(from: Pose, to: Pose, amount: number): Pose
	local mixed: any = {}
	for name, value in from :: any do
		mixed[name] = value + ((to :: any)[name] - value) * amount
	end
	return mixed
end

-- Collects where every piece goes. People.move then moves them all at once,
-- which is much faster than one at a time.
function People.place(person: Person, base: CFrame, pose: Pose, parts: { BasePart }, places: { CFrame })
	local rig = person.rig
	if rig then
		unsink(rig, base)
		bend(rig, pose, person.scale)
		table.insert(parts, rig.root)
		table.insert(places, base * CFrame.new(0, rig.lift, 0))
		return
	end
	local at = joints(base, pose, person.scale)
	for _, piece in person.pieces do
		table.insert(parts, piece.part)
		table.insert(places, at[piece.joint] * piece.offset)
	end
end

function People.move(parts: { BasePart }, places: { CFrame })
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return People
