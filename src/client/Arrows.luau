--!strict
-- Arrows that show the way: a trail of them along the ground, and a big one
-- bobbing over the place you're going.
local Workspace = game:GetService("Workspace")
local Glow = require(script.Parent.Glow)

local COLOR = Color3.fromRGB(255, 200, 70)
local COUNT = 8
local SPACING = 4
local HIDDEN = CFrame.new(0, -500, 0)

local Arrows = {}
local folder: Folder? = nil
local trail: { { BasePart } } = {}
local marker: { BasePart } = {}

local function bar(name: string, size: Vector3, parent: Instance): BasePart
	local new = Glow.hidden(name, parent)
	new.Size = size
	new.Color = COLOR
	new.Material = Enum.Material.Neon
	new.Transparency = 0.15
	return new
end

local function build()
	local new = Instance.new("Folder")
	new.Name = "GuideArrows"
	for i = 1, COUNT do
		trail[i] = { bar("Trail", Vector3.new(0.5, 0.12, 1.9), new), bar("Trail", Vector3.new(0.5, 0.12, 1.9), new) }
	end
	marker = {
		bar("Marker", Vector3.new(0.7, 2.4, 0.7), new),
		bar("Marker", Vector3.new(0.7, 2.2, 0.7), new),
		bar("Marker", Vector3.new(0.7, 2.2, 0.7), new),
	}
	new.Parent = Workspace
	folder = new
end

function Arrows.hide()
	if folder then
		folder:Destroy()
		folder = nil
		table.clear(trail)
		table.clear(marker)
	end
end

-- Where you'd be after walking this far along the points, and which way you'd face
local function along(points: { Vector3 }, distance: number): (Vector3?, Vector3)
	for i = 1, #points - 1 do
		local step = points[i + 1] - points[i]
		local length = step.Magnitude
		if length > 0.01 then
			if distance <= length then
				return points[i] + step * (distance / length), step * (1 / length)
			end
			distance -= length
		end
	end
	return nil, Vector3.zero
end

-- Call every frame. points starts at the player. over is what the big arrow points at.
function Arrows.update(points: { Vector3 }, over: Vector3?)
	if not folder then
		build()
	end
	local now = os.clock()
	for i, pair in trail do
		local at, facing = along(points, 4 + (i - 1) * SPACING + now * 5 % SPACING)
		if at then
			local where = CFrame.lookAt(at, at + facing)
			pair[1].CFrame = where * CFrame.new(-0.6, 0, 0) * CFrame.Angles(0, -math.pi / 4, 0)
			pair[2].CFrame = where * CFrame.new(0.6, 0, 0) * CFrame.Angles(0, math.pi / 4, 0)
		else
			pair[1].CFrame = HIDDEN
			pair[2].CFrame = HIDDEN
		end
	end
	if over then
		local where = CFrame.new(over + Vector3.new(0, math.sin(now * 3.5) * 0.6, 0)) * CFrame.Angles(0, now * 1.5, 0)
		marker[1].CFrame = where * CFrame.new(0, 1.6, 0)
		marker[2].CFrame = where * CFrame.new(-0.65, 0.7, 0) * CFrame.Angles(0, 0, math.rad(40))
		marker[3].CFrame = where * CFrame.new(0.65, 0.7, 0) * CFrame.Angles(0, 0, math.rad(-40))
	else
		for _, piece in marker do
			piece.CFrame = HIDDEN
		end
	end
end

return Arrows
