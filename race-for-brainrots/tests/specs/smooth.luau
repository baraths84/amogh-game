-- The smooth brainrots: found after the import, however Studio names and turns them, with their new
-- names; and everything else still has its old look.
local function model(workspace, name, id, zero, bare)
	local top = Instance.new("Model", name)
	local mesh = Instance.new("MeshPart", "BR_" .. id)
	mesh.Size, mesh.CFrame = Vector3.new(2, 3, 2), CFrame.new(50, 10, 50)
	if bare then mesh.TextureID = "rbxassetid://1" else
		local skin = Instance.new("SurfaceAppearance", "SurfaceAppearance")
		skin.Color = Color3.new(1, 1, 1)
		skin.Parent = mesh
	end
	top.zero = CFrame.new(50, 10, 50 + zero)
	mesh.Parent = top
	top.Parent = workspace
end
local w = newWorld({}, { friends = 3, studio = true, before = function(workspace)
	model(workspace, "BR_frog", "frog", -1)
	model(workspace, "BR_taxi_Node", "taxi", 1)
	model(workspace, "Whatever", "sock", 0, true)
	model(workspace, "Frog tree", "nothing", 0)
end })
local p = w.join(7)
w.client(p)
w.run(2)
local storage = w.service("ReplicatedStorage")
local folder = storage:FindFirstChild("SmoothBrainrots")
check("three brainrots were imported", folder and #folder:GetChildren() == 3)
check("the import is gone from the map", not w.workspace:FindFirstChild("BR_frog") and not w.workspace:FindFirstChild("Whatever"))
check("anything else stays", w.workspace:FindFirstChild("Frog tree") ~= nil)
check("Studio turned one of them around", folder.taxi:GetAttribute("Backwards") == true and folder.frog:GetAttribute("Backwards") == false and folder.sock:GetAttribute("Backwards") == false)
local Looks, Kinds, Rig = w.shared("Looks"), w.shared("Brainrots"), w.screen("Rig")
check("a new name", Kinds.ById.frog.name == "Re Rospone Primo" and string.find(Kinds.ById["frog+lava"].name, "Re Rospone Primo") ~= nil)
check("without a model, the old name", Kinds.ById.duck.name == "Paperella Ombrella")
check("one piece instead of many", #Looks.get("frog").pieces == 1 and #Looks.get("duck").pieces > 5)
local place = Looks.get("frog").pieces[1].place
check("it stands on the ground", near(place.Position.Y, Looks.get("frog").pieces[1].size.Y / 2, 0.001))
check("it looks ahead", place.LookVector.Z > 0.99 and Looks.get("taxi").pieces[1].place.LookVector.Z < -0.99)
local plain = Looks.get("frog")
for _, id in { "frog+lava", "frog~royal", "frog+golden~sahur", "sock+prisma" } do
	local look = Looks.get(id)
	check(id .. " wears something", #look.pieces > 3 and look.height == Looks.get(string.match(id, "^%l+")).height)
end
check("a mutation colors it", Looks.get("frog+lava").pieces[1].color ~= plain.pieces[1].color)
local parent = Instance.new("Folder")
local rig = Rig.new(Looks.get("frog+lava"), parent, 2)
local mesh = rig.folder:FindFirstChildOfClass("MeshPart")
check("its picture takes the color", mesh.SurfaceAppearance.Color == Looks.get("frog+lava").pieces[1].color)
check("the one to copy stays white", folder.frog.SurfaceAppearance.Color.G == 1)
check("scaled", near(mesh.Size.Y, plain.pieces[1].size.Y * 2, 0.01))
local other = Rig.new(Looks.get("sock+lava"), parent, 1)
Rig.ground(other, CFrame.new(), 3)
check("or it gets the color over it", other.line.FillTransparency < 1 and other.tint ~= nil)
for _, kind in Kinds.List do
	local fit = Looks.fit(kind.id, 6, 8)
	check(kind.id .. " fits", fit > 0 and fit < 5)
end

-- Many of them in one file, as art/smooth/together.py makes them, and Studio may turn it around
for _, turn in { 0, math.pi } do
	local Shapes
	local w2 = newWorld({}, { friends = 1, studio = true, before = function(workspace, game)
		local ids = {}
		for id in w.shared("Shapes") do table.insert(ids, id) end
		table.sort(ids)
		Shapes = w.shared("Shapes")
		for part = 0, 3 do
			local top = Instance.new("Model", "brainrots-" .. part + 1 .. "-of-4")
			for i = part * 25, part * 25 + 24 do
				local shape = Shapes[ids[i + 1]]
				local node, mesh = Instance.new("Model", "BR_" .. ids[i + 1] .. "_Node"), Instance.new("MeshPart", "BR_" .. ids[i + 1])
				mesh.Size = shape.size * 3 -- it may also come in bigger
				-- Turned around: everything stands on the other side, and the axes of a mesh stay those of the world
				local at = CFrame.Angles(0, turn, 0) * ((Vector3.new(i % 10 * 8, 0, i // 10 * 8) + shape.middle + Vector3.new(0, 0, 1)) * 3)
				mesh.CFrame = CFrame.new(at + Vector3.new(40, 9, -70))
				mesh.Parent = node
				node.Parent = top
			end
			top.Parent = workspace
		end
	end })
	local folder2 = w2.service("ReplicatedStorage"):FindFirstChild("SmoothBrainrots")
	check("all 100 come out of four files", folder2 and #folder2:GetChildren() == 100)
	local right = 0
	for _, one in folder2:GetChildren() do right += if one:GetAttribute("Backwards") == (turn ~= 0) then 1 else 0 end
	check("and it knows which way each one looks (" .. right .. ")", right == 100)
end

-- The file itself has them all inside
do
	local w3 = newWorld({}, { friends = 1, before = function(_, game)
		local ready = Instance.new("Folder", "SmoothFiles")
		for id, shape in w.shared("Shapes") do
			local mesh = Instance.new("MeshPart", "BR_" .. id)
			mesh.Size = shape.size
			mesh:SetAttribute("Backwards", true)
			mesh.Parent = ready
		end
		ready.Parent = game:GetService("ReplicatedStorage")
	end })
	local p3 = w3.join(7) w3.client(p3) w3.run(2)
	local folder3 = w3.service("ReplicatedStorage"):FindFirstChild("SmoothBrainrots")
	check("all 100 are there without an import", #folder3:GetChildren() == 100 and folder3.frog:GetAttribute("Backwards") == true)
	check("the ones they came from are gone", not w3.service("ReplicatedStorage"):FindFirstChild("SmoothFiles"))
	check("and used", #w3.shared("Looks").get("frog").pieces == 1 and w3.shared("Looks").get("frog").pieces[1].place.LookVector.Z < -0.99)
	local pieces = w3.shared("Looks").get("duck").pieces
	check("every one of them", #pieces == 1)
end
