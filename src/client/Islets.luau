--!strict
-- How the small islands look to you: the chest's lid, a glow on the next sky
-- ring, and the targets. What they pay is in src/server/Islets.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Places = require(Shared:WaitForChild("Islets"))
local Glow = require(script.Parent.Glow)
local Sounds = require(script.Parent.Sounds)

local GOLD = Color3.fromRGB(255, 206, 110)
local TARGET = Color3.fromRGB(255, 150, 110)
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

local function targets()
	local shown: BasePart? = nil
	return function()
		if shown then
			shown:Destroy()
			shown = nil
		end
		local number = player:GetAttribute("Target") :: number?
		if not number then
			return
		end
		local at = Places.target(number)
		local ball = Glow.solid("Target", Vector3.new(3, 3, 3), TARGET, Workspace, true)
		ball.CFrame = CFrame.new(at)
		ball.CanQuery = true
		local band = Glow.solid("TargetBand", Vector3.new(3.2, 0.5, 3.2), Color3.fromRGB(255, 244, 224), ball, true)
		band.CFrame = ball.CFrame
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 60
		click.Parent = ball
		click.MouseClick:Connect(function()
			popRemote:FireServer(number)
			Glow.sparks(at, TARGET, 16, 16)
			if hit then
				hit()
			end
		end)
		shown = ball
	end
end

function Islets.start()
	hit = Sounds.phonkHit(Workspace)
	local lid, draw = chest(), targets()
	player:GetAttributeChangedSignal("Target"):Connect(draw)
	task.spawn(function()
		while true do
			task.wait(PULSE)
			lid()
			local next = (player:GetAttribute("Ring") :: number? or 0) + 1
			if next <= Places.RingCount and player:GetAttribute("Flying") and near(Places.ring(next)) then
				Glow.ripple(Places.ring(next), GOLD, Places.RingRadius, PULSE, Places.ringFacing(next), 0.55)
			end
		end
	end)
end

return Islets
