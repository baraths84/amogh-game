--!strict
-- Draws Stoneheart, a giant of mossy stone: asleep on its island, awake and
-- fighting, and where each of its attacks is about to land.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Glow = require(script.Parent.Glow)
local Sounds = require(script.Parent.Sounds)

local rgb = Color3.fromRGB
local STONE, DARK, MOSS = rgb(134, 124, 136), rgb(92, 84, 102), rgb(104, 150, 84)
local AWAKE, ASLEEP, DANGER = rgb(255, 176, 70), rgb(70, 140, 140), rgb(255, 96, 64)
local VIEW_DISTANCE = 330
local HIP = 9.4
local FLOOR = 0.62

-- Angles for each bone. Positive swings an arm or leg forward.
type Pose = {
	drop: number, lean: number, twist: number, nod: number,
	leftArm: number, rightArm: number, spread: number, elbow: number,
	leftLeg: number, rightLeg: number, leftKnee: number, rightKnee: number,
}
type Piece = { part: BasePart, bone: string, offset: CFrame }

local SLEEP: Pose = {
	drop = 5.2, lean = -0.5, twist = 0, nod = -0.55,
	leftArm = 0.75, rightArm = 0.75, spread = 0.12, elbow = 0.7,
	leftLeg = 1.5, rightLeg = 1.5, leftKnee = -1.35, rightKnee = -1.35,
}

local map = Workspace:WaitForChild("Map")
local zone = map:WaitForChild("Zones"):WaitForChild("Guardian") :: BasePart
local center = Vector3.new(zone.Position.X, 1.1, zone.Position.Z)

local Guardian = {}
local folder: Folder? = nil
local pieces: { Piece } = {}
local lights: { BasePart } = {}
local pose = table.clone(SLEEP)
local yaw = -math.pi / 2 -- facing the bridge
local action, actionAt, actionSeconds = "", 0, 1
local lit = false
local lastHealth = 1
local hitAt = 0
local thud: () -> ()

local function add(bone: string, size: Vector3, offset: CFrame, color: Color3, kind: string?)
	local part = Glow.solid("Stoneheart", size, color, folder :: Folder, kind == "round")
	if kind == "light" then
		part.Material = Enum.Material.Neon
		table.insert(lights, part)
	else
		part.Material = if color == MOSS then Enum.Material.Grass else Enum.Material.Slate
		part.CastShadow = true
	end
	table.insert(pieces, { part = part, bone = bone, offset = offset })
end

local function build()
	local new = Instance.new("Folder")
	new.Name = "Stoneheart"
	folder = new
	local at, turn = CFrame.new, CFrame.Angles
	-- Body
	add("torso", Vector3.new(6.4, 3.4, 4.4), at(0, 0.8, 0), DARK)
	add("torso", Vector3.new(9.6, 5.4, 5.6), at(0, 5, 0) * turn(0.05, 0, 0.03), STONE)
	add("torso", Vector3.new(7, 2.4, 5), at(0.3, 8, 0.4) * turn(0.1, 0, -0.05), STONE)
	add("torso", Vector3.new(8.2, 0.7, 4.6), at(-0.4, 9.2, 0.5) * turn(0.1, 0.1, 0.04), MOSS)
	add("torso", Vector3.new(4.2, 0.6, 3), at(2.6, 7.9, 1) * turn(0.2, 0.4, -0.2), MOSS)
	add("torso", Vector3.new(2.6, 2.6, 1), at(0, 5.2, -2.75) * turn(0, 0, math.pi / 4), DARK)
	add("torso", Vector3.new(1.7, 1.7, 1), at(0, 5.2, -2.95) * turn(0, 0, math.pi / 4), AWAKE, "light") -- its heart
	for i, line in { { -2.4, 6.3, 0.7, 2.4 }, { 2.5, 6.1, -0.8, 2.2 }, { -2.3, 3.7, -0.6, 2 }, { 2.2, 3.8, 0.7, 2.3 } } do
		add("torso", Vector3.new(0.28, line[4], 0.2), at(line[1], line[2], -2.86 + i % 2 * 0.02) * turn(0, 0, line[3]), AWAKE, "light")
	end
	for i = -1, 1 do -- broken stones down its back, like a ridge
		add("torso", Vector3.new(1.6, 3 - math.abs(i) * 0.6, 1.6), at(i * 2.6, 8.4 - math.abs(i), 2.6) * turn(0.5, 0, i * -0.25), DARK)
	end
	-- Head
	add("head", Vector3.new(4.2, 3.6, 3.8), at(0, 1.6, -0.3) * turn(0, 0.05, 0), STONE)
	add("head", Vector3.new(4.7, 1, 1.5), at(0, 2.5, -1.9) * turn(-0.15, 0, 0), DARK)
	add("head", Vector3.new(3.4, 1.2, 1.4), at(0, 0.3, -1.7), DARK)
	add("head", Vector3.new(4, 0.6, 3.4), at(0.1, 3.5, -0.1) * turn(0.05, 0, 0.05), MOSS)
	for _, side in { -1, 1 } do
		add("head", Vector3.new(0.95, 0.42, 0.3), at(side * 0.95, 1.6, -2.25) * turn(0, 0, side * 0.22), AWAKE, "light")
		add("head", Vector3.new(0.8, 2.8, 0.8), at(side * 2.1, 3.9, 0.2) * turn(-0.2, 0, side * -0.45), DARK)
	end
	for _, side in { "left", "right" } do
		local x = if side == "left" then -1 else 1
		add(side .. "Arm", Vector3.new(4, 3.6, 4), at(x * 0.6, 0, 0) * turn(0.2, 0.3, x * 0.3), STONE)
		add(side .. "Arm", Vector3.new(3.4, 0.6, 3.4), at(x * 0.7, 1.9, 0) * turn(0, 0.3, x * -0.2), MOSS)
		add(side .. "Arm", Vector3.new(2.5, 4.4, 2.5), at(x * 0.6, -3.2, 0), DARK)
		add(side .. "Hand", Vector3.new(3.4, 5, 3.4), at(x * 0.6, -2.4, 0) * turn(0, 0.15, 0), STONE)
		add(side .. "Hand", Vector3.new(4.1, 2.9, 4.1), at(x * 0.6, -5.6, 0) * turn(0.1, 0.2, 0), DARK)
		add(side .. "Hand", Vector3.new(0.26, 3, 0.2), at(x * 0.9, -2.4, -1.74) * turn(0, 0, x * 0.35), AWAKE, "light")
		add(side .. "Leg", Vector3.new(3.4, 4.8, 3.6), at(0, -2.2, 0), DARK)
		add(side .. "Foot", Vector3.new(3.8, 4.2, 3.9), at(0, -1.9, 0) * turn(0, x * 0.1, 0), STONE)
		add(side .. "Foot", Vector3.new(4.4, 1.4, 5.4), at(0, -4, -0.7), DARK)
		add(side .. "Foot", Vector3.new(3.4, 0.4, 1.8), at(0, -3.2, -2.4), MOSS)
	end
	new.Parent = Workspace
end

local function light(on: boolean)
	lit = on
	for _, part in lights do
		TweenService:Create(part, TweenInfo.new(1.2), { Color = if on then AWAKE else ASLEEP, Transparency = if on then 0 else 0.35 }):Play()
	end
end

local function goalPose(now: number, awake: boolean): Pose
	if not awake then
		local calm = table.clone(SLEEP)
		calm.lean += math.sin(now * 0.8) * 0.025 -- slow breaths
		calm.drop += math.sin(now * 0.8) * 0.1
		return calm
	end
	local sway = math.sin(now * 1.4)
	local stand: Pose = {
		drop = 0.6 + sway * 0.15, lean = -0.08, twist = sway * 0.06, nod = -0.12,
		leftArm = 0.2 + sway * 0.1, rightArm = 0.2 - sway * 0.1, spread = 0.2, elbow = 0.35,
		leftLeg = 0.2, rightLeg = -0.1, leftKnee = -0.3, rightKnee = -0.15,
	}
	local along = (now - actionAt) / actionSeconds
	if action == "" or along > 1.35 then
		return stand
	end
	local landing = along >= 0.88
	if action == "Slam" then
		stand.leftArm, stand.rightArm = if landing then 1.1 else 2.9, if landing then 1.1 else 2.9
		stand.elbow = if landing then 0 else 0.5
		stand.lean = if landing then -0.65 else 0.2
		stand.drop = if landing then 2 else 0
		if landing then
			stand.leftLeg, stand.rightLeg, stand.leftKnee, stand.rightKnee = 0.8, 0.5, -0.9, -0.8
		end
	elseif action == "Wave" then -- one great stomp
		stand.rightLeg = if landing then 0.1 else 1.5
		stand.rightKnee = if landing then -0.1 else -1.3
		stand.lean = if landing then -0.3 else 0.12
		stand.spread = 0.8
	elseif action == "Rocks" then -- calls stones out of the sky
		stand.leftArm, stand.rightArm, stand.spread = 2.7, 2.7, 0.5
		stand.nod, stand.lean = 0.45, 0.15
	elseif action == "Fall" then
		return SLEEP
	end
	return stand
end

local function place()
	local at, turn = CFrame.new, CFrame.Angles
	local p = pose
	local hips = at(center + Vector3.new(0, HIP - p.drop, 0)) * turn(0, yaw, 0)
	local torso = hips * turn(p.lean, p.twist, 0)
	local bones: { [string]: CFrame } = { torso = torso, head = torso * at(0, 9.4, -0.8) * turn(p.nod, -p.twist, 0) }
	for _, side in { "left", "right" } do
		local x = if side == "left" then -1 else 1
		local swing = if side == "left" then p.leftArm else p.rightArm
		local arm = torso * at(x * 5.6, 7, 0) * turn(swing, 0, x * p.spread)
		bones[side .. "Arm"] = arm
		bones[side .. "Hand"] = arm * at(0, -5.2, 0) * turn(p.elbow, 0, 0)
		local leg = hips * at(x * 2.5, 0, 0) * turn(if side == "left" then p.leftLeg else p.rightLeg, 0, x * 0.08)
		bones[side .. "Leg"] = leg
		bones[side .. "Foot"] = leg * at(0, -4.6, 0) * turn(if side == "left" then p.leftKnee else p.rightKnee, 0, 0)
	end
	local parts: { BasePart }, places: { CFrame } = {}, {}
	for i, piece in pieces do
		parts[i], places[i] = piece.part, bones[piece.bone] * piece.offset
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Its record on the server, while it's awake
function Guardian.record(): Instance?
	local bots = Workspace:FindFirstChild("Bots")
	for _, bot in if bots then bots:GetChildren() else {} do
		if bot:GetAttribute("Kind") == "Guardian" then
			return bot
		end
	end
	return nil
end

-- From 0 to 1, or nil while it sleeps
function Guardian.health(): number?
	local record = Guardian.record()
	if not record then
		return nil
	end
	return math.clamp((record:GetAttribute("Health") :: number? or 0) / math.max(1, record:GetAttribute("MaxHealth") :: number? or 1), 0, 1)
end

local function nearestPlayer(): Vector3?
	local best: Vector3?, reach = nil, 60
	for _, who in Players:GetPlayers() do
		local root = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and (root.Position - center).Magnitude < reach then
			best, reach = root.Position, (root.Position - center).Magnitude
		end
	end
	return best
end

local function update(elapsed: number)
	local camera = Workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - center).Magnitude > VIEW_DISTANCE then
		return
	end
	if not folder then
		build()
		light(false)
	end
	local now = os.clock()
	local health = Guardian.health()
	local awake = health ~= nil
	if awake ~= lit then
		light(awake)
		if awake then
			action = ""
			Glow.ripple(center, AWAKE, 34, 1.6, nil, 0.55)
			Glow.sparks(center + Vector3.new(0, 8, 0), AWAKE, 50, 40)
			thud()
		end
	end
	if health and health < lastHealth - 0.0001 and now - hitAt > 0.12 then
		hitAt = now
		Glow.sparks(center + Vector3.new(math.random(-4, 4), 9 + math.random(-2, 4), math.random(-4, 4)), AWAKE, 6, 16)
	end
	lastHealth = health or 1
	local target = if awake then nearestPlayer() else center + Vector3.new(10, 0, 0)
	if target then
		local goal = math.atan2(center.X - target.X, center.Z - target.Z)
		yaw += ((goal - yaw + math.pi) % (2 * math.pi) - math.pi) * math.min(1, elapsed * 2)
	end
	local goal = goalPose(now, awake or (action == "Fall" and now - actionAt < 2)) :: any
	local mine = pose :: any
	-- Heavy things move slowly, except when a blow lands.
	local quick = if action ~= "" and (now - actionAt) / actionSeconds > 0.85 then 16 else 4
	for name, value in goal do
		mine[name] += (value - mine[name]) * math.min(1, elapsed * quick)
	end
	place()
end

-- Attacks --------------------------------------------------------------------

local function disc(at: Vector3, radius: number, color: Color3, faint: number): BasePart
	local new = Glow.hidden("Danger", Workspace)
	new.Shape = Enum.PartType.Cylinder
	new.Material = Enum.Material.Neon
	new.Color = color
	new.Transparency = faint
	new.Size = Vector3.new(0.1, radius * 2, radius * 2)
	new.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2)
	return new
end

local function near(at: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - at).Magnitude < 170
end

-- Shows where a blow will land. The inside fills up until it does.
local function warnAt(at: Vector3, seconds: number, radius: number)
	local edge = disc(at, radius, DANGER, 0.78)
	local fill = disc(at + Vector3.new(0, 0.06, 0), 0.5, DANGER, 0.5)
	TweenService:Create(fill, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = Vector3.new(0.1, radius * 2, radius * 2) }):Play()
	task.delay(seconds, function()
		edge:Destroy()
		fill:Destroy()
		Glow.ripple(at, AWAKE, radius * 1.4, 0.6, nil, 0.4)
		Glow.sparks(at + Vector3.new(0, 1, 0), STONE, 16, radius * 3)
	end)
end

local function dropRock(at: Vector3, seconds: number, radius: number)
	local rock = Glow.solid("Boulder", Vector3.new(radius, radius * 0.9, radius) * 1.1, STONE, Workspace, false)
	rock.Material = Enum.Material.Slate
	rock.Transparency = 0
	rock.CFrame = CFrame.new(at + Vector3.new(0, 90, 0)) * CFrame.Angles(1, 2, 0.5)
	task.delay(math.max(0, seconds - 0.6), function()
		TweenService:Create(rock, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			CFrame = CFrame.new(at + Vector3.new(0, radius * 0.3, 0)) * CFrame.Angles(0.3, 1, 0.2),
		}):Play()
	end)
	task.delay(seconds + 0.5, function()
		TweenService:Create(rock, TweenInfo.new(0.5), { Transparency = 1 }):Play()
		task.wait(0.55)
		rock:Destroy()
	end)
end

local WAVE_PIECES = 40
local function shockwave(speed: number)
	local parts: { BasePart } = {}
	for i = 1, WAVE_PIECES do
		local part = Glow.hidden("Shockwave", Workspace)
		part.Material = Enum.Material.Neon
		part.Color = if i % 2 == 0 then DANGER else AWAKE
		part.Transparency = 0.25
		parts[i] = part
	end
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.PreSimulation:Connect(function()
		local radius = (os.clock() - started) * speed
		if radius > 36 then
			connection:Disconnect()
			for _, part in parts do
				part:Destroy()
			end
			return
		end
		local places = {}
		local width = 2 * math.pi * math.max(radius, 1) / WAVE_PIECES
		for i, part in parts do
			local angle = i * 2 * math.pi / WAVE_PIECES
			part.Size = Vector3.new(0.7, 1.5 + math.sin(i * 1.7) * 0.4, width)
			places[i] = CFrame.new(center.X, FLOOR + 0.6, center.Z) * CFrame.Angles(0, angle, 0) * CFrame.new(radius, 0, 0)
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

local function attack(kind: string, places: { Vector3 }, seconds: number, size: number)
	if not near(center) then
		return
	end
	local rocks = kind == "Slam" and size < 8
	action, actionAt, actionSeconds = if rocks then "Rocks" else kind, os.clock(), math.max(seconds, 0.6)
	if kind == "Slam" then
		for _, place in places do
			local at = Vector3.new(place.X, FLOOR, place.Z)
			warnAt(at, seconds, size)
			if rocks then
				dropRock(at, seconds, size)
			end
		end
		task.delay(seconds, thud)
	elseif kind == "Wave" then
		Glow.ripple(Vector3.new(center.X, FLOOR, center.Z), DANGER, 12, seconds, nil, 0.6)
		task.delay(seconds, function()
			thud()
			shockwave(size)
		end)
	elseif kind == "Fall" then
		thud()
		for i = 0, 4 do
			task.delay(i * 0.25, function()
				Glow.ripple(center + Vector3.new(0, i * 3, 0), AWAKE, 26 - i * 3, 1.2, nil, 0.5)
				Glow.sparks(center + Vector3.new(0, 3 + i * 3, 0), AWAKE, 30, 34)
			end)
		end
	end
end

function Guardian.start()
	thud = Sounds.phonk("Thud", Players.LocalPlayer:WaitForChild("PlayerGui"))
	local fx = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GuardianFx") :: RemoteEvent
	fx.OnClientEvent:Connect(attack)
	RunService.PreSimulation:Connect(update)
end

return Guardian
