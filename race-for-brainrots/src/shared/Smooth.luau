--!strict
-- The smooth brainrots that were imported into Studio. The server picks them up from wherever the
-- Importer left them in the Workspace and puts them where every screen can copy them. A brainrot
-- that isn't there keeps the look and the name it always had, so the game works without any.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shapes = require(script.Parent:WaitForChild("Shapes"))
local Brainrots = require(script.Parent:WaitForChild("Brainrots"))

local Smooth = {}
local FOLDER, MARK = "SmoothBrainrots", "BR_"
local INSIDE = "SmoothFiles" -- the ones that came with this file. Another name, so no screen takes them too early.
local FORWARD = 1 -- pack.py moved every model this much forward
local GAP, ROW = 8, 10 -- together.py puts them in rows of ten, this far apart
local models: { [string]: MeshPart } = {}

-- Studio may turn a file around when it imports it. The middle of the model lies in front of the
-- file's own zero point, which the Importer keeps as the pivot, so that shows which side is the front.
local function backwards(mesh: MeshPart, top: Instance, id: string): boolean
	local shape = Shapes[id]
	local zero = mesh.CFrame:PointToObjectSpace((top :: PVInstance):GetPivot().Position).Z / math.max(mesh.Size.Y, 0.001)
	local away = (shape.middle.Z + FORWARD) / shape.size.Y
	return math.abs(zero) > math.abs(away) * 0.5 and zero > 0
end

-- A file with many of them (together.py): they stand in the order of their names, so where another
-- one of the same file stands, seen from this one, shows if the file was turned around.
local order: { [string]: number } = {}
local function turned(mesh: BasePart, id: string, other: BasePart, otherId: string): boolean
	if next(order) == nil then
		local ids = {}
		for name in Shapes do
			table.insert(ids, name)
		end
		table.sort(ids)
		for i, name in ids do
			order[name] = i - 1
		end
	end
	local a, b = order[id], order[otherId]
	local wide = (b % ROW - a % ROW) * GAP + Shapes[otherId].middle.X - Shapes[id].middle.X
	local deep = (b // ROW - a // ROW) * GAP + Shapes[otherId].middle.Z - Shapes[id].middle.Z
	local way = mesh.CFrame:VectorToObjectSpace(other.Position - mesh.Position)
	return way.X * wide + way.Z * deep < 0
end

-- Server: finds them. Studio may add something to the name, such as BR_frog_Node.
function Smooth.gather(places: { Instance }): number
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	local count, old = 0, ReplicatedStorage:FindFirstChild(INSIDE)
	for _, place in if old then { old :: Instance, table.unpack(places) } else places do
		for _, top in place:GetChildren() do
			local inside = top:GetDescendants()
			table.insert(inside, 1, top)
			local here: { { mesh: MeshPart, id: string } } = {}
			for _, one in inside do
				if one:IsA("MeshPart") then
					local at: Instance?, id = one, nil :: string?
					while at and at ~= place and not id do
						local name = string.match(at.Name, "^" .. MARK .. "(%l+)")
						id = if name and Shapes[name] then name else nil
						at = at.Parent
					end
					if id then
						table.insert(here, { mesh = one :: MeshPart, id = id })
					end
				end
			end
			for i, one in here do
				if not folder:FindFirstChild(one.id) then
					local copy = (one.mesh :: any):Clone() :: MeshPart
					local known = one.mesh:GetAttribute("Backwards")
					if known == nil then
						local other = here[if i == 1 then #here else 1]
						known = if #here > 1 and other.id ~= one.id then turned(one.mesh, one.id, other.mesh, other.id) else backwards(one.mesh, top, one.id)
					end
					copy:SetAttribute("Backwards", known)
					copy.Name = one.id
					copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery, copy.CastShadow = true, false, false, false, false
					copy.Parent = folder
					count += 1
				end
			end
			if #here > 0 and place ~= old then
				top:Destroy()
			end
		end
	end
	if old then
		old:Destroy()
	end
	folder:SetAttribute("Count", count) -- so screens know when all of them have arrived
	folder.Parent = ReplicatedStorage
	return count
end

-- Server and screens, once the folder is there: they get their new names too
function Smooth.start()
	local folder = ReplicatedStorage:WaitForChild(FOLDER, 20)
	local late = os.clock() + 15
	while folder and #folder:GetChildren() < ((folder:GetAttribute("Count") or 0) :: number) and os.clock() < late do
		task.wait(0.1)
	end
	for _, one in if folder then folder:GetChildren() else {} do
		local kind = rawget(Brainrots.ById, one.Name) :: Brainrots.Kind?
		if kind and Shapes[one.Name] then
			models[one.Name] = one :: MeshPart
			kind.name = Shapes[one.Name].name
		end
	end
end

function Smooth.get(id: string): MeshPart?
	return models[id]
end

return Smooth
