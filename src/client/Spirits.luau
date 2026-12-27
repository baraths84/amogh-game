--!strict
-- The life around the Spirit Tree: wisps that fly through its branches, little
-- spirits that watch you meditate, and gold sparkles under the leaves. Petals drift past you everywhere.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Glow = require(script.Parent.Glow)
local People = require(script.Parent.People)

local PETAL = Color3.fromRGB(255, 178, 196)
local TEAL, GOLD, LEAF = Color3.fromRGB(110, 232, 220), Color3.fromRGB(255, 214, 120), Color3.fromRGB(120, 190, 120)
local INK = Color3.fromRGB(28, 52, 60)
local VIEW_DISTANCE = 230
local WISPS, SPIRITS = 6, 5

type Spirit = { angle: number, out: number, pieces: { { part: BasePart, offset: CFrame } } }

local Spirits = {}

local function drifting(anchor: BasePart, color: Color3, rate: number, size: number)
	local new = Glow.motes(anchor, color, rate)
	new.EmissionDirection = Enum.NormalId.Bottom
	new.Size = NumberSequence.new(size)
	new.Lifetime = NumberRange.new(7, 11)
	new.Speed = NumberRange.new(1.5, 3)
	new.SpreadAngle = Vector2.new(35, 35)
	new.RotSpeed = NumberRange.new(-60, 60)
end

local function buildSpirit(index: number, folder: Instance): Spirit
	local spirit: Spirit = { angle = index * math.pi * 2 / SPIRITS + 0.4, out = 19 + index % 2 * 3, pieces = {} }
	local function add(size: number, faint: number, color: Color3, x: number, y: number, z: number)
		local part = Glow.shell(color, size, faint, folder)
		part.Name = "Spirit"
		table.insert(spirit.pieces, { part = part, offset = CFrame.new(x, y, z) })
	end
	add(1.5, 0.25, TEAL, 0, 0, 0)
	add(2.3, 0.82, TEAL, 0, 0, 0)
	add(0.9, 0.35, TEAL, 0.1, -0.85, 0.15)
	add(0.5, 0.45, TEAL, -0.1, -1.4, 0.3)
	add(0.24, 0, INK, -0.3, 0.1, -0.68)
	add(0.24, 0, INK, 0.3, 0.1, -0.68)
	return spirit
end

function Spirits.start()
	local heart = Workspace:WaitForChild("Map"):WaitForChild("SpiritTree"):WaitForChild("SpiritHeart") :: BasePart
	local middle = heart.Position
	local floor = middle.Y - 22
	local folder = Instance.new("Folder")
	folder.Name = "Spirits"
	local wisps, spirits = {}, {}
	for i = 1, WISPS do
		table.insert(wisps, Glow.orb(if i % 3 == 0 then GOLD else TEAL, folder, 0.9, 1.3))
	end
	for i = 1, SPIRITS do
		table.insert(spirits, buildSpirit(i, folder))
	end
	local leaves = Glow.hidden("Leaves", folder)
	leaves.Size = Vector3.new(50, 1, 50)
	leaves.CFrame = CFrame.new(middle + Vector3.new(0, 8, 0))
	local few = if UserInputService.TouchEnabled then 0.5 else 1
	drifting(leaves, GOLD, 10 * few, 0.5)
	drifting(leaves, LEAF, 6 * few, 0.7)
	local petals = Glow.hidden("Petals", folder)
	petals.Size = Vector3.new(70, 1, 70)
	drifting(petals, PETAL, 9 * few, 0.4)
	folder.Parent = Workspace

	RunService.PreSimulation:Connect(function()
		local camera = Workspace.CurrentCamera
		if camera then
			petals.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 16, 0))
		end
		if not camera or (camera.CFrame.Position - middle).Magnitude > VIEW_DISTANCE then
			return
		end
		local now = os.clock()
		local parts, places = {}, {}
		for i, wisp in wisps do
			local angle = now * (0.35 + i * 0.03) * (if i % 2 == 0 then 1 else -1) + i * 2.1
			local out = 13 + math.sin(now * 0.4 + i * 1.7) * 6
			table.insert(parts, wisp)
			table.insert(places, CFrame.new(middle.X + math.cos(angle) * out, floor + 13 + math.sin(now * 0.55 + i * 2.4) * 8, middle.Z + math.sin(angle) * out))
		end
		for i, spirit in spirits do
			local angle = spirit.angle + math.sin(now * 0.2 + i) * 0.25
			local at = Vector3.new(middle.X + math.cos(angle) * spirit.out, floor + 3 + math.sin(now * 1.1 + i * 1.9) * 0.5, middle.Z + math.sin(angle) * spirit.out)
			local eyes = camera.CFrame.Position
			local base = CFrame.lookAt(at, Vector3.new(eyes.X, at.Y, eyes.Z + 0.01)) * CFrame.Angles(0, 0, math.sin(now * 0.9 + i) * 0.14)
			for _, piece in spirit.pieces do
				table.insert(parts, piece.part)
				table.insert(places, base * piece.offset)
			end
		end
		People.move(parts, places)
	end)
end

return Spirits
