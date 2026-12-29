--!strict
-- The hole that the rainbow egg makes in your roof, with pieces flying around, and mending it.
-- Only on your own screen: the real roof stays where it is, so nobody can get hurt or stuck.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plots = require(Shared:WaitForChild("Plots"))

local RoofView = {}
RoofView.Hole = Vector3.new(0, 0, 4) -- where the egg comes through, in the base
local HALF, FLY, MEND = 6.5, 3, 0.4
local broken: { folder: Folder, roof: BasePart }? = nil

local function roofOf(plot: number): BasePart?
	local bases = Workspace:FindFirstChild("Bases")
	local base = bases and bases:FindFirstChild(`Base{plot}`)
	local roof = base and base:FindFirstChild("Roof")
	-- With more floors the egg would have to break those too, so then it lands outside
	if roof and roof:IsA("BasePart") and (Plots.place(plot):PointToObjectSpace(roof.Position)).Y < Plots.FloorTop + Plots.FloorHeight + 1 then
		return roof
	end
	return nil
end

function RoofView.has(plot: number): boolean
	return roofOf(plot) ~= nil
end

local function piece(like: BasePart, size: Vector3, at: CFrame, parent: Instance): Part
	local new = Instance.new("Part")
	new.Name = "RoofPiece"
	new.Anchored, new.CanCollide, new.CanTouch, new.CanQuery, new.CastShadow = true, false, false, false, false
	new.Size, new.CFrame = size, at
	new.Color, new.Material = like.Color, like.Material
	if new.Material == Enum.Material.Plastic then
		for _, side in { "TopSurface", "BottomSurface", "LeftSurface", "RightSurface", "FrontSurface", "BackSurface" } do
			(new :: any)[side] = Enum.SurfaceType.Studs
		end
	end
	new.Parent = parent
	return new
end

-- Puts everything back at once
function RoofView.reset()
	local old = broken
	if old then
		broken = nil
		old.folder:Destroy()
		old.roof.Transparency = 0
	end
end

function RoofView.smash(plot: number)
	local roof = roofOf(plot)
	if not roof or broken then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "BrokenRoof"
	local mine = { folder = folder, roof = roof }
	broken = mine
	local at, size = roof.CFrame, roof.Size
	local z = RoofView.Hole.Z
	local side = size.X / 2 - HALF
	for _, s in { -1, 1 } do
		piece(roof, Vector3.new(side, size.Y, size.Z), at * CFrame.new(s * (HALF + side / 2), 0, 0), folder)
		local long = size.Z / 2 - HALF - s * z
		piece(roof, Vector3.new(HALF * 2, size.Y, long), at * CFrame.new(0, 0, z + s * (HALF + long / 2)), folder)
	end
	for i = 0, 15 do -- a rough edge, bent down a little
		local turn = i / 16 * math.pi * 2
		local reach = HALF / math.max(math.abs(math.cos(turn)), math.abs(math.sin(turn)))
		local wide = 2.6 + i * 7 % 5 * 0.5
		piece(roof, Vector3.new(wide, size.Y * 0.9, 2.4 + i * 3 % 4 * 0.6), at * CFrame.new(math.cos(turn) * reach, -0.25, z + math.sin(turn) * reach) * CFrame.Angles(0, -turn + i % 3 * 0.5, 0) * CFrame.Angles(0, 0, -0.22 - i % 3 * 0.1), folder)
	end
	local bits: { { part: Part, go: Vector3, turn: number, size: Vector3 } } = {}
	local from = at * CFrame.new(0, 0, z)
	for i = 1, 26 do
		local much = Vector3.new(1.2 + i % 4 * 0.6, 0.9, 1 + i % 3 * 0.7)
		local turn, fast = i * 2.4, 5 + i * 5 % 9
		bits[i] = { part = piece(roof, much, from, folder), go = Vector3.new(math.cos(turn) * fast, if i % 3 == 0 then 16 + i % 5 * 3 else -4 - i % 4 * 3, math.sin(turn) * fast), turn = turn, size = much }
	end
	folder.Parent = Workspace
	roof.Transparency = 1
	local drop = from.Position.Y - (Plots.place(plot).Position.Y + Plots.FloorTop)
	local time = 0
	local loop: RBXScriptConnection
	loop = RunService.PreRender:Connect(function(dt)
		time += dt
		if broken ~= mine then
			loop:Disconnect()
			return
		end
		for _, bit in bits do
			if time >= FLY then
				bit.part:Destroy()
			else
				local fall = math.max(-drop + bit.size.Y / 2, bit.go.Y * time - 45 * time * time)
				local lies = fall <= -drop + bit.size.Y / 2
				local still = (bit.go.Y + math.sqrt(math.max(0, bit.go.Y * bit.go.Y + 180 * drop))) / 90 -- when it gets to the floor
				local moved = math.min(time, still)
				bit.part.CFrame = CFrame.new(from.Position + Vector3.new(bit.go.X * moved, fall, bit.go.Z * moved)) * CFrame.Angles(if lies then 0 else time * 5, bit.turn, if lies then 0 else time * 4)
				bit.part.Transparency = math.clamp((time - FLY + 0.6) / 0.6, 0, 1)
			end
		end
		if time >= FLY then
			loop:Disconnect()
		end
	end)
end

-- A new piece drops into the hole
function RoofView.mend()
	local mine = broken
	if not mine then
		return
	end
	local lid = piece(mine.roof, Vector3.new(HALF * 2 + 0.2, mine.roof.Size.Y, HALF * 2 + 0.2), mine.roof.CFrame, mine.folder)
	local time = 0
	local loop: RBXScriptConnection
	loop = RunService.PreRender:Connect(function(dt)
		if broken ~= mine then
			loop:Disconnect()
			return
		end
		time += dt
		local share = math.min(1, time / MEND)
		lid.CFrame = mine.roof.CFrame * CFrame.new(0, 24 * (1 - share * share), RoofView.Hole.Z)
		if share == 1 then
			loop:Disconnect()
			RoofView.reset()
		end
	end)
end

return RoofView
