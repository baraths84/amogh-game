--!strict
-- Draws what hunts in the Under. The server says where each one is and when it's
-- winding up to lunge. None of them has a face you'd want to see twice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Wilds = require(Shared:WaitForChild("Wilds"))
local Bots = require(script.Parent.Bots)
local Glow = require(script.Parent.Glow)
local People = require(script.Parent.People)
local Sounds = require(script.Parent.Sounds)

local rgb = Color3.fromRGB
local PITCH, RAG, BONE, OLD = rgb(20, 16, 19), rgb(38, 28, 32), rgb(196, 184, 160), rgb(150, 134, 112)
local EMBER, RUST, STEEL = rgb(255, 96, 36), rgb(104, 62, 44), rgb(74, 76, 84)
local FAR = 260
local DROP = 4.7 -- how far its middle is above the water

export type State = { time: number, anger: number, pace: number, seed: number }
export type Piece = { part: BasePart, at: (State) -> CFrame }
type Add = (string, Vector3, Color3, Enum.Material, boolean, (State) -> CFrame) -> BasePart
type Beast = {
	folder: Folder,
	pieces: { Piece },
	size: number,
	head: BasePart,
	tag: BillboardGui,
	fill: Frame,
	position: Vector3,
	yaw: number,
	state: State,
	charging: boolean,
}

local Terrors = {}
local beasts: { [Instance]: Beast } = {}
local turn, move = CFrame.Angles, CFrame.new

-- One part of a body. where says how it hangs from the middle at any moment.
local function adder(folder: Folder, size: number): ({ Piece }, Add)
	local pieces: { Piece } = {}
	return pieces, function(name: string, scale: Vector3, color: Color3, material: Enum.Material, round: boolean, at: (State) -> CFrame): BasePart
		local part = Glow.solid(name, scale * size, color, folder, round)
		part.Material = material
		part.Anchored, part.CanCollide = true, false
		part.CastShadow = material ~= Enum.Material.Neon
		table.insert(pieces, { part = part :: BasePart, at = at })
		return part
	end
end

local CLOTH, STONE, NEON, METAL = Enum.Material.Fabric, Enum.Material.Limestone, Enum.Material.Neon, Enum.Material.CorrodedMetal
local HIDE = Enum.Material.Slate

-- A long skull with a jaw that drops open as it winds up. base is where the head is.
local function skull(add: Add, base: (State) -> CFrame, wide: number): BasePart
	local head = add("Skull", Vector3.new(1.12, 1.3, 1.5) * wide, BONE, STONE, true, base)
	add("Snout", Vector3.new(0.82, 0.6, 1.2) * wide, BONE, STONE, true, function(s: State)
		return base(s) * move(0, -0.22 * wide, -0.85 * wide)
	end)
	add("Jaw", Vector3.new(0.72, 0.24, 1.5) * wide, OLD, STONE, false, function(s: State)
		return base(s) * move(0, -0.52 * wide, -0.2 * wide) * turn(-0.12 - s.anger * 0.75, 0, 0) * move(0, 0, -0.65 * wide)
	end)
	for _, side in { -1, 1 } do
		add("Socket", Vector3.new(0.5, 0.42, 0.3) * wide, PITCH, HIDE, true, function(s: State)
			return base(s) * move(side * 0.34 * wide, 0.1 * wide, -0.68 * wide)
		end)
		add("Eye", Vector3.new(0.2, 0.2, 0.2) * wide, EMBER, NEON, true, function(s: State)
			return base(s) * move(side * 0.34 * wide, 0.1 * wide, -0.82 * wide)
		end)
		for tooth = 1, 4 do
			add("Tooth", Vector3.new(0.1, 0.32, 0.1) * wide, BONE, STONE, false, function(s: State)
				return base(s) * move(side * 0.3 * wide, -0.5 * wide, (-0.4 - tooth * 0.26) * wide) * turn(0, 0, side * 0.12)
			end)
		end
	end
	return head
end

-- Torn cloth that trails behind and sways
local function rags(add: Add, count: number, high: number, long: number, wide: number)
	for i = 1, count do
		local angle = i / count * math.pi * 2
		local reach = long * (0.75 + (i * 37 % 10) / 20)
		local function hang(s: State, along: number): CFrame
			local sway = math.sin(s.time * 1.7 + i * 1.3) * 0.12
			return move(0, high, 0) * turn(0, angle, 0) * move(0, 0, wide) * turn(0.16 + s.pace * 0.3 + sway, 0, 0) * move(0, -reach * along, 0)
		end
		add("Rag", Vector3.new(wide * 0.95, reach * 0.6, 0.12), if i % 2 == 0 then RAG else PITCH, CLOTH, false, function(s: State)
			return hang(s, 0.28)
		end)
		add("RagEnd", Vector3.new(wide * 0.5, reach * 0.55, 0.1), RAG, CLOTH, false, function(s: State)
			return hang(s, 0.7) * turn(math.sin(s.time * 2.3 + i) * 0.2, 0, 0.1)
		end)
	end
end

-- Two long arms that lift before the lunge, with three claws each
local function arms(add: Add, high: number, out: number, long: number, thick: number)
	for _, side in { -1, 1 } do
		local function upper(s: State): CFrame
			return move(side * out, high, 0) * turn(0.5 + s.anger * 1.5 + math.sin(s.time * 1.4 + side) * 0.08, 0, side * (0.45 + s.anger * 0.3))
		end
		local function lower(s: State): CFrame
			return upper(s) * move(0, -long * 0.5, 0) * turn(0.7 - s.anger * 0.5, 0, 0)
		end
		add("Arm", Vector3.new(thick, long * 0.52, thick), PITCH, HIDE, false, function(s: State)
			return upper(s) * move(0, -long * 0.25, 0)
		end)
		add("Forearm", Vector3.new(thick * 0.8, long * 0.55, thick * 0.8), OLD, STONE, false, function(s: State)
			return lower(s) * move(0, -long * 0.26, 0)
		end)
		for claw = -1, 1 do
			add("Claw", Vector3.new(thick * 0.34, long * 0.34, thick * 0.34), BONE, STONE, false, function(s: State)
				return lower(s) * move(claw * thick * 0.45, -long * 0.62, 0) * turn(0.5 - s.anger * 0.7, 0, claw * 0.3)
			end)
		end
	end
end

local BODIES: { [string]: (add: Add) -> BasePart } = {}

-- A skull in a torn hood, drifting low
function BODIES.Gnaw(add: Add): BasePart
	local function middle(s: State): CFrame
		return move(0, -0.4 + math.sin(s.time * 2 + s.seed) * 0.25, 0) * turn(-0.2 - s.pace * 0.3, 0, math.sin(s.time * 1.1) * 0.08)
	end
	add("Chest", Vector3.new(1.7, 2.1, 1.3), PITCH, CLOTH, true, middle)
	add("Hood", Vector3.new(2.1, 2.2, 2.2), RAG, CLOTH, true, function(s: State)
		return middle(s) * move(0, 1.55, 0.2)
	end)
	rags(add, 7, -0.4, 2.6, 0.75)
	arms(add, 0.4, 0.8, 2.9, 0.3)
	return skull(add, function(s: State)
		return middle(s) * move(0, 1.3, -0.5) * turn(-s.anger * 0.25, 0, math.sin(s.time * 0.9 + s.seed) * 0.12)
	end, 0.9)
end

-- Eight legs that barely dent the water, and far too many eyes
function BODIES.Strider(add: Add): BasePart
	local function middle(s: State): CFrame
		return move(0, -1.2 + math.sin(s.time * 3) * 0.08 + s.anger * 0.5, 0) * turn(s.anger * 0.4, 0, 0)
	end
	local head = add("Head", Vector3.new(1.5, 1.1, 1.4), PITCH, HIDE, true, function(s: State)
		return middle(s) * move(0, 0.1, -1.5)
	end)
	add("Belly", Vector3.new(2.3, 1.7, 3.1), PITCH, HIDE, true, function(s: State)
		return middle(s) * move(0, 0.35, 1.3)
	end)
	for i = 1, 5 do -- a row of spines, with something burning between them
		add("Spine", Vector3.new(0.22, 0.9 + i % 2 * 0.4, 0.22), OLD, STONE, false, function(s: State)
			return middle(s) * move(0, 1.3, i * 0.52 - 0.3) * turn(0.5, 0, 0)
		end)
		add("Ember", Vector3.new(0.3, 0.16, 0.3), EMBER, NEON, true, function(s: State)
			return middle(s) * move((i % 2 - 0.5) * 0.9, 1.02, i * 0.5 - 0.2)
		end)
	end
	for i = 0, 5 do
		add("Eye", Vector3.new(0.2, 0.2, 0.14), EMBER, NEON, true, function(s: State)
			return middle(s) * move((i % 3 - 1) * 0.36, 0.22 + i // 3 * 0.26, -2.1 + math.abs(i % 3 - 1) * 0.12)
		end)
	end
	for _, side in { -1, 1 } do
		add("Fang", Vector3.new(0.2, 0.9, 0.2), BONE, STONE, false, function(s: State)
			return middle(s) * move(side * 0.36, -0.5, -2) * turn(0.4 + s.anger * 0.7, 0, side * (0.2 - s.anger * 0.4))
		end)
		for i = 0, 3 do
			local function hip(s: State): CFrame
				local step = math.sin(s.time * 9 + i * math.pi / 2 + side) * 0.24 * s.pace
				local rear = if i == 0 then s.anger * 0.9 else 0 -- the front pair rises
				return middle(s) * move(side * 0.6, 0, i * 0.55 - 1) * turn(0, side * (0.75 - i * 0.5) + step, 0) * turn(0, 0, side * (0.75 + rear))
			end
			add("Thigh", Vector3.new(2.7, 0.24, 0.24), PITCH, HIDE, false, function(s: State)
				return hip(s) * move(side * 1.3, 0, 0)
			end)
			add("Shin", Vector3.new(4.2, 0.17, 0.17), RAG, HIDE, false, function(s: State)
				return hip(s) * move(side * 2.6, 0, 0) * turn(0, 0, -side * 2) * move(side * 2.05, 0, 0)
			end)
		end
	end
	return head
end

-- It carries the bell that calls people down. Antlers, a lantern where its heart was.
function BODIES.Toll(add: Add): BasePart
	local function middle(s: State): CFrame
		return move(0, 0.4 + math.sin(s.time * 1.2) * 0.2, 0) * turn(-0.14 - s.pace * 0.12, 0, math.sin(s.time * 0.7) * 0.05)
	end
	for i = -3, 3 do -- ribs with a light behind them
		if i ~= 0 then
			add("Rib", Vector3.new(0.16, 1.9, 0.2), OLD, STONE, false, function(s: State)
				return middle(s) * move(i * 0.3, 0, -0.62 + math.abs(i) * 0.12) * turn(0.1, 0, i * 0.05)
			end)
		end
	end
	add("Heartlight", Vector3.new(0.9, 1.1, 0.7), EMBER, NEON, true, middle).Transparency = 0.25
	add("Shoulders", Vector3.new(2.9, 1.1, 1.6), RAG, CLOTH, true, function(s: State)
		return middle(s) * move(0, 1.15, 0.1)
	end)
	add("Back", Vector3.new(2.1, 2.4, 0.9), PITCH, CLOTH, true, function(s: State)
		return middle(s) * move(0, 0, 0.5)
	end)
	rags(add, 9, -0.7, 2.9, 0.85)
	arms(add, 1, 1.35, 3.4, 0.36)
	local function face(s: State): CFrame
		return middle(s) * move(0, 2.2, -0.5) * turn(-s.anger * 0.3, math.sin(s.time * 0.6) * 0.15, 0.1)
	end
	for _, side in { -1, 1 } do
		for i = 0, 3 do
			add("Antler", Vector3.new(0.2 - i * 0.03, 1, 0.2 - i * 0.03), OLD, STONE, false, function(s: State)
				return face(s) * move(side * (0.55 + i * 0.36), 0.85 + i * 0.58, 0.2) * turn(0, 0, -side * (0.75 - i * 0.12))
			end)
			add("Tine", Vector3.new(0.12, 0.7, 0.12), OLD, STONE, false, function(s: State)
				return face(s) * move(side * (0.7 + i * 0.3), 1.3 + i * 0.5, 0) * turn(0, 0, side * 0.35)
			end)
		end
	end
	local function hand(s: State): CFrame -- the bell swings from its right side
		return middle(s) * move(1.7, -0.9, -0.9) * turn(0, 0, math.sin(s.time * 1.6) * 0.3)
	end
	add("Bell", Vector3.new(0.9, 0.9, 0.9), RUST, METAL, true, function(s: State)
		return hand(s) * move(0, -0.9, 0)
	end)
	add("BellMouth", Vector3.new(1.1, 0.2, 1.1), RUST, METAL, false, function(s: State)
		return hand(s) * move(0, -1.3, 0)
	end)
	add("BellRope", Vector3.new(0.08, 0.9, 0.08), OLD, CLOTH, false, hand)
	return skull(add, face, 1.05)
end

-- Armor that never got out of the water, and a sword it can still lift
function BODIES.Knight(add: Add): BasePart
	local function middle(s: State): CFrame
		return move(0, 0.2 + math.sin(s.time * 1.4) * 0.12, 0) * turn(-0.1 - s.pace * 0.1, -s.anger * 0.5, 0)
	end
	add("Chest", Vector3.new(2.2, 2, 1.4), STEEL, METAL, true, middle)
	add("Plate", Vector3.new(1.7, 1.3, 0.3), STEEL, METAL, false, function(s: State)
		return middle(s) * move(0, 0.1, -0.62)
	end)
	add("Wound", Vector3.new(0.22, 1.2, 0.12), EMBER, NEON, false, function(s: State)
		return middle(s) * move(0.3, 0.1, -0.79) * turn(0, 0, 0.5)
	end)
	rags(add, 8, -0.7, 2.8, 0.75)
	local function face(s: State): CFrame
		return middle(s) * move(0, 1.75, -0.1) * turn(-s.anger * 0.2, math.sin(s.time * 0.5) * 0.12, 0)
	end
	local helm = add("Helm", Vector3.new(1.3, 1.5, 1.4), STEEL, METAL, true, face)
	add("Visor", Vector3.new(1.1, 0.7, 0.5), PITCH, METAL, false, function(s: State)
		return face(s) * move(0, -0.02, -0.52)
	end)
	add("Slit", Vector3.new(0.86, 0.12, 0.1), EMBER, NEON, false, function(s: State)
		return face(s) * move(0, 0.12, -0.8)
	end)
	for _, side in { -1, 1 } do
		add("Guard", Vector3.new(1.2, 0.8, 1.3), STEEL, METAL, true, function(s: State)
			return middle(s) * move(side * 1.3, 0.85, 0) * turn(0, 0, -side * 0.35)
		end)
		for i = 0, 2 do
			add("Horn", Vector3.new(0.3 - i * 0.08, 0.7, 0.3 - i * 0.08), OLD, STONE, false, function(s: State)
				return face(s) * move(side * (0.66 + i * 0.3), 0.5 + i * 0.42, 0) * turn(0, 0, -side * (1 - i * 0.38))
			end)
		end
	end
	local function grip(s: State): CFrame -- over the shoulder, then down
		return middle(s) * move(1.5, 0.3, -0.2) * turn(-0.9 + s.anger * 2.3, 0, -0.25)
	end
	add("SwordArm", Vector3.new(0.42, 0.42, 1.7), STEEL, METAL, false, function(s: State)
		return grip(s) * move(0, 0, -0.7)
	end)
	add("Hilt", Vector3.new(1.3, 0.25, 0.3), RUST, METAL, false, function(s: State)
		return grip(s) * move(0, 0.4, -1.6)
	end)
	add("Blade", Vector3.new(0.7, 4.4, 0.16), STEEL, METAL, false, function(s: State)
		return grip(s) * move(0, 2.7, -1.6)
	end)
	add("BladeEmber", Vector3.new(0.12, 3.2, 0.2), EMBER, NEON, false, function(s: State)
		return grip(s) * move(0, 2.5, -1.6)
	end)
	add("OffArm", Vector3.new(0.4, 1.9, 0.4), STEEL, METAL, false, function(s: State)
		return middle(s) * move(-1.55, -0.4, -0.2) * turn(0.4, 0, -0.2)
	end)
	return helm
end

-- A tall clerk made of wet pages, with nothing written on its face, and a brush as
-- long as a boat to paint people out of their own stories
function BODIES.Scribe(add: Add): BasePart
	local PAGE, STAIN, VIOLET = rgb(214, 204, 182), rgb(28, 22, 40), rgb(176, 140, 255)
	local function middle(s: State): CFrame
		return move(0, 0.5 + math.sin(s.time * 1.1) * 0.22, 0) * turn(-0.12 - s.pace * 0.14, math.sin(s.time * 0.5) * 0.08 - s.anger * 0.4, 0)
	end
	add("Robe", Vector3.new(1.5, 2.6, 1.1), STAIN, CLOTH, true, middle)
	add("Collar", Vector3.new(1.9, 0.5, 1.4), PAGE, CLOTH, true, function(s: State)
		return middle(s) * move(0, 1.25, 0)
	end)
	for i = 1, 14 do -- pages for a coat, each with a line or two left on it
		local angle, row = i * 2.4, i % 3
		local function sheet(s: State): CFrame
			return middle(s) * turn(0, angle, 0) * move(0, 0.9 - row * 0.95, 0.62 + row * 0.16) * turn(0.22 + math.sin(s.time * 1.9 + i) * 0.1 + s.pace * 0.2, 0, math.sin(i * 1.7) * 0.18)
		end
		add("Page", Vector3.new(0.85, 1.15, 0.05), if i % 4 == 0 then OLD else PAGE, CLOTH, false, sheet)
		add("Writing", Vector3.new(0.55, 0.06, 0.07), STAIN, CLOTH, false, function(s: State)
			return sheet(s) * move(0, 0.25, 0.01)
		end)
		add("Writing", Vector3.new(0.4, 0.06, 0.07), STAIN, CLOTH, false, function(s: State)
			return sheet(s) * move(-0.07, 0.02, 0.01)
		end)
	end
	rags(add, 8, -0.8, 2.8, 0.8)
	local function face(s: State): CFrame
		return middle(s) * move(0, 2.15, -0.2) * turn(-s.anger * 0.25, math.sin(s.time * 0.7) * 0.2, math.sin(s.time * 0.45) * 0.12)
	end
	local head = add("Hood", Vector3.new(1.5, 1.8, 1.4), STAIN, CLOTH, true, face)
	add("Mask", Vector3.new(1.05, 1.4, 0.3), PAGE, STONE, true, function(s: State)
		return face(s) * move(0, 0, -0.62)
	end)
	for side = -1, 1, 2 do -- two strokes where the eyes were painted over
		add("Stroke", Vector3.new(0.34, 0.09, 0.1), STAIN, CLOTH, false, function(s: State)
			return face(s) * move(side * 0.26, 0.16, -0.79) * turn(0, 0, side * -0.2)
		end)
		add("Tear", Vector3.new(0.07, 0.6, 0.08), VIOLET, NEON, false, function(s: State)
			return face(s) * move(side * 0.26, -0.2, -0.77)
		end)
		add("HatPin", Vector3.new(0.1, 1.5, 0.1), OLD, STONE, false, function(s: State)
			return face(s) * move(side * 0.5, 1.05, 0.1) * turn(0, 0, -side * 0.7)
		end)
	end
	add("Hat", Vector3.new(1.9, 0.25, 1.5), STAIN, CLOTH, false, function(s: State)
		return face(s) * move(0, 0.8, 0)
	end)
	local function grip(s: State): CFrame -- swings the brush down as it lunges
		return middle(s) * move(1.25, 0.7, -0.3) * turn(-0.5 + s.anger * 1.9, 0, -0.3)
	end
	add("BrushArm", Vector3.new(0.4, 0.4, 1.7), STAIN, CLOTH, false, function(s: State)
		return grip(s) * move(0, 0, -0.7)
	end)
	add("Handle", Vector3.new(0.2, 5.4, 0.2), RUST, Enum.Material.Wood, false, function(s: State)
		return grip(s) * move(0, 0.9, -1.55)
	end)
	add("Ferrule", Vector3.new(0.44, 0.5, 0.44), OLD, METAL, false, function(s: State)
		return grip(s) * move(0, 3.7, -1.55)
	end)
	add("Bristles", Vector3.new(0.8, 1.3, 0.8), PITCH, HIDE, true, function(s: State)
		return grip(s) * move(0, 4.4, -1.55)
	end)
	add("WetTip", Vector3.new(0.5, 0.7, 0.5), VIOLET, NEON, true, function(s: State)
		return grip(s) * move(0, 5, -1.55)
	end)
	add("OffArm", Vector3.new(0.34, 1.8, 0.34), STAIN, CLOTH, false, function(s: State)
		return middle(s) * move(-1.2, 0.1, -0.3) * turn(0.9 - s.anger * 0.4, 0, -0.35)
	end)
	add("Inkpot", Vector3.new(0.7, 0.7, 0.7), STEEL, METAL, true, function(s: State)
		return middle(s) * move(-1.5, -0.9, -1) * turn(0, 0, math.sin(s.time * 1.5) * 0.2)
	end)
	return head
end

-- Builds one anywhere, for the fights and for the film when you first come down
function Terrors.build(kind: Wilds.Kind, parent: Instance): ({ Piece }, BasePart, Folder)
	local folder = Instance.new("Folder")
	folder.Name = kind.body
	folder.Parent = parent
	local pieces, add = adder(folder, kind.size)
	local head = BODIES[kind.body](add)
	Glow.mist(head, rgb(60, 20, 18), if kind.big then 6 else 3, 2.5 * kind.size)
	return pieces, head, folder
end

function Terrors.state(seed: number): State
	return { time = seed, anger = 0, pace = 0, seed = seed }
end

-- Where every part goes, with its middle at base
function Terrors.place(pieces: { Piece }, size: number, state: State, base: CFrame, parts: { BasePart }, places: { CFrame })
	for _, piece in pieces do
		local at = piece.at(state)
		table.insert(parts, piece.part)
		table.insert(places, base * (at.Rotation + at.Position * size))
	end
end

local function meet(folder: Instance, position: Vector3): Beast?
	local kind = Wilds.Kinds[folder:GetAttribute("Beast") :: string? or ""]
	if not kind then
		return nil
	end
	local pieces, head, body = Terrors.build(kind, Workspace)
	local tag, fill = Bots.bar(kind.name, EMBER, head)
	tag.StudsOffset = Vector3.new(0, 2.2 * kind.size, 0)
	tag.MaxDistance = if kind.big then 120 else 60
	return {
		folder = body,
		pieces = pieces,
		size = kind.size,
		head = head,
		tag = tag,
		fill = fill,
		position = position,
		yaw = 0,
		state = Terrors.state(#body.Name + position.X % 7),
		charging = false,
	}
end

function Terrors.start(gui: Instance)
	local growl = Sounds.phonk("Deep", gui, 0.7)
	local quiet = 0
	local bots = Workspace:WaitForChild("Bots")
	RunService.PreSimulation:Connect(function(elapsed)
		local camera = Workspace.CurrentCamera
		local parts: { BasePart }, places: { CFrame } = {}, {}
		for _, folder in bots:GetChildren() do
			local at = folder:GetAttribute("Position") :: Vector3?
			if folder:GetAttribute("Kind") ~= "Wild" or not at then
				continue
			end
			local close = camera ~= nil and (camera.CFrame.Position - at).Magnitude < FAR
			local known = beasts[folder]
			if not known and close then
				known = meet(folder, at)
				beasts[folder] = known
			end
			if not known then
				continue
			end
			local beast: Beast = known
			local before = beast.position
			beast.position = before:Lerp(at, math.min(1, elapsed * 10))
			local speed = (beast.position - before).Magnitude / math.max(elapsed, 0.001)
			local state = beast.state
			local charging = folder:GetAttribute("Charging") == true
			state.time += elapsed
			state.pace += (math.min(1, speed / 14) - state.pace) * math.min(1, elapsed * 6)
			state.anger += ((if charging then 1 else 0) - state.anger) * math.min(1, elapsed * (if charging then 5 else 9))
			if charging and not beast.charging and os.clock() > quiet then
				quiet = os.clock() + 1.6
				growl()
			end
			beast.charging = charging
			local facing = folder:GetAttribute("Facing") :: Vector3?
			if facing then
				local goal = math.atan2(beast.position.X - facing.X, beast.position.Z - facing.Z)
				beast.yaw += ((goal - beast.yaw + math.pi) % (math.pi * 2) - math.pi) * math.min(1, elapsed * 7)
			end
			local health = (folder:GetAttribute("Health") :: number? or 0) / math.max(1, folder:GetAttribute("MaxHealth") :: number? or 1)
			beast.fill.Size = UDim2.fromScale(math.clamp(health, 0, 1), 1)
			if close then
				local lift = (beast.size - 1) * 1.6 -- the big ones tower over you
				Terrors.place(beast.pieces, beast.size, state, CFrame.new(beast.position + Vector3.new(0, lift, 0)) * CFrame.Angles(0, beast.yaw, 0), parts, places)
			end
		end
		People.move(parts, places)
		for folder, beast in table.clone(beasts) do
			if folder.Parent ~= bots then
				beasts[folder] = nil
				beast.tag:Destroy()
				beast.folder:Destroy()
				if (folder:GetAttribute("Health") :: number? or 0) <= 0 then
					Glow.blast(beast.position, EMBER, beast.size)
					Glow.sparks(beast.position, EMBER, 20, 14)
					Glow.ripple(beast.position - Vector3.new(0, DROP, 0), EMBER, 7 * beast.size, 0.7, nil, 0.4)
				end
			end
		end
	end)
end

return Terrors
