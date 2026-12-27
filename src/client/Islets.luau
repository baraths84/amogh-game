--!strict
-- How the small islands look to you: the chest's lid, a glow on the next sky
-- ring, the targets, and the scrolls, blossoms and bells far out. What they pay is in src/server/Islets.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Places = require(Shared:WaitForChild("Islets"))
local Glow = require(script.Parent.Glow)
local Kairo = require(script.Parent.Kairo)
local Panels = require(script.Parent.Panels)
local Sounds = require(script.Parent.Sounds)

local GOLD = Color3.fromRGB(255, 206, 110)
local SEEN = 220 -- from farther off, nothing is drawn
local PULSE = 1.1

local player = Players.LocalPlayer
local popRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PopTarget") :: RemoteEvent
local Islets = {}
local hit: (() -> ())? = nil

local function near(place: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - place).Magnitude < SEEN
end

-- One line for the screen while you're in the middle of something
function Islets.status(): string?
	local now = Workspace:GetServerTimeNow()
	local ringUntil = player:GetAttribute("RingUntil") :: number?
	local rangeUntil = player:GetAttribute("RangeUntil") :: number?
	local shrineUntil = player:GetAttribute("ShrineUntil") :: number? or 0
	if ringUntil then
		return `SKY RINGS {player:GetAttribute("Ring") or 0}/{Places.RingCount}   {math.max(0, math.ceil(ringUntil - now))}s`
	elseif rangeUntil then
		return `TARGETS {player:GetAttribute("Hits") or 0}   {math.max(0, math.ceil(rangeUntil - now))}s`
	elseif shrineUntil > now then
		return `SHRINE {Config.ShrineBoost}x {math.ceil(shrineUntil - now)}s`
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and (root.Position - Places.Range).Magnitude < 15 then
		return "TAP ANY TARGET TO START"
	end
	return nil
end

local function chest()
	local lids = {}
	for _, piece in Workspace:WaitForChild("Map"):WaitForChild("Islets"):GetChildren() do
		if piece:IsA("BasePart") and string.sub(piece.Name, 1, 8) == "ChestLid" then
			table.insert(lids, { part = piece, home = piece.CFrame })
		end
	end
	-- The lid turns on the hinge along its back edge.
	local hinge = CFrame.new(Places.Chest + Vector3.new(0, 3.2, 0)) * CFrame.Angles(0, math.rad(-67), 0) * CFrame.new(0, 0, -1.5)
	local open: boolean? = nil
	return function()
		local ready = os.time() >= (player:GetAttribute("ChestAt") :: number? or 0) + Config.ChestSeconds
		if open == not ready then
			return
		end
		local first = open == nil
		open = not ready
		local swing = hinge * CFrame.Angles(if ready then 0 else math.rad(-75), 0, 0) * hinge:Inverse()
		for _, lid in lids do
			TweenService:Create(lid.part, TweenInfo.new(0.5, Enum.EasingStyle.Back), { CFrame = swing * lid.home }):Play()
		end
		if not ready and not first then
			Glow.sparks(Places.Chest + Vector3.new(0, 4, 0), GOLD, 30, 18)
		end
	end
end

local function islands(): Instance
	return Workspace:WaitForChild("Map"):WaitForChild("Islets")
end

-- Every target can be tapped to start a round. The lit one glows gold.
local function targets()
	local boards: { Model } = {}
	for number = 1, Places.TargetCount do
		local board = islands():WaitForChild("Target" .. number) :: Model
		boards[number] = board
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 60
		click.Parent = board
		click.MouseClick:Connect(function()
			local lit = player:GetAttribute("Target")
			popRemote:FireServer(number)
			if lit == number then
				Glow.sparks(Places.target(number), GOLD, 22, 18)
				if hit then
					hit()
				end
			end
		end)
	end
	local glow = Instance.new("Highlight")
	glow.FillColor = GOLD
	glow.FillTransparency = 0.25
	glow.OutlineColor = Color3.new(1, 1, 1)
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Enabled = false
	glow.Parent = islands()
	return function()
		local number = player:GetAttribute("Target") :: number?
		glow.Adornee = if number then boards[number] else nil
		glow.Enabled = number ~= nil
	end
end

-- The scrolls you've found and the blossoms you've picked today are gone for you.
local function finds()
	local pieces: { [string]: { { part: BasePart, faint: number } } } = {}
	for _, part in islands():GetChildren() do
		local kind = string.match(part.Name, "^(%a+)%d+$")
		if part:IsA("BasePart") and (kind == "Scroll" or kind == "Blossom") then
			pieces[part.Name] = pieces[part.Name] or {}
			table.insert(pieces[part.Name], { part = part, faint = part.Transparency })
		end
	end
	local function show(name: string, seen: boolean)
		for _, piece in pieces[name] or {} do
			piece.part.Transparency = if seen then piece.faint else 1
		end
	end
	local known: { [number]: boolean }? = nil
	return function()
		if not player:GetAttribute("Loaded") then
			return
		end
		local today = os.time() // 86400
		local before = known
		local now: { [number]: boolean } = {}
		for number, place in Places.Sky do
			now[number] = Panels.has("Scrolls", tostring(number))
			show("Scroll" .. number, not now[number])
			show("Blossom" .. number, Panels.count("Blossoms", tostring(number)) < today)
			if before and now[number] and not before[number] then
				Glow.sparks(place + Vector3.new(0, 4, 0), GOLD, 30, 18)
				Kairo.say(`The scroll says: "{Places.Scrolls[number]}"`)
			end
		end
		known = now
	end
end

local function bells()
	local ring = Sounds.phonk("Win", Workspace)
	player:GetAttributeChangedSignal("BellAt"):Connect(function()
		local number = player:GetAttribute("Bell") :: number?
		local bell = number and islands():FindFirstChild("Bell" .. number)
		if bell and bell:IsA("BasePart") then
			ring()
			Glow.ripple(bell.Position, GOLD, 12, 1.2, nil, 0.5)
			Glow.ripple(bell.Position, GOLD, 7, 0.8, nil, 0.4)
		end
	end)
end

-- The sky rings are only there for people who can fly: the first one marks the
-- start, and the rest appear once you're in the air.
local function rings()
	local hoops: { { BasePart } } = {}
	for number = 1, Places.RingCount do
		hoops[number] = {}
	end
	for _, part in islands():GetChildren() do
		local number = tonumber(string.match(part.Name, "^SkyRing(%d+)$"))
		if number and part:IsA("BasePart") then
			table.insert(hoops[number], part)
		end
	end
	local function draw()
		local flying = player:GetAttribute("Flying") == true or player:GetAttribute("RingUntil") ~= nil
		local able = Panels.stat("Aura") >= Config.FlyAura
		local done = Panels.stat("Ring")
		for number, parts in hoops do
			local shown = able and (number == 1 or flying) and number > done
			for _, part in parts do
				part.Transparency = if shown then 0 else 1
			end
		end
	end
	for _, name in { "Flying", "RingUntil", "Ring", "Loaded" } do
		player:GetAttributeChangedSignal(name):Connect(draw)
	end
	player:GetAttributeChangedSignal("Aura"):Connect(function()
		if math.abs(Panels.stat("Aura") - Config.FlyAura) < 60 then
			draw()
		end
	end)
	draw()
end

function Islets.start()
	rings()
	hit = Sounds.phonk("Win", Workspace)
	local lid, draw = chest(), targets()
	player:GetAttributeChangedSignal("Target"):Connect(draw)
	local look = finds()
	for _, attribute in { "Loaded", "Scrolls", "Blossoms" } do
		player:GetAttributeChangedSignal(attribute):Connect(look)
	end
	look()
	bells()
	task.spawn(function()
		while true do
			task.wait(PULSE)
			lid()
			local lit = player:GetAttribute("Target") :: number?
			if lit and near(Places.target(lit)) then
				local at = Places.target(lit)
				Glow.ripple(at, GOLD, 3.4, 0.9, (at - Places.Range - Vector3.new(0, at.Y - Places.Range.Y, 0)).Unit, 0.35)
			end
			local next = (player:GetAttribute("Ring") :: number? or 0) + 1
			if next <= Places.RingCount and player:GetAttribute("Flying") and near(Places.ring(next)) then
				Glow.ripple(Places.ring(next), GOLD, Places.RingRadius, PULSE, Places.ringFacing(next), 0.55)
			end
		end
	end)
end

return Islets
