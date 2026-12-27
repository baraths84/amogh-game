--!strict
-- Aura forms: the button, the power-up pose, and a look for each rebirth.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Chrome = require(script.Parent.Chrome)
local Glow = require(script.Parent.Glow)
local Sounds = require(script.Parent.Sounds)

local POSE_SECONDS = 0.8
local BURST_SECONDS = 1.1 -- full power, before it settles so you can see
local VIEW_DISTANCE = 140

type Joint = Motor6D | AnimationConstraint
type Look = { name: string, color: Color3, second: Color3 }
type View = {
	folder: Folder,
	character: Model,
	look: number,
	color: Color3,
	flames: { ParticleEmitter }, -- only for the burst
	started: number,
	joints: { [string]: Joint },
	flame: BasePart,
	stream: ParticleEmitter,
	rings: { Glow.Ring },
	pieces: { BasePart },
	wings: BasePart?,
	nextPulse: number,
}

local rgb = Color3.fromRGB
local LOOKS: { Look } = {
	{ name = "KINDLED", color = rgb(255, 176, 74), second = rgb(255, 232, 160) },
	{ name = "BLOSSOM STORM", color = rgb(255, 150, 190), second = rgb(255, 214, 226) },
	{ name = "MAGMA CORE", color = rgb(255, 98, 44), second = rgb(74, 46, 50) },
	{ name = "FROST CROWN", color = rgb(130, 214, 255), second = rgb(222, 244, 255) },
	{ name = "STARFALL", color = rgb(186, 140, 255), second = rgb(255, 224, 130) },
}
-- After these, forms take turns, each time with new colors and a new name
local TITLES = { "RISING", "WILD", "ANCIENT", "ROYAL", "ENDLESS", "SACRED", "COSMIC" }
-- Chest up, arms down and out, knees bent
local POWER_UP: { [string]: CFrame } = {
	Waist = CFrame.Angles(0.18, 0, 0),
	Neck = CFrame.Angles(0.35, 0, 0),
	LeftShoulder = CFrame.Angles(-0.25, 0, -0.75),
	RightShoulder = CFrame.Angles(-0.25, 0, 0.75),
	LeftElbow = CFrame.Angles(0.7, 0, 0),
	RightElbow = CFrame.Angles(0.7, 0, 0),
	LeftHip = CFrame.Angles(0.25, 0, -0.25),
	RightHip = CFrame.Angles(0.25, 0, 0.25),
	LeftKnee = CFrame.Angles(-0.45, 0, 0),
	RightKnee = CFrame.Angles(-0.45, 0, 0),
}

local player = Players.LocalPlayer
local formRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Form") :: RemoteEvent
local Forms = {}
local views: { [Player]: View } = {}
local deep: () -> ()
local tell: (string) -> ()

local function stat(name: string): number
	return player:GetAttribute(name) :: number? or 0
end

local function left(name: string): number
	return math.max(0, stat(name) - Workspace:GetServerTimeNow())
end

function Forms.unlocked(): boolean
	return stat("Aura") >= Config.FormAura
end

-- How the form button should look
function Forms.button(): Chrome.PowerState
	local active, wait = left("FormUntil"), left("FormReadyAt")
	if active > 0 then
		return { word = "POWER", seconds = active, share = active / Stats.formSeconds(player:GetAttribute("Rebirths") :: number? or 0), active = true }
	elseif wait > 0 then
		return { word = "FORM", seconds = wait, share = wait / Config.FormCooldown }
	end
	return { word = "FORM" }
end

-- Powers up. If you can't right now, it says why.
function Forms.use()
	if not Forms.unlocked() then
		tell(`You need {Config.FormAura} aura for your aura form. You have {Stats.format(stat("Aura"))}`)
	elseif player:GetAttribute("Station") then
		tell("Finish your workout first, then power up")
	elseif left("FormUntil") > 0 then
		return
	elseif left("FormReadyAt") > 0 then
		tell(`Your form is recharging. {math.ceil(left("FormReadyAt"))}s to go`)
	else
		formRemote:FireServer()
	end
end

local function lookFor(who: Player): (number, Look)
	local rebirths = who:GetAttribute("Rebirths") :: number? or 0
	local number = rebirths % #LOOKS + 1
	local look = LOOKS[number]
	local first, second = Stats.rebirthColors(rebirths)
	if first and second then
		local title = TITLES[(rebirths - #LOOKS) % #TITLES + 1]
		return number, { name = `{title} {look.name}`, color = first, second = second }
	end
	return number, look
end

local function begin(who: Player, character: Model, root: BasePart): View
	local number, look = lookFor(who)
	local folder = Instance.new("Folder")
	folder.Name = "AuraForm"
	local flame = Glow.hidden("Flame", folder)
	flame.Size = Vector3.new(3.4, 1, 3.4)
	flame.CFrame = root.CFrame
	local stream = Glow.motes(flame, look.color, 60)
	stream.Size = NumberSequence.new(1.5, 0)
	stream.Speed = NumberRange.new(9, 15)
	stream.Lifetime = NumberRange.new(0.35, 0.7)
	local flames = Glow.blaze(flame, look.color, 0.5)
	local view: View = {
		folder = folder,
		character = character,
		look = number,
		color = look.color,
		flames = flames,
		started = os.clock(),
		joints = {},
		flame = flame,
		stream = stream,
		rings = { Glow.ring(3.2, look.color, folder), Glow.ring(2.4, look.second, folder) },
		pieces = {},
		wings = nil,
		nextPulse = 0,
	}
	for _, item in character:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			view.joints[item.Name] = item :: Joint
		end
	end
	local function piece(size: Vector3, color: Color3, round: boolean, material: Enum.Material)
		local part = Glow.solid("FormPiece", size, color, folder, round)
		part.Material = material
		table.insert(view.pieces, part)
	end
	if number == 1 then
		for _ = 1, 6 do -- licks of flame
			piece(Vector3.new(0.45, 1.5, 0.45), look.second, true, Enum.Material.Neon)
		end
	elseif number == 2 then
		for i = 1, 22 do -- petals
			piece(Vector3.new(0.6, 0.08, 0.4), if i % 3 == 0 then look.second else look.color, true, Enum.Material.SmoothPlastic)
		end
	elseif number == 3 then
		for i = 1, 12 do -- cooling rock over glowing cores
			local size = 0.6 + i % 3 * 0.25
			piece(Vector3.new(size, size, size), if i % 2 == 0 then look.color else look.second, false, if i % 2 == 0 then Enum.Material.Neon else Enum.Material.Slate)
		end
	elseif number == 4 then
		for i = 1, 14 do -- a crown of ice, and shards around your feet
			piece(Vector3.new(0.3, if i <= 7 then 1.1 + i % 2 * 0.5 else 1.8, 0.3), if i % 2 == 0 then look.color else look.second, false, Enum.Material.Ice)
		end
	else
		for i = 1, 12 do -- stars falling around you
			table.insert(view.pieces, Glow.orb(if i % 2 == 0 then look.second else look.color, folder, 0.45, 0.4))
		end
		view.wings = Glow.wings(look.color, folder)
	end
	Glow.calm(folder)
	folder.Parent = Workspace

	-- The power-up itself
	local floor = root.Position - Vector3.new(0, 2.8, 0)
	for i = 0, 3 do
		task.delay(i * 0.13, function()
			Glow.ripple(floor + Vector3.new(0, i * 0.7, 0), if i % 2 == 0 then look.color else look.second, 9 + i * 3, 0.8, nil, 0.45)
		end)
	end
	Glow.swell(root.Position, look.color, 13, 0.7, 0.75)
	Glow.sparks(root.Position, look.second, 36, 30)
	Glow.blast(root.Position, look.color, 7)
	return view
end

local function finish(who: Player)
	local view = views[who]
	if view then
		views[who] = nil
		view.stream.Enabled = false
		view.folder:Destroy()
	end
end

-- Where each piece goes, for each look
local function put(view: View, i: number, now: number, base: CFrame, crown: CFrame): CFrame
	local count = #view.pieces
	local angle = i * math.pi * 2 / count
	if view.look == 1 then
		local flick = math.sin(now * 9 + i * 2)
		angle += now * 1.6
		return base * CFrame.new(math.cos(angle) * 2.3, 1 + flick * 0.35, math.sin(angle) * 2.3) * CFrame.Angles(math.sin(angle) * 0.35, 0, -math.cos(angle) * 0.35)
	elseif view.look == 2 then
		local along = (now * 0.35 + i / count) % 1
		local turn = along * math.pi * 6 + i
		local out = 2 + math.sin(along * math.pi) * 1.6
		return base * CFrame.new(math.cos(turn) * out, along * 7.5, math.sin(turn) * out) * CFrame.Angles(now * 3 + i, now * 2, i)
	elseif view.look == 3 then
		angle += now * 1.3
		return base * CFrame.new(math.cos(angle) * 3.1, 1.2 + i % 4 * 1.2 + math.sin(now * 2 + i) * 0.3, math.sin(angle) * 3.1) * CFrame.Angles(now + i, now * 0.7, i)
	elseif view.look == 4 then
		if i <= 7 then
			local turn = i * math.pi * 2 / 7 + now * 0.4
			return crown * CFrame.new(math.cos(turn) * 0.95, 1.1, math.sin(turn) * 0.95) * CFrame.Angles(math.sin(turn) * 0.25, 0, -math.cos(turn) * 0.25)
		end
		local turn = (i - 7) * math.pi * 2 / 7
		return base * CFrame.new(math.cos(turn) * 2.7, 0.5, math.sin(turn) * 2.7) * CFrame.Angles(math.sin(turn) * 0.5, 0, -math.cos(turn) * 0.5)
	end
	local along = (now * 0.8 + i * 0.37) % 1
	local turn = i * 2.4 + math.floor(now * 0.8 + i * 0.37) * 1.7
	return base * CFrame.new(math.cos(turn) * 3.6 + (1 - along) * 2, (1 - along) * 11, math.sin(turn) * 3.6)
end

local function update(elapsed: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local now = os.clock()
	for _, who in Players:GetPlayers() do
		local character = who.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local head = character and character:FindFirstChild("Head")
		local view = views[who]
		if
			not who:GetAttribute("FormUntil")
			or not character
			or not (root and root:IsA("BasePart") and head and head:IsA("BasePart"))
			or (camera.CFrame.Position - root.Position).Magnitude > VIEW_DISTANCE
			or (view and view.character ~= character)
		then
			finish(who)
			continue
		end
		if not view then
			view = begin(who, character, root)
			views[who] = view
			if who == player then
				deep()
			end
		end
		local base = CFrame.new(root.Position - Vector3.new(0, 2.9, 0))
		if #view.flames > 0 and now - view.started > BURST_SECONDS then
			for _, emitter in view.flames do
				emitter.Enabled = false
			end
			table.clear(view.flames)
			view.stream.Rate = 7
			view.stream.Size = NumberSequence.new(0.5, 0)
		end
		local age = now - view.started
		if age < POSE_SECONDS then -- in quickly, and out softly
			local amount = math.min(1, age * 8, (POSE_SECONDS - age) * 5)
			for name, target in POWER_UP do
				local joint = view.joints[name]
				if joint then
					joint.Transform = joint.Transform:Lerp(target, amount)
				end
			end
		end
		view.flame.CFrame = base * CFrame.new(0, 0.6, 0)
		view.rings[1].anchor.CFrame = base * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, now * 2, 0)
		view.rings[2].anchor.CFrame = CFrame.new(root.Position) * CFrame.Angles(math.sin(now) * 0.4, now * 2.5, 0.3)
		local parts, places = {}, {}
		for i, part in view.pieces do
			table.insert(parts, part)
			table.insert(places, put(view, i, now, base, CFrame.new(head.Position)))
		end
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		if view.wings then
			view.wings.CFrame = root.CFrame * CFrame.new(0, 1.2 + math.sin(now * 5) * 0.12, 0.8)
		end
		if now >= view.nextPulse then
			view.nextPulse = now + 2.5
			Glow.ripple(base.Position + Vector3.new(0, 0.15, 0), view.color, 7, 0.9, nil, 0.82)
		end
	end
end

-- The name of the form you have now
function Forms.name(): string
	local _, look = lookFor(player)
	return look.name
end

-- notify shows a message at the top of the screen
function Forms.start(notify: (string) -> ())
	tell = notify
	deep = Sounds.phonk("Deep", player:WaitForChild("PlayerGui"))
	RunService.PreSimulation:Connect(update) -- after Meditation's, so this pose wins
	Players.PlayerRemoving:Connect(finish)
end

return Forms
