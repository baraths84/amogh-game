--!strict
-- Your aura powers: aiming, blasting, bursting, shielding, and how they look.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Elements = require(Shared:WaitForChild("Elements"))
local Stats = require(Shared:WaitForChild("Stats"))
local Bots = require(script.Parent.Bots)
local Glow = require(script.Parent.Glow)
local Popup = require(script.Parent.Popup)
local Sounds = require(script.Parent.Sounds)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local fireRemote = remotes:WaitForChild("Fire") :: RemoteEvent
local burstRemote = remotes:WaitForChild("Burst") :: RemoteEvent
local shieldRemote = remotes:WaitForChild("Shield") :: RemoteEvent
local boltRemote = remotes:WaitForChild("Bolt") :: RemoteEvent
local burstFxRemote = remotes:WaitForChild("BurstFx") :: RemoteEvent

local mapOnly = RaycastParams.new()
mapOnly.FilterType = Enum.RaycastFilterType.Include
mapOnly.FilterDescendantsInstances = { Workspace:WaitForChild("Map") }

type Target = { key: string, position: Vector3, shielded: boolean, wide: number } -- wide makes big ones easier to hit

local YELLOW, BLUE = Color3.fromRGB(255, 235, 120), Color3.fromRGB(120, 220, 255)
local blastSound: () -> (), hitSound: () -> (), hurtSound: () -> (), burstSound: () -> (), shieldSound: () -> ()

local Fight = {}
Fight.legend = false -- in the opening, you have a champion's power
local LEGEND_RANK, LEGEND_TIMES = 8, 100

local function stat(name: string): number
	return player:GetAttribute(name) :: number? or 0
end

function Fight.active(): boolean
	return player:GetAttribute("Arena") ~= nil
end

local function enemies(): { Target }
	local arena, team = player:GetAttribute("Arena"), player:GetAttribute("Team")
	local found: { Target } = {}
	for _, bot in Workspace:WaitForChild("Bots"):GetChildren() do
		if bot:GetAttribute("Arena") == arena and bot:GetAttribute("Team") ~= team then
			table.insert(found, {
				key = bot.Name,
				position = bot:GetAttribute("Position") :: Vector3,
				shielded = bot:GetAttribute("Shielded") == true,
				wide = if bot:GetAttribute("Kind") == "Guardian" then 10 else 0,
			})
		end
	end
	for _, other in Players:GetPlayers() do
		local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if
			other ~= player
			and other:GetAttribute("Arena") == arena
			and other:GetAttribute("Team") ~= team
			and root
			and root:IsA("BasePart")
		then
			table.insert(found, { key = "p" .. other.UserId, position = root.Position, shielded = other:GetAttribute("Shielded") == true, wide = 0 })
		end
	end
	return found
end

-- Blasts in the air: a bright core inside a soft shell, with two sparks that
-- wind around it. Stronger aura makes bigger blasts.
type Shot = {
	from: Vector3,
	to: Vector3,
	started: number,
	seconds: number,
	color: Color3,
	size: number,
	core: BasePart,
	shell: BasePart,
	winding: { BasePart },
	aim: CFrame,
	element: string,
	rings: { Glow.Ring }, -- wind
	bolt: { Attachment }?, -- lightning
	nextMark: number,
}
local shots: { Shot } = {}

local function land(shot: Shot)
	local at, back = shot.to, shot.from - shot.to
	Glow.ripple(at, shot.color, shot.size * 2.6, 0.4, back)
	Glow.ripple(at, shot.color, shot.size * 1.5, 0.55, back, 0.5)
	Glow.swell(at, shot.color, shot.size * 3.4, 0.35, 0.55)
	Glow.sparks(at, shot.color, 12, 16 + shot.size * 4)
	Glow.blast(at, shot.color, shot.size * 1.6)
	if shot.element == "fire" then
		Glow.swell(at, Color3.fromRGB(255, 214, 110), shot.size * 2.4, 0.5, 0.45)
		Glow.sparks(at + Vector3.new(0, 1, 0), Color3.fromRGB(255, 190, 80), 18, 12)
	elseif shot.element == "water" then
		for i = 1, 3 do
			Glow.ripple(at - Vector3.new(0, 2, 0), shot.color, shot.size * (1.6 + i), 0.4 + i * 0.15, nil, 0.4 + i * 0.1)
		end
	elseif shot.element == "wind" then
		for i = 1, 3 do
			Glow.ripple(at + Vector3.new(0, i * 1.5 - 3, 0), shot.color, shot.size * 2.4, 0.3 + i * 0.12, nil, 0.55)
		end
	elseif shot.element == "lightning" then
		local folder = Glow.hidden("Struck", Workspace)
		for i = 1, 4 do
			local angle = i * math.pi / 2 + math.random()
			Glow.strike(Glow.bolt(shot.color, folder), at, at + Vector3.new(math.cos(angle) * 4, math.random() * 4 - 2, math.sin(angle) * 4))
		end
		task.delay(0.18, function()
			folder:Destroy()
		end)
	end
	for _, ring in shot.rings do
		ring.anchor:Destroy()
	end
	local anchor = shot.bolt and shot.bolt[1].Parent
	if anchor then
		anchor:Destroy()
	end
	shot.shell:Destroy()
	shot.core.Transparency = 1
	for _, piece in shot.winding do
		piece.Transparency = 1
	end
	task.delay(0.45, function() -- once the trails have faded
		shot.core:Destroy()
		for _, piece in shot.winding do
			piece:Destroy()
		end
	end)
end

-- On phones a blast is one glowing ball with a trail, and one flash where it lands.
-- They're made once and used again, because making new ones is what's slow.
type Dart = { from: Vector3, to: Vector3, started: number, seconds: number, color: Color3, size: number, ball: BasePart, trail: Trail }
type Splash = { ball: BasePart, anchor: BasePart, sparks: ParticleEmitter }
local MOST_DARTS, MOST_SPLASHES = 16, 6
local darts: { Dart } = {}
local balls: { BasePart } = {} -- made already, and free
local made = 0
local splashes: { Splash } = {}
local nextSplash = 0
local SPLASH = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function newSplash(): Splash
	local anchor = Glow.hidden("SplashSparks", Workspace)
	local sparks = Instance.new("ParticleEmitter")
	sparks.LightEmission, sparks.LightInfluence = 0.45, 0
	sparks.Size = NumberSequence.new(0.7, 0)
	sparks.Lifetime = NumberRange.new(0.25, 0.45)
	sparks.Speed = NumberRange.new(8, 22)
	sparks.Drag = 3
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Rate = 0
	sparks.Parent = anchor
	local ball = Glow.shell(YELLOW, 1, 1, Workspace)
	ball.Name = "Splash"
	return { ball = ball, anchor = anchor, sparks = sparks }
end

local function splash(at: Vector3, color: Color3, size: number)
	nextSplash = nextSplash % MOST_SPLASHES + 1
	local own = splashes[nextSplash] or newSplash()
	splashes[nextSplash] = own
	own.ball.Color = color
	own.ball.Transparency = 0.45
	own.ball.Size = Vector3.one * size
	own.ball.CFrame = CFrame.new(at)
	TweenService:Create(own.ball, SPLASH, { Size = Vector3.one * size * 3.4, Transparency = 1 }):Play()
	if not Glow.off then
		own.anchor.CFrame = CFrame.new(at)
		own.sparks.Color = ColorSequence.new(color)
		own.sparks:Emit(7)
	end
end

local function throwDart(from: Vector3, to: Vector3, seconds: number, color: Color3, size: number)
	local used = table.remove(balls)
	if not used then
		if made >= MOST_DARTS then
			return -- plenty in the air already
		end
		made += 1
	end
	local ball = used or Glow.orb(color, Workspace, 1.4, 0.2)
	ball.Name = "Dart"
	local trail = ball:FindFirstChildOfClass("Trail") :: Trail
	ball.Color = color:Lerp(Color3.new(1, 1, 1), 0.35)
	ball.Size = Vector3.one * size * 1.3
	ball.CFrame = CFrame.new(from)
	ball.Transparency = 0
	trail.Color = ColorSequence.new(color)
	trail:Clear()
	trail.Enabled = not Glow.off
	table.insert(darts, { from = from, to = to, started = os.clock(), seconds = seconds, color = color, size = size, ball = ball, trail = trail })
end

local function moveDarts(now: number)
	for i = #darts, 1, -1 do
		local dart = darts[i]
		local along = math.min(1, (now - dart.started) / dart.seconds)
		dart.ball.CFrame = CFrame.new(dart.from:Lerp(dart.to, along))
		if along >= 1 then
			table.remove(darts, i)
			dart.ball.Transparency = 1
			dart.trail.Enabled = false
			splash(dart.to, dart.color, dart.size)
			task.delay(0.25, function() -- once its trail has faded
				table.insert(balls, dart.ball)
			end)
		end
	end
end

local function drawBolt(from: Vector3, to: Vector3, seconds: number, color: Color3, power: number?, element: string?)
	if (to - from).Magnitude < 0.5 then
		return
	end
	local size = 1 + math.clamp(power or 1, 1, 8) * 0.13
	if Glow.lite then
		throwDart(from, to, seconds, color, size)
		return
	end
	local core = Glow.orb(color:Lerp(Color3.new(1, 1, 1), 0.6), Workspace, size, 0.35)
	core.Name = "Blast"
	local shot: Shot = {
		from = from,
		to = to,
		started = os.clock(),
		seconds = seconds,
		color = color,
		size = size,
		core = core,
		shell = Glow.shell(color, size * 2, 0.6, Workspace),
		winding = {},
		aim = CFrame.lookAt(from, to),
		element = element or "",
		rings = {},
		bolt = nil,
		nextMark = 0,
	}
	local wake = Glow.mist(core, color, 70, size * 1.7) -- energy left hanging along its path
	wake.LightEmission = 0.85
	wake.Lifetime = NumberRange.new(0.2, 0.4)
	if element == "fire" then
		local tail = Glow.motes(core, Color3.fromRGB(255, 170, 60), 90)
		tail.Lifetime = NumberRange.new(0.15, 0.35)
		tail.Size = NumberSequence.new(size * 1.1, 0)
	elseif element == "wind" then
		for i = 1, 3 do
			table.insert(shot.rings, Glow.ring(size * (0.7 + i * 0.35), color, Workspace))
		end
	elseif element == "lightning" then
		shot.bolt = Glow.bolt(color, Workspace)
	end
	for _ = 1, 2 do
		table.insert(shot.winding, Glow.orb(color, Workspace, size * 0.32, 0.4))
	end
	table.insert(shots, shot)
	Glow.ripple((shot.aim * CFrame.new(0, 0, -1.6)).Position, color, size * 1.6, 0.25, to - from, 0.45)
	Glow.sparks(from, color, 4, 10)
	Glow.blast(from + (to - from).Unit * 1.6, color, size * 0.8)
end

local function moveShots()
	local now = os.clock()
	moveDarts(now)
	for i = #shots, 1, -1 do
		local shot = shots[i]
		local along = math.min(1, (now - shot.started) / shot.seconds)
		local at = shot.aim.Rotation + shot.from:Lerp(shot.to, along)
		shot.core.CFrame = at
		shot.shell.CFrame = at
		for side, piece in shot.winding do
			local angle = now * 26 + side * math.pi
			piece.CFrame = at * CFrame.new(math.cos(angle) * shot.size * 1.1, math.sin(angle) * shot.size * 1.1, 0)
		end
		for n, ring in shot.rings do -- a little cyclone on its side
			ring.anchor.CFrame = at * CFrame.new(0, 0, n * 0.9 - 1.8) * CFrame.Angles(math.pi / 2, now * 14, 0)
		end
		if now >= shot.nextMark then
			shot.nextMark = now + 0.045
			if shot.bolt then
				Glow.strike(shot.bolt, shot.from:Lerp(shot.to, math.max(0, along - 0.5)), at.Position)
			elseif shot.element == "water" then
				Glow.ripple(at.Position, shot.color, shot.size * 1.3, 0.35, shot.to - shot.from, 0.55)
			end
		end
		if along >= 1 then
			table.remove(shots, i)
			land(shot)
		end
	end
end

-- Everything a full burst throws out
local function drawBurst(at: Vector3, radius: number, color: Color3)
	for i = 0, if Glow.lite then 0 else 2 do
		task.delay(i * 0.1, function()
			Glow.ripple(at + Vector3.new(0, i * 1.6 - 2.6, 0), color, radius, 0.7, nil, 0.4 + i * 0.12)
		end)
	end
	Glow.swell(at, color, radius * 1.7, 0.7, 0.72)
	Glow.sparks(at, color, 45, radius * 3)
	Glow.blast(at, color, radius * 0.55)
	for i = 1, if Glow.lite then 0 else 8 do -- comets that shoot out along the ground
		local angle = i * math.pi / 4
		local comet = Glow.orb(color, Workspace, 0.9, 0.45)
		comet.CFrame = CFrame.new(at)
		TweenService:Create(comet, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = at + Vector3.new(math.cos(angle) * radius, 0.5, math.sin(angle) * radius),
			Transparency = 1,
		}):Play()
		task.delay(1, function()
			comet:Destroy()
		end)
	end
end

local lastShot = 0
function Fight.blast()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	if not Fight.active() or not root or not root:IsA("BasePart") or not camera then
		return
	end
	if os.clock() - lastShot < Config.BlastSeconds then
		return
	end
	lastShot = os.clock()

	-- Aim where the mouse points. On a phone or controller, aim ahead and
	-- lock on more easily.
	local mouse = UserInputService.MouseEnabled
	local view = camera.ViewportSize
	local point = if mouse then UserInputService:GetMouseLocation() else Vector2.new(view.X / 2, view.Y / 2)
	local ray = camera:ViewportPointToRay(point.X, point.Y)
	local direction = ray.Direction.Unit
	local best: Target? = nil
	local bestAngle = math.rad(if mouse then 9 else 40)
	for _, target in enemies() do
		local offset = target.position - ray.Origin
		local angle = math.acos(math.clamp(direction:Dot(offset.Unit), -1, 1)) - math.atan2(target.wide, offset.Magnitude)
		local reach = target.position - root.Position
		if
			angle < bestAngle
			and reach.Magnitude <= Config.BlastRange
			and not Workspace:Raycast(root.Position, reach, mapOnly)
		then
			best, bestAngle = target, angle
		end
	end

	local element = player:GetAttribute("Element") :: string? or ""
	local chosen = Elements.find(element)
	local color = if chosen then chosen.color else Stats.auraColor(stat("Aura"), player:GetAttribute("Style") :: string? or "")
	local _, rank = Stats.auraTier(stat("Aura"))
	if Fight.legend then
		color, rank = Color3.fromRGB(255, 176, 74), LEGEND_RANK
	end
	local from = root.Position + Vector3.new(0, 1, 0)
	blastSound()
	if best then
		drawBolt(from, best.position, 0.16, color, rank, element)
		if best.shielded then
			Popup.world(best.position, "BLOCKED", BLUE)
		else
			Popup.world(best.position, `-{Stats.format(math.floor(Stats.damage(stat("Strength"), stat("Top")) * (if player:GetAttribute("FormUntil") then Config.FormDamage else 1) * (if Fight.legend then LEGEND_TIMES else 1)))}`, YELLOW)
			hitSound()
		end
		fireRemote:FireServer(best.key, best.position)
	else
		local far = ray.Origin + direction * 80
		drawBolt(from, far, 0.3, color, rank, element)
		fireRemote:FireServer("", far)
	end
end

function Fight.burst()
	if Fight.active() and stat("Charge") >= 100 then
		burstRemote:FireServer()
	end
end

local shieldReady = 0
function Fight.shield()
	if Fight.active() and os.clock() >= shieldReady then
		shieldReady = os.clock() + Config.ShieldCooldown
		shieldRemote:FireServer()
		shieldSound()
	end
end

function Fight.shieldWait(): number
	return math.max(0, shieldReady - os.clock())
end

-- Shows a bubble around everyone who is blocking.
local bubbles: { [Instance]: BasePart } = {}
function Fight.updateShields()
	local blocking: { [Instance]: Vector3 } = {}
	for _, other in Players:GetPlayers() do
		local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if other:GetAttribute("Shielded") and root and root:IsA("BasePart") then
			blocking[other] = root.Position
		end
	end
	for _, bot in Workspace:WaitForChild("Bots"):GetChildren() do
		local position = Bots.position(bot)
		if bot:GetAttribute("Shielded") and position then
			blocking[bot] = position
		end
	end
	for owner, position in blocking do
		local bubble = bubbles[owner]
		if not bubble then
			local new = Glow.hidden("ShieldBubble", Workspace)
			new.Shape = Enum.PartType.Ball
			new.Material = Enum.Material.Neon
			new.Color = BLUE
			new.Transparency = 0.7
			new.Size = Vector3.new(8, 8, 8)
			bubbles[owner] = new
			bubble = new
		end
		bubble.CFrame = CFrame.new(position)
	end
	for owner, bubble in table.clone(bubbles) do
		if not blocking[owner] then
			bubble:Destroy()
			bubbles[owner] = nil
		end
	end
end

function Fight.start()
	local gui = player:WaitForChild("PlayerGui")
	blastSound = Sounds.phonk("Blast", gui)
	hitSound = Sounds.phonk("Hit", gui)
	hurtSound = Sounds.phonk("Hurt", gui)
	burstSound = Sounds.phonk("Burst", gui)
	shieldSound = Sounds.phonk("Shield", gui)
	local health = stat("Health")
	player:GetAttributeChangedSignal("Health"):Connect(function()
		if Fight.active() and stat("Health") < health then
			hurtSound()
		end
		health = stat("Health")
	end)
	boltRemote.OnClientEvent:Connect(drawBolt)
	RunService.PreSimulation:Connect(moveShots)
	burstFxRemote.OnClientEvent:Connect(function(at: Vector3, radius: number, color: Color3)
		local camera = Workspace.CurrentCamera
		if camera and (camera.CFrame.Position - at).Magnitude < 90 then
			burstSound()
		end
		drawBurst(at, radius, color)
	end)
end

return Fight
