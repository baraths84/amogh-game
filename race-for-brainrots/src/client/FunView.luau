--!strict
-- What Fun.luau on the server decides, on the screen: your bat, the power-ups on the track and
-- what they do, and the special races.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Looks = require(Shared:WaitForChild("Looks"))
local Hud = require(script.Parent.Hud)
local Rig = require(script.Parent.Rig)
local Runner = require(script.Parent.Runner)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent

type Power = { id: number, kind: string, d: number, x: number, rig: Rig.Rig? }

local FunView = {}
FunView.on = false -- has a bat in this race
local SWING = 0.3 -- seconds one swing takes
local folder: Instance
local powers: { [number]: Power } = {}
local ends: { [string]: number } = {} -- until when each power-up works
local bat: Rig.Rig?, golden, giant = nil, false, false
local swungAt, readyAt = -10, 0
local bubble: BasePart?, ring: BasePart? = nil, nil
local oldGravity, oldJump: { human: Humanoid, height: number, power: number }? = nil, nil
local tint: ColorCorrectionEffect? = nil
local trailAt = 0

local function now(): number
	return os.clock()
end

local function glow(name: string, shape: Enum.PartType, size: Vector3, color: Color3, material: Enum.Material, clear: number): BasePart
	local new = Instance.new("Part")
	new.Name = name
	new.Shape = shape
	new.Anchored, new.CanCollide, new.CanTouch, new.CanQuery, new.CastShadow = true, false, false, false, false
	new.Material, new.Color, new.Size, new.Transparency = material, color, size, clear
	new.Parent = folder
	return new
end

local function goldNow(): boolean
	local state = State.now
	return state ~= nil and (state.boosts.bat or 0) - (now() - state.boostsAt) > 0
end

local function dropBat()
	if bat then
		Rig.remove(bat)
		bat = nil
	end
end

local function special(id: string?)
	local one = if id then Config.Special.ById[id] else nil
	if not one then
		return
	end
	local new = Instance.new("ColorCorrectionEffect")
	new.Name = "SpecialRace"
	new.Parent = Lighting
	TweenService:Create(new, TweenInfo.new(1), { TintColor = Color3.new(1, 1, 1):Lerp(one.color, 0.16) }):Play()
	tint = new
	if id == "moon" then
		oldGravity = Workspace.Gravity
		Workspace.Gravity = Config.Special.MoonGravity
		local _, human = Runner.body()
		if human then
			oldJump = { human = human, height = human.JumpHeight, power = human.JumpPower }
			human.JumpHeight, human.JumpPower = Config.Special.MoonJump, math.sqrt(2 * Config.Special.MoonGravity * Config.Special.MoonJump)
		end
	end
	Hud.alert(`{one.name}!`, one.color)
	Hud.toast(one.about, "big")
	Sounds.play("Win", 1, 1.1)
end

-- info is what the server sent when the race began
function FunView.begin(info: any, where: Instance)
	FunView.stop()
	folder = where
	FunView.on = info.bat == true
	for _, one in info.powers or {} do
		powers[one.id] = { id = one.id, kind = one.kind, d = one.d, x = one.x, rig = nil } :: any
	end
	Hud.bat(FunView.on)
	special(info.special)
end

function FunView.stop()
	FunView.on = false
	for _, one in powers do
		if one.rig then
			Rig.remove(one.rig)
		end
	end
	table.clear(powers)
	table.clear(ends)
	dropBat()
	for _, one in { bubble, ring } do
		(one :: BasePart):Destroy()
	end
	bubble, ring = nil, nil
	if tint then
		tint:Destroy()
		tint = nil
	end
	if oldGravity then
		Workspace.Gravity = oldGravity
		oldGravity = nil
	end
	if oldJump then
		oldJump.human.JumpHeight, oldJump.human.JumpPower = oldJump.height, oldJump.power
		oldJump = nil
	end
	Hud.bat(false)
	Hud.powers({})
end

function FunView.add(new: { any })
	for _, one in new do
		powers[one.id] = { id = one.id, kind = one.kind, d = one.d, x = one.x, rig = nil } :: any
	end
end

-- Ran through one. Gives back where it was and what it is.
function FunView.take(id: number, kind: string): (Vector3?, any)
	local rules, one = Config.Powers.ById[kind], powers[id]
	ends[kind] = now() + rules.seconds
	if kind == "turbo" then
		Runner.turboUntil = ends[kind]
	end
	Sounds.play("Boost", 1, 1.1)
	Sounds.play("Pop", 1, 1.3)
	if not one then
		return nil, rules
	end
	powers[id] = nil
	if one.rig then
		Rig.remove(one.rig)
	end
	return Vector3.new(one.x, 4, -one.d), rules
end

function FunView.shieldGone()
	ends.shield = 0
end

function FunView.swing()
	if not FunView.on or not Runner.racing or Runner.held or Runner.flying or now() < readyAt then
		return
	end
	swungAt = now()
	readyAt = now() + (if goldNow() then Config.Bat.GoldWait else Config.Bat.Wait)
	Sounds.play("Whoosh", 0.7, if (ends.giant or 0) > now() then 0.8 else 1.35)
	Ask:FireServer("bat")
end

-- Whether there's a power-up in front of them
function FunView.ahead(d: number, far: number): boolean
	for _, one in powers do
		if one.d > d + 15 and one.d < d + far then
			return true
		end
	end
	return false
end

-- 0 to 1: how far the bat is ready again
function FunView.ready(): number
	local wait = if goldNow() then Config.Bat.GoldWait else Config.Bat.Wait
	return math.clamp(1 - (readyAt - now()) / wait, 0, 1)
end

-- A bat drawn along Y with its handle at the bottom, at 0
function FunView.makeBat(gold: boolean, size: number): Rig.Rig
	return Rig.new(Looks.get(if gold then "goldenbat" else "woodbat"), folder, size)
end

-- Where a bat is while it is swung: from behind the right shoulder all the way round to the left.
-- share goes from 0 to 1.
function FunView.sweep(body: CFrame, share: number, out: number): CFrame
	local ease = 1 - (1 - share) ^ 3
	return body * CFrame.Angles(0, math.rad(-120 + ease * 250), 0) * CFrame.new(0, 0.2, -out) * CFrame.Angles(math.rad(-86), 0, 0)
end

local function drawBat(root: BasePart)
	local gold, big = goldNow(), (ends.giant or 0) > now()
	if bat and (golden ~= gold or giant ~= big) then
		dropBat()
	end
	if not bat then
		golden, giant = gold, big
		bat = FunView.makeBat(gold, if big then 2.7 else 1)
	end
	local since = (now() - swungAt) / SWING
	local at: CFrame
	if since < 1 then
		at = FunView.sweep(root.CFrame, since, 1.6)
	else -- on the back, handle over the right shoulder
		at = root.CFrame * CFrame.new(0.9, 1.5, 0.95) * CFrame.Angles(0, 0, math.rad(148))
	end
	Rig.pose(bat :: Rig.Rig, at, {})
end

local function drawPowers(d: number, time: number)
	for _, one in powers do
		local gap = one.d - d
		if gap < 230 and gap > -30 then
			local rig = one.rig
			if not rig then
				local new = Rig.new(Looks.get("pow_" .. one.kind), folder, 1.35)
				local rules = Config.Powers.ById[one.kind]
				local tag = Instance.new("BillboardGui")
				tag.Name = "Tag"
				tag.Size, tag.StudsOffsetWorldSpace = UDim2.fromScale(9, 1.7), Vector3.new(0, 9.2, 0)
				tag.LightInfluence, tag.MaxDistance = 0, 170
				local label = Ui.text("Words", rules.name, UDim2.new(), UDim2.fromScale(1, 1), 30, tag, rules.color)
				label.TextScaled = true
				tag.Parent = new.spot
				rig, one.rig = new, new
			end
			Rig.pose(rig :: Rig.Rig, CFrame.new(one.x, 1.1 + math.sin(time * 2.4 + one.id) * 0.5, -one.d) * CFrame.Angles(0, time * 1.8 + one.id, 0), {})
		elseif one.rig then
			Rig.remove(one.rig)
			one.rig = nil
		end
	end
end

-- Every frame of a race
function FunView.draw(root: BasePart, time: number)
	if not FunView.on then
		return
	end
	drawBat(root)
	drawPowers(-root.Position.Z, time)
	local clock = now()
	local list: { { name: string, color: Color3, left: number } } = {}
	for _, one in Config.Powers.List do
		local left = (ends[one.id] or 0) - clock
		if left > 0 then
			table.insert(list, { name = one.name, color = one.color, left = left })
		end
	end
	Hud.powers(list)
	local shield, magnet = (ends.shield or 0) > clock, (ends.magnet or 0) > clock
	if shield and not bubble then
		bubble = glow("Shield", Enum.PartType.Ball, Vector3.new(9, 9, 9), Config.Powers.ById.shield.color, Enum.Material.ForceField, 0)
	elseif not shield and bubble then
		bubble:Destroy()
		bubble = nil
	end
	if bubble then
		bubble.CFrame = root.CFrame
	end
	if magnet and not ring then
		ring = glow("Magnet", Enum.PartType.Cylinder, Vector3.new(0.12, 1, 1), Config.Powers.ById.magnet.color, Enum.Material.Neon, 0.7)
	elseif not magnet and ring then
		ring:Destroy()
		ring = nil
	end
	if ring then -- closes in on them, over and over
		local wide = Config.Powers.Pull * 2 * (1 - clock * 1.3 % 1)
		ring.Size = Vector3.new(0.12, wide, wide)
		ring.CFrame = CFrame.new(root.Position.X, 0.3, root.Position.Z) * CFrame.Angles(0, 0, math.pi / 2)
	end
	if clock < Runner.turboUntil and clock > trailAt and Runner.speed > 0 then -- little flames behind them
		trailAt = clock + 0.06
		local puff = glow("Flame", Enum.PartType.Ball, Vector3.new(1.7, 1.7, 1.7), if math.random() < 0.5 then Color3.fromRGB(255, 146, 44) else Color3.fromRGB(255, 220, 66), Enum.Material.Neon, 0.1)
		puff.Position = root.Position - Vector3.new(math.random() - 0.5, 2.2, 0) - root.CFrame.LookVector * 1.4
		TweenService:Create(puff, TweenInfo.new(0.4), { Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 }):Play()
		task.delay(0.42, function()
			puff:Destroy()
		end)
	end
end

function FunView.start()
	Hud.onButton.Bat = FunView.swing
	UserInputService.InputBegan:Connect(function(input, used)
		if not used and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonX) then
			FunView.swing()
		end
	end)
	Players.LocalPlayer.CharacterAdded:Connect(function()
		oldJump = nil -- a new body jumps as usual
	end)
end

return FunView
