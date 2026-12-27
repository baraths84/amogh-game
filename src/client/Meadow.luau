--!strict
-- Blades of grass that grow around you and sway in the wind. Only the ones near
-- you exist, so a phone can keep up.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local GAP = 2.4 -- studs between tufts
local BLADES = 5
local PATCH = 13 -- about how wide a patch of long grass is
local FLOWERS = { Color3.fromRGB(250, 240, 214), Color3.fromRGB(240, 146, 122), Color3.fromRGB(246, 196, 92) }
local RADIUS = if UserInputService.TouchEnabled then 21 else 36
local SWAY_RADIUS = 20
local LOOKS_PER_STEP = 90 -- how many new spots to check at once

type Clump = { blades: { BasePart }, homes: { CFrame }, at: Vector3 }

local map = Workspace:WaitForChild("Map")
local mapOnly = RaycastParams.new()
mapOnly.FilterType = Enum.RaycastFilterType.Include
mapOnly.FilterDescendantsInstances = { map }

local Meadow = {}
local folder: Folder
local clumps: { [string]: Clump } = {}
local bare: { [string]: boolean } = {} -- spots with a path or a wall on them
local spare: { BasePart } = {}
local spareAt = CFrame.new(0, -400, 0)
local height = 0

local function blade(): BasePart
	local old = table.remove(spare)
	if old then
		return old
	end
	local new = Instance.new("WedgePart")
	new.Name = "GrassBlade"
	new.Anchored = true
	new.CanCollide = false
	new.CanQuery = false
	new.CanTouch = false
	new.CastShadow = false
	new.Material = Enum.Material.SmoothPlastic
	new.Parent = folder
	return new
end

local function grow(key: string, x: number, z: number)
	-- Long grass grows in patches, thick in the middle, with open ground between
	local thick = math.noise(x / PATCH, z / PATCH, 4.7)
	if thick < 0.08 then
		bare[key] = true
		return
	end
	local random = Random.new(x * 73 + z * 9151)
	local spot = Vector3.new(x + random:NextNumber(-1.2, 1.2), height + 5, z + random:NextNumber(-1.2, 1.2))
	local hit = Workspace:Raycast(spot, Vector3.new(0, -14, 0), mapOnly)
	if not hit or hit.Instance.Name ~= "Grass" or hit.Normal.Y < 0.9 or hit.Material ~= Enum.Material.Grass then
		bare[key] = true
		return
	end
	local color = (hit.Instance :: BasePart).Color
	local clump: Clump = { blades = {}, homes = {}, at = hit.Position }
	local lush = math.min(1, 0.45 + thick * 1.6)
	local heading = random:NextNumber(0, 6.28) -- the whole tuft leans one way
	local flower = random:NextNumber() < 0.05
	for i = 1, BLADES do
		local spread = (i - 3) * 0.24
		local tall = random:NextNumber(1.1, 1.9) * lush * (1 - math.abs(spread) * 0.7)
		local new = blade()
		new.Size = Vector3.new(0.08, tall, random:NextNumber(0.16, 0.26))
		new.Color = color:Lerp(if i % 2 == 0 then Color3.fromRGB(196, 200, 104) else Color3.fromRGB(70, 110, 60), random:NextNumber(0.1, 0.38))
		if flower and i == 3 then -- one bud on a taller stem
			new.Size = Vector3.new(0.3, 0.3, 0.3)
			new.Color = FLOWERS[random:NextInteger(1, #FLOWERS)]
			tall = 3.4 * lush
		end
		local home = CFrame.new(hit.Position)
			* CFrame.Angles(0, heading + random:NextNumber(-0.4, 0.4), 0)
			* CFrame.new(0, 0, spread * 0.8)
			* CFrame.Angles(spread * 1.1 + 0.12, 0, 0)
			* CFrame.new(0, tall / 2 - 0.05, 0)
		new.CFrame = home
		clump.blades[i], clump.homes[i] = new, home
	end
	clumps[key] = clump
end

-- Grows what's now in reach, and puts away what isn't.
local function refresh(at: Vector3)
	if math.abs(at.Y - height) > 6 then
		height = at.Y -- on an island at another height
		table.clear(bare)
	end
	local parts, places = {}, {}
	for key, clump in clumps do
		if (clump.at - at).Magnitude > RADIUS + 5 then
			for _, part in clump.blades do
				table.insert(spare, part)
				table.insert(parts, part)
				table.insert(places, spareAt)
			end
			clumps[key] = nil
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local looks = 0
	local steps = math.ceil(RADIUS / GAP)
	local middleX, middleZ = math.round(at.X / GAP), math.round(at.Z / GAP)
	for ring = 0, steps do -- closest first
		for i = -ring, ring do
			for j = -ring, ring do
				if math.max(math.abs(i), math.abs(j)) ~= ring or i * i + j * j > steps * steps then
					continue
				end
				local x, z = (middleX + i) * GAP, (middleZ + j) * GAP
				local key = `{x},{z}`
				if not clumps[key] and not bare[key] then
					grow(key, x, z)
					looks += 1
					if looks >= LOOKS_PER_STEP then
						return
					end
				end
			end
		end
	end
end

local function sway(at: Vector3)
	local now = os.clock()
	local parts, places = {}, {}
	for _, clump in clumps do
		local away = clump.at - at
		if away.Magnitude < SWAY_RADIUS then
			local wind = math.sin(now * 1.7 + clump.at.X * 0.22 + clump.at.Z * 0.15) * 0.13
			-- It bends away from your feet.
			local flat = Vector3.new(away.X, 0, away.Z)
			local push = if flat.Magnitude < 2.6 and flat.Magnitude > 0.05 then flat.Unit * (2.6 - flat.Magnitude) * 0.32 else Vector3.zero
			local bend = CFrame.new(clump.at) * CFrame.Angles(push.Z + wind * 0.6, 0, -push.X - wind) * CFrame.new(-clump.at)
			for i, part in clump.blades do
				table.insert(parts, part)
				table.insert(places, bend * clump.homes[i])
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Meadow.start()
	folder = Instance.new("Folder")
	folder.Name = "Meadow"
	folder.Parent = Workspace
	local nextRefresh, nextSway = 0, 0
	RunService.PreSimulation:Connect(function()
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return
		end
		local now = os.clock()
		if now >= nextRefresh then
			nextRefresh = now + 0.2
			refresh(root.Position)
		end
		if now >= nextSway then
			nextSway = now + 0.04
			sway(root.Position)
		end
	end)
end

return Meadow
