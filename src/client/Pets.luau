--!strict
-- Draws the spirit pets: the ones following players, and the ones you haven't
-- found yet, waiting at their spots.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local List = require(Shared:WaitForChild("Pets"))
local Glow = require(script.Parent.Glow)

type Piece = { part: BasePart, offset: CFrame, wiggle: number }
type Body = { folder: Folder, pet: List.Pet, pieces: { Piece }, eyes: { BasePart }, at: Vector3, yaw: number, seed: number, hopAt: number, gains: number }

local VIEW_DISTANCE = 130
local INK, WHITE = Color3.fromRGB(26, 22, 44), Color3.new(1, 1, 1)

local player = Players.LocalPlayer
local Pets = {}
local following: { [Player]: Body } = {}
local waiting: { [string]: Body } = {}

local function add(body: Body, size: Vector3, color: Color3, offset: CFrame, wiggle: number?, neon: boolean?): BasePart
	local part = Glow.solid("Spirit", size, color, body.folder, true)
	if neon then
		part.Material = Enum.Material.Neon
	end
	table.insert(body.pieces, { part = part, offset = offset, wiggle = wiggle or 0 })
	return part
end

-- What makes each one itself. Forward is -Z.
local FEATURES: { [string]: (Body, Color3, Color3) -> () } = {
	sprout = function(body, _, accent) -- two leaves on a stem
		add(body, Vector3.new(0.12, 0.5, 0.12), accent, CFrame.new(0, 0.85, 0), 0.1)
		for _, side in { -1, 1 } do
			add(body, Vector3.new(0.9, 0.14, 0.45), accent, CFrame.new(side * 0.42, 1.12, 0) * CFrame.Angles(0, 0, side * 0.45), 0.18)
		end
	end,
	puff = function(body, color, accent) -- a little cloud
		for i, at in { Vector3.new(-0.62, -0.1, 0.1), Vector3.new(0.62, -0.1, 0.1), Vector3.new(0, 0.5, 0.2), Vector3.new(0.05, -0.05, 0.62) } do
			add(body, Vector3.new(0.95, 0.85, 0.95), if i == 3 then color:Lerp(accent, 0.25) else color, CFrame.new(at), 0.03)
		end
	end,
	cinder = function(body, color, accent) -- a flame on its head
		add(body, Vector3.new(0.75, 0.9, 0.7), accent, CFrame.new(0, 0.75, 0.05), 0.12, true)
		add(body, Vector3.new(0.5, 0.95, 0.5), color, CFrame.new(0.04, 1.05, 0.05), 0.2, true)
		add(body, Vector3.new(0.24, 0.6, 0.24), Color3.fromRGB(255, 232, 150), CFrame.new(-0.04, 1.4, 0.05), 0.3, true)
	end,
	ripple = function(body, color, accent) -- fins and a tail, with a drop on top
		for _, side in { -1, 1 } do
			add(body, Vector3.new(0.8, 0.14, 0.5), accent, CFrame.new(side * 0.85, -0.05, 0.1) * CFrame.Angles(0, side * 0.4, side * -0.35), 0.3)
		end
		add(body, Vector3.new(0.5, 0.4, 0.9), color, CFrame.new(0, -0.1, 0.85), 0.15)
		add(body, Vector3.new(0.14, 0.75, 0.6), accent, CFrame.new(0, 0, 1.35), 0.35)
		add(body, Vector3.new(0.3, 0.45, 0.3), color:Lerp(WHITE, 0.4), CFrame.new(0, 0.95, 0), 0.1, true)
	end,
	volt = function(body, color, accent) -- a tiny storm: curled feelers, and sparks at its sides
		for _, side in { -1, 1 } do
			for i = 1, 3 do
				add(body, Vector3.new(0.13, 0.34, 0.13), color, CFrame.new(side * (0.22 + i * 0.13), 0.58 + i * 0.2, -0.1) * CFrame.Angles(0, 0, side * -0.35 * i), 0.06)
			end
			add(body, Vector3.new(0.32, 0.32, 0.32), accent, CFrame.new(side * 0.8, 1.24, -0.1), 0, true)
			for i, tilt in { 0.7, -0.7, 0.7 } do
				add(body, Vector3.new(0.1, 0.42, 0.1), accent, CFrame.new(side * 1.15, 0.5 - i * 0.27, 0) * CFrame.Angles(0, 0, tilt), 0.1, true)
			end
		end
		add(body, Vector3.new(1.75, 0.3, 1.65), color:Lerp(INK, 0.35), CFrame.new(0, 0.42, 0.05), 0.02) -- a dark cloud for a hat
	end,
	luna = function(body, color, accent) -- long soft ears and a crescent moon
		for _, side in { -1, 1 } do
			add(body, Vector3.new(0.36, 1.35, 0.26), color, CFrame.new(side * 0.36, 1.05, 0.1) * CFrame.Angles(0.25, 0, side * -0.2), 0.14)
		end
		for i = -2, 2 do
			local angle = i * 0.62
			local thick = 0.24 - math.abs(i) * 0.05
			add(body, Vector3.new(thick, 0.34, thick), Color3.fromRGB(255, 240, 180), CFrame.new(math.cos(angle) * 0.42 - 0.2, 2.1 + math.sin(angle) * 0.42, 0) * CFrame.Angles(0, 0, angle), 0, true)
		end
		add(body, Vector3.new(0.45, 0.45, 0.45), accent, CFrame.new(0, -0.15, 0.75), 0.1)
	end,
	nova = function(body, color, accent) -- a star, with a comet's tail
		for i = 0, 4 do
			local angle = math.pi / 2 + i * math.pi * 2 / 5
			add(body, Vector3.new(0.9, 0.42, 0.34), color, CFrame.new(math.cos(angle) * 0.72, math.sin(angle) * 0.72, 0.1) * CFrame.Angles(0, 0, angle), 0.04, true)
		end
		for i = 1, 4 do
			add(body, Vector3.new(0.6 - i * 0.11, 0.6 - i * 0.11, 0.6 - i * 0.11), color:Lerp(accent, i / 4), CFrame.new(0, 0.05 * i, 0.4 + i * 0.42), 0.2, true)
		end
	end,
}

local function build(pet: List.Pet, at: Vector3, near: boolean): Body
	local folder = Instance.new("Folder")
	folder.Name = "Pet_" .. pet.id
	local body: Body = { folder = folder, pet = pet, pieces = {}, eyes = {}, at = at, yaw = 0, seed = math.random() * 6, hopAt = -10, gains = 0 }
	local main = add(body, Vector3.new(1.5, 1.35, 1.4), pet.color, CFrame.new())
	add(body, Vector3.new(0.95, 0.7, 0.3), pet.color:Lerp(WHITE, 0.45), CFrame.new(0, -0.22, -0.58))
	for _, side in { -1, 1 } do
		table.insert(body.eyes, add(body, Vector3.new(0.22, 0.32, 0.14), INK, CFrame.new(side * 0.3, 0.12, -0.66)))
		add(body, Vector3.new(0.09, 0.09, 0.06), WHITE, CFrame.new(side * 0.3 + 0.04, 0.2, -0.74), 0, true)
		add(body, Vector3.new(0.22, 0.12, 0.08), Color3.fromRGB(255, 150, 160), CFrame.new(side * 0.5, -0.08, -0.6))
		add(body, Vector3.new(0.3, 0.24, 0.36), pet.accent, CFrame.new(side * 0.35, -0.68, -0.1), 0.08)
	end
	FEATURES[pet.id](body, pet.color, pet.accent)
	if near then
		Glow.motes(main, pet.color:Lerp(WHITE, 0.3), 3)
	end
	folder.Parent = Workspace
	return body
end

local function place(body: Body, at: Vector3, yaw: number, parts: { BasePart }, places: { CFrame })
	local now = os.clock() + body.seed
	local hop = math.clamp((os.clock() - body.hopAt) / 0.5, 0, 1)
	local lift = math.sin(now * 2.4) * 0.22 + math.sin(hop * math.pi) * 1.3
	local base = CFrame.new(at + Vector3.new(0, lift, 0))
		* CFrame.Angles(0, yaw + (if hop < 1 then hop * math.pi * 2 else 0), 0)
		* CFrame.Angles(math.sin(now * 1.7) * 0.05, 0, math.sin(now * 1.3) * 0.06)
	for i, piece in body.pieces do
		table.insert(parts, piece.part)
		table.insert(places, base * piece.offset * CFrame.Angles(0, 0, math.sin(now * 5 + i) * piece.wiggle))
	end
	local shut = now % 3.4 < 0.13
	for _, eye in body.eyes do
		eye.Size = Vector3.new(0.22, if shut then 0.05 else 0.32, 0.14)
	end
end

local function update(elapsed: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local parts: { BasePart }, places: { CFrame } = {}, {}
	for _, who in Players:GetPlayers() do
		local pet = List.find(who:GetAttribute("Pet") :: string? or "")
		local root = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
		local body = following[who]
		local wanted = pet ~= nil
			and root ~= nil
			and root:IsA("BasePart")
			and who:GetAttribute("Station") == nil -- out of the way of the workout screen
			and (camera.CFrame.Position - root.Position).Magnitude < VIEW_DISTANCE
		if body and (not wanted or body.pet ~= pet) then
			body.folder:Destroy()
			following[who] = nil
			body = nil
		end
		if wanted and pet and root and root:IsA("BasePart") then
			local goal = (root.CFrame * CFrame.new(2.8, 1.3, 2.4)).Position
			local mine = body or build(pet, goal, who == player)
			following[who] = mine
			if (mine.at - goal).Magnitude > 40 then
				mine.at = goal
			end
			local step = (goal - mine.at) * math.min(1, elapsed * 5)
			mine.at += step
			-- It looks where it's going, or the way you face.
			local look = if step.Magnitude > elapsed * 3 then step else root.CFrame.LookVector
			local turn = (math.atan2(-look.X, -look.Z) - mine.yaw + math.pi) % (2 * math.pi) - math.pi
			mine.yaw += turn * math.min(1, elapsed * 7)
			local gains = math.floor(who:GetAttribute("Aura") :: number? or 0) + (who:GetAttribute("Knockouts") :: number? or 0)
			if gains > mine.gains and os.clock() - mine.hopAt > 3 then
				mine.hopAt = os.clock() -- a happy little spin
			end
			mine.gains = gains
			place(mine, mine.at, mine.yaw, parts, places)
		end
	end
	local owned = "," .. (player:GetAttribute("Owned") :: string? or "") .. ","
	for _, pet in List.List do
		local at = pet.at
		local body = waiting[pet.id]
		local wanted = at ~= nil
			and player:GetAttribute("Loaded") == true
			and not string.find(owned, "," .. List.key(pet) .. ",", 1, true)
			and (camera.CFrame.Position - at).Magnitude < VIEW_DISTANCE
		if body and not wanted then
			Glow.sparks(body.at, pet.color, 24, 18)
			body.folder:Destroy()
			waiting[pet.id] = nil
		elseif wanted and at then
			local mine = body or build(pet, at, true)
			waiting[pet.id] = mine
			local toward = camera.CFrame.Position - at
			place(mine, at, math.atan2(-toward.X, -toward.Z), parts, places)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Pets.start()
	RunService.PreSimulation:Connect(update)
	Players.PlayerRemoving:Connect(function(who)
		if following[who] then
			following[who].folder:Destroy()
			following[who] = nil
		end
	end)
end

return Pets
