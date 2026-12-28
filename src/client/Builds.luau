--!strict
-- The rebirth islands start as bare rock. Each rebirth gets one of them built,
-- and you watch it happen: the first time you come near, every piece flies in.
-- It's only on your own screen, because each player is at their own rebirth.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Glow = require(script.Parent.Glow)
local Panels = require(script.Parent.Panels)
local Sounds = require(script.Parent.Sounds)

local NEAR = 62
local SECONDS = 3.2 -- for the whole island
local DUST = Color3.fromRGB(240, 220, 190)

local player = Players.LocalPlayer
local Builds = {}

type Piece = { item: Instance, home: Instance, goal: CFrame?, far: number }
type Island = { rebirths: number, center: Vector3, pieces: { Piece } }

-- What's always there: the floor, the sign, and the landmark you can see from afar
local function always(item: Instance): boolean
	return item.Name == "Base" or item.Name == "FloatingSign" or item.Name == "Landmark"
end

local function takeDown(folder: Instance, center: Vector3): { Piece }
	local pieces: { Piece } = {}
	for _, item in folder:GetChildren() do
		if always(item) then
			continue
		end
		local goal = if item:IsA("BasePart") then item.CFrame else nil
		local far = if goal then (goal.Position - center).Magnitude + goal.Position.Y - center.Y else 0
		table.insert(pieces, { item = item, home = folder, goal = goal, far = far })
		item.Parent = nil
	end
	table.sort(pieces, function(a: Piece, b: Piece) -- from the middle out, and from the floor up
		return a.far < b.far
	end)
	return pieces
end

local function build(island: Island)
	local thud, win = Sounds.phonk("Thud", Workspace), Sounds.phonk("Drop", Workspace)
	local each = SECONDS / math.max(1, #island.pieces)
	local owed, beat = 0, 0
	for i, piece in island.pieces do
		local item, goal = piece.item, piece.goal
		item.Parent = piece.home
		if goal and item:IsA("BasePart") then
			local out = goal.Position - island.center
			item.CFrame = CFrame.new(goal.Position + Vector3.new(out.X * 0.8, 18 + math.random() * 22, out.Z * 0.8)) * CFrame.Angles(math.random() * 3, math.random() * 3, 0)
			TweenService:Create(item, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0), { CFrame = goal }):Play()
		end
		owed += each
		if owed > 0.05 then
			beat += 1
			if beat % 6 == 0 then
				thud()
				Glow.ripple(if goal then goal.Position else island.center, DUST, 5, 0.6, nil, 0.5)
			end
			task.wait(owed)
			owed = 0
		end
		if i == #island.pieces then
			task.wait(0.7)
		end
	end
	for _, piece in island.pieces do -- exactly where they belong, whatever happened to the tweens
		if piece.goal and piece.item:IsA("BasePart") then
			piece.item.CFrame = piece.goal
		end
	end
	win()
	Glow.ripple(island.center - Vector3.new(0, 7.5, 0), Color3.fromRGB(255, 214, 120), 24, 1.6)
end

function Builds.start()
	local map = Workspace:WaitForChild("Map")
	local arenas, zones = map:WaitForChild("Arenas", 30), map:WaitForChild("Zones")
	if not arenas then
		return
	end
	while not player:GetAttribute("Loaded") do
		player:GetAttributeChangedSignal("Loaded"):Wait()
	end
	local waiting: { Island } = {}
	for _, arena in Config.Arenas do
		local folder, zone = arenas:FindFirstChild(arena.zone), zones:FindFirstChild(arena.zone)
		if arena.rebirths > Panels.stat("Rebirths") and folder and zone and zone:IsA("BasePart") then
			table.insert(waiting, { rebirths = arena.rebirths, center = zone.Position, pieces = takeDown(folder, zone.Position) })
		end
	end
	while #waiting > 0 do
		task.wait(0.5)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local island = waiting[1]
		if root and root:IsA("BasePart") and Panels.stat("Rebirths") >= island.rebirths and (root.Position - island.center).Magnitude < NEAR then
			table.remove(waiting, 1)
			build(island)
		end
	end
end

return Builds
