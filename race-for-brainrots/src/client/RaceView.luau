--!strict
-- Draws a race: brainrots on the track, your friends running, the Husatron
-- behind you, and everything that happens when he catches someone.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Goals = require(Shared:WaitForChild("Goals"))
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Looks = require(Shared:WaitForChild("Looks"))
local Plots = require(Shared:WaitForChild("Plots"))
local Zones = require(Shared:WaitForChild("Zones"))
local Arrow = require(script.Parent.Arrow)
local Displays = require(script.Parent.Displays)
local Friends = require(script.Parent.Friends)
local FunView = require(script.Parent.FunView)
local Hands = require(script.Parent.Hands)
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local Storms = require(Shared:WaitForChild("Storms"))
local Traits = require(Shared:WaitForChild("Traits"))
local Rig = require(script.Parent.Rig)
local WallView = require(script.Parent.WallView)
local Acts = require(script.Parent.Acts)
local Runner = require(script.Parent.Runner)
local Scene = require(script.Parent.Scene)
local Valleys = require(script.Parent.Valleys)
local Sounds = require(script.Parent.Sounds)
local Stack = require(script.Parent.Stack)
local State = require(script.Parent.State)
local Talk = require(script.Parent.Talk)
local Ui = require(script.Parent.Ui)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ask = Remotes:WaitForChild("Ask") :: RemoteEvent

local AHEAD, BEHIND = 260, 50 -- studs around you where brainrots are drawn
local MODES = { "sleep", "chase", "leap", "dance", "trip", "fly" }
local HUSATRON_SIZE = 2.2
local RUN = "rbxassetid://913376220" -- Roblox's own running animation

type Pickup = { id: number, d: number, x: number, kind: string, gone: number, mine: boolean?, dropped: boolean?, rig: Rig.Rig?, clock: TextLabel?, shown: number? }
type Mover = { d: number, x: number, vd: number, vx: number, at: number, seenD: number, seenX: number } -- where something is, guessed between updates
type Bot = {
	index: number, friend: Friends.Friend, move: Mover, state: number, best: number,
	rig: Rig.Rig?, avatar: Model?, feet: number, track: AnimationTrack?,
	carry: { string }, stack: Stack.Stack, phase: number, arc: { from: Vector3, to: Vector3, at: number }?, tag: BillboardGui?,
	face: number, home: boolean,
	bat: { rig: Rig.Rig, at: number }?, -- when they want to hit you
}

local RaceView = {}
local running = false
RaceView.dreaming = false -- looking at the rarest brainrot, after that race
RaceView.meteor = nil :: { kind: string, slot: number }?
RaceView.pointing = nil :: string? -- what the arrow says in their first race
local start, seconds = 0, Config.RaceSeconds
local first = false -- their very first race
local tour, glance = false, false -- a race that goes to a far valley, and being there
local pickups: { [number]: Pickup } = {}
local kinds: { [number]: string } = {} -- what each pickup was, also after it's gone
local bots: { Bot } = {}
local folder: Folder
local mine: Stack.Stack
local PALMS = 1.35 -- how far the hands are over the top of a head
local grabbedAt: Vector3? = nil -- where the next one on the pile comes from
local carry: { string } = {}
local best = 0
local hus: { rig: Rig.Rig, move: Mover, mode: string, since: number, speed: number, phase: number, beat: number, face: number, bubble: TextLabel, gui: BillboardGui, swingAt: number }? = nil
local fullAt = 0
local loops: { RBXScriptConnection } = {}

local function mover(d: number, x: number): Mover
	return { d = d, x = x, vd = 0, vx = 0, at = os.clock(), seenD = d, seenX = x }
end
-- A new position from the server
local function heard(move: Mover, d: number, x: number, jump: boolean)
	local now = os.clock()
	local gap = math.max(1 / 30, now - move.at)
	if jump then
		move.vd, move.vx = 0, 0
	else
		move.vd, move.vx = math.clamp((d - move.d) / gap, -120, 120), math.clamp((x - move.x) / gap, -120, 120)
	end
	move.d, move.x, move.at = d, x, now
end
-- Smoothly follows, a little ahead of the last news
local function follow(move: Mover, dt: number): (number, number)
	local since = math.min(0.15, os.clock() - move.at)
	local share = 1 - math.exp(-14 * dt)
	move.seenD += (move.d + move.vd * since - move.seenD) * share
	move.seenX += (move.x + move.vx * since - move.seenX) * share
	return move.seenD, move.seenX
end

local function pop(at: Vector3, color: Color3, count: number)
	for _ = 1, count do
		local bit = Instance.new("Part")
		bit.Size = Vector3.new(0.7, 0.7, 0.7)
		bit.Color = color
		bit.Material = Enum.Material.Neon
		bit.CanCollide, bit.CanQuery, bit.CanTouch, bit.CastShadow = false, false, false, false
		bit.Anchored = true
		bit.Position = at
		bit.Parent = folder
		local way = Vector3.new(math.random() - 0.5, math.random() * 0.8 + 0.1, math.random() - 0.5) * 12
		TweenService:Create(bit, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = at + way, Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 }):Play()
		task.delay(0.55, function()
			bit:Destroy()
		end)
	end
end

-- The whole view gives a little, and calms down again
local shakeFrom, shakePower = -10, 0
local function shake(power: number)
	shakeFrom, shakePower = os.clock(), 0
end
local function shaking()
	local since = os.clock() - shakeFrom
	local character = Players.LocalPlayer.Character
	local human = character and character:FindFirstChildOfClass("Humanoid")
	if not human or shakePower == 0 then
		return
	end
	local left = math.max(0, 1 - since / 0.45)
	if left == 0 then
		shakePower = 0
	end
	human.CameraOffset = Vector3.new(math.sin(since * 41), math.sin(since * 53) * 0.8, 0) * shakePower * left * left
end

-- Words that pop out of the world
local function words(at: Vector3, text: string, color: Color3, size: number)
	if running then return end
	local spot = Instance.new("Part")
	spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch = true, false, false, false
	spot.Transparency = 1
	spot.Size = Vector3.new(1, 1, 1)
	spot.Position = at
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(size * 3, size)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	local label = Ui.text("Words", text, UDim2.new(), UDim2.fromScale(1, 1), 40, gui, color)
	label.TextScaled = true
	label.Rotation = math.random(-14, 14)
	gui.Parent = spot
	spot.Parent = folder
	TweenService:Create(spot, TweenInfo.new(1), { Position = at + Vector3.new(0, 5, 0) }):Play()
	task.delay(1, function()
		spot:Destroy()
	end)
end

-- THE RACERS
local function nameTag(name: string, on: BasePart): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Tag"
	gui.Size = UDim2.fromScale(6.5, 1.05)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = 160
	gui.LightInfluence = 0
	local label = Ui.text("Name", name, UDim2.new(), UDim2.fromScale(1, 1), 20, gui)
	label.TextScaled = true
	gui.Parent = on
	return gui
end

-- A friend's avatar, running. False if it can't be used.
local function wear(bot: Bot): boolean
	local source = bot.friend.model
	if not source then
		return false
	end
	source.Archivable = true
	local model = source:Clone()
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		model:Destroy()
		return false
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			part.CollisionGroup = "Players"
		elseif part:IsA("Script") then
			part:Destroy()
		end
	end
	root.Anchored = true
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.EvaluateStateMachine = false
	-- Old blocky avatars have no hip height, so their legs are measured
	bot.feet = root.Size.Y / 2 + (if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else humanoid.HipHeight)
	model.Parent = folder
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	pcall(function()
		local animation = Instance.new("Animation")
		animation.AnimationId = RUN
		local track = animator:LoadAnimation(animation)
		track.Looped = true
		track:Play()
		bot.track = track
	end)
	bot.avatar = model
	bot.tag = nameTag(bot.friend.name, (model:FindFirstChild("Head") or root) :: BasePart)
	return true
end

local function dress(bot: Bot)
	if bot.avatar or wear(bot) then
		if bot.rig then
			Rig.remove(bot.rig)
			bot.rig = nil
		end
	elseif not bot.rig then
		local rig = Rig.new(Looks.racer(bot.index * 7 + #bot.friend.name), folder, 0.95)
		bot.rig = rig
		bot.tag = nameTag(bot.friend.name, rig.spot)
	end
end

local function drawBot(bot: Bot, dt: number, time: number)
	if bot.home then
		return
	end
	local d, x = follow(bot.move, dt)
	local y, turn = 0, CFrame.identity
	local arc = bot.arc
	if arc then
		local share = (time - arc.at) / Config.Husatron.FlingSeconds
		if share >= 1 then
			bot.arc = nil
		else
			y = math.sin(share * math.pi) * 34
			turn = CFrame.Angles(share * 22, 0, share * 9)
		end
	end
	local speed = math.sqrt(bot.move.vd ^ 2 + bot.move.vx ^ 2)
	local lean = math.clamp(-bot.move.vx * 0.012, -0.4, 0.4)
	-- Turns around on the way home
	local back = bot.move.vd < -4 and bot.state == 1 and not arc
	bot.face += ((if back then math.pi else 0) - bot.face) * math.min(1, dt * 7)
	local at = CFrame.new(x, y, -d) * CFrame.Angles(0, bot.face + (if back then -lean else lean), 0)
	if bot.state == 2 and not arc then
		turn = CFrame.Angles(-1.3, 0, 0) -- flat on the ground
	end
	bot.phase += dt * math.clamp(speed, 0, 50) * 0.42
	local top: CFrame
	local avatar, rig = bot.avatar, bot.rig
	if avatar then
		local root = avatar:FindFirstChild("HumanoidRootPart") :: BasePart
		root.CFrame = at * CFrame.new(0, bot.feet, 0) * turn -- the rest hangs on it
		if bot.track then
			bot.track:AdjustSpeed(if bot.state == 1 and not arc then math.clamp(speed / 16, 0, 2.6) else 0)
		end
		Hands.hold(avatar, #bot.stack.rigs > 0)
		top = at * CFrame.new(0, bot.feet + 2.1 + PALMS, 0) * turn
	elseif rig then
		local pose = Rig.run(bot.phase, math.clamp(speed / 20, 0, 1))
		if #bot.stack.rigs > 0 then
			pose.armL, pose.armR = CFrame.Angles(0, 0, -2.95), CFrame.Angles(0, 0, 2.95)
		end
		Rig.pose(rig, at * CFrame.new(0, if arc then 3 else 0, 0) * turn, pose)
		top = at * CFrame.new(0, 5.4 + PALMS * 0.2, 0) * turn
	else
		top = at
	end
	Stack.place(bot.stack, top, time, dt)
	local bat = bot.bat
	if bat then -- up over the head first, and then it comes round
		local since = time - bat.at - Config.Bat.Warns
		local body = at * CFrame.new(0, 3, 0)
		if since > 0.35 or bot.state ~= 1 or arc then
			Rig.remove(bat.rig)
			bot.bat = nil
		elseif since < 0 then
			Rig.pose(bat.rig, body * CFrame.new(1.4, 1.4 + math.sin(time * 26) * 0.12, 0) * CFrame.Angles(0.35, 0, -0.3), {})
		else
			Rig.pose(bat.rig, FunView.sweep(body, since / 0.35, 1.6), {})
		end
	end
	if bot.tag then -- the name goes above the pile
		local pile = Stack.height(bot.stack)
		if pile > 0 then
			pile += PALMS
		end
		bot.tag.StudsOffsetWorldSpace = Vector3.new(0, (if bot.avatar then 2.6 else 7) + pile, 0)
	end
end

-- THE HUSATRON
local function makeHusatron()
	local rig = Rig.new(Looks.get("husatron"), folder, HUSATRON_SIZE)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(15, 3.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, rig.height + 3, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 260
	local bubble = Ui.text("Words", "", UDim2.new(), UDim2.fromScale(1, 1), 40, gui, Ui.Yellow)
	bubble.TextScaled = true
	gui.Parent = rig.spot
	hus = { rig = rig, move = mover(-Config.Husatron.StartBehind, 0), mode = "sleep", since = os.clock(), speed = 0, phase = 0, beat = 0, face = 0, bubble = bubble, gui = gui, swingAt = -10 }
end

-- Everything slow, just before he hits someone in their first race. Calm colors, no flashing.
local slowSince: number? = nil
local function slowMotion(on: boolean)
	if on == (slowSince ~= nil) then
		return
	end
	slowSince = if on then os.clock() else nil
	Runner.times = if on then Config.First.slow else 1
	Workspace.Gravity = if on then 6 else 196.2
	local camera = Workspace.CurrentCamera
	if camera then
		TweenService:Create(camera, TweenInfo.new(if on then 0.5 else 0.25), { FieldOfView = if on then 52 else 70 }):Play()
	end
	local tint = Lighting:FindFirstChild("SlowMotion") :: ColorCorrectionEffect?
	if on and not tint then
		local new = Instance.new("ColorCorrectionEffect")
		new.Name = "SlowMotion"
		new.Parent = Lighting
		tint = new
	end
	if tint then
		TweenService:Create(tint, TweenInfo.new(0.4), { Saturation = if on then -0.45 else 0, Contrast = if on then 0.08 else 0 }):Play()
	end
	Sounds.play("Whoosh", 1, if on then 0.35 else 1.2)
	Hud.press(on)
	if on then
		Talk.say(`Husatron's coming! {Hud.husses()}!`, 30)
	else
		Talk.say("", 0)
	end
end

local touchedAt = 0
local function drawHusatron(dt: number, time: number, you: Vector3)
	local h = hus
	if not h then
		return
	end
	local d, x = follow(h.move, dt)
	if slowSince then
		dt *= Config.First.slow
	end
	local since = time - h.since
	local y, pose = 0, {} :: Rig.Pose
	local far = math.sqrt((d + you.Z) ^ 2 + (x - you.X) ^ 2)
	local loud = math.clamp(1.15 - far / 130, 0, 1)
	-- He looks where he's going
	if h.mode == "chase" or h.mode == "leap" then
		if math.abs(h.move.vd) + math.abs(h.move.vx) > 2 then
			local want = math.atan2(-h.move.vx, h.move.vd)
			local turn = (want - h.face + math.pi) % (2 * math.pi) - math.pi
			h.face += turn * math.min(1, dt * 9)
		end
	end
	local spin, tilt = 0, 0
	local sinceSwing = time - h.swingAt
	if h.mode == "chase" then
		h.phase += dt * math.clamp(6 + h.speed * 0.17, 6, 17)
		local power = 0.95
		pose = Rig.run(h.phase, power)
		pose.body = CFrame.new(0, math.abs(math.cos(h.phase)) * 1.1, 0) * CFrame.Angles(-0.16, 0, math.sin(h.phase) * 0.13)
		pose.armR = CFrame.Angles(1.2 + math.sin(h.phase * 2) * 0.55, 0, 0.2) -- drums the air with his bat
		pose.armL = CFrame.Angles(0.8, 0, -0.5 - math.sin(h.phase) * 0.2)
		if slowSince then -- the bat goes up, very slowly
			local up = math.min(1, (time - slowSince) / 2.5)
			pose.armR = CFrame.Angles(1.2 + up * 1.7, 0, 0.2)
			pose.armL = CFrame.Angles(0.8 + up * 1.6, 0, -0.4)
		end
		local beat = math.floor(h.phase / math.pi)
		if beat ~= h.beat then
			h.beat = beat
			-- Tung, tung, tung... and a rest
			if beat % 4 ~= 3 then
				Sounds.play("Tung", loud, 1 + (beat % 4) * 0.09)
				h.bubble.Text = Config.Husatron.Calls[1 + (beat % 4) % #Config.Husatron.Calls]
			else
				h.bubble.Text = ""
			end
		end
	elseif h.mode == "leap" then
		local share = math.clamp(since / Config.Husatron.LeapSeconds, 0, 1)
		y = math.sin(share * math.pi) * 46
		pose = { armL = CFrame.Angles(2.6, 0, -0.4), armR = CFrame.Angles(2.6, 0, 0.4), legL = CFrame.Angles(0.7, 0, 0), legR = CFrame.Angles(-0.7, 0, 0) }
		h.bubble.Text = "WHEEEE!"
	elseif h.mode == "dance" then
		spin = since * 5
		y = math.abs(math.sin(since * 9)) * 2.2
		pose = { armL = CFrame.Angles(0, 0, -2.4 + math.sin(since * 9) * 0.5), armR = CFrame.Angles(0, 0, 2.4 - math.sin(since * 9) * 0.5), legL = CFrame.Angles(math.sin(since * 9) * 0.6, 0, 0), legR = CFrame.Angles(-math.sin(since * 9) * 0.6, 0, 0) }
		h.bubble.Text = "HA HA HA!"
	elseif h.mode == "fly" then
		local share = math.clamp(since / Config.Husatron.FlySeconds, 0, 1)
		y = math.sin(share * math.pi) * 26
		tilt = share * math.pi * 5.5
		pose = { armL = CFrame.Angles(2.6, 0, -0.6), armR = CFrame.Angles(2.6, 0, 0.6), legL = CFrame.Angles(0.8, 0, 0), legR = CFrame.Angles(-0.8, 0, 0) }
		h.bubble.Text = "NOOOO!"
	elseif h.mode == "trip" then -- flat on his face, with his feet in the air
		local down = math.min(1, since / 0.25)
		local up = math.clamp((Config.Husatron.TripSeconds - since) / 0.4, 0, 1)
		tilt = -1.45 * math.min(down, up)
		pose = { armL = CFrame.Angles(2.8, 0, -0.5), armR = CFrame.Angles(2.8, 0, 0.5), legL = CFrame.Angles(math.sin(since * 13) * 0.7, 0, 0), legR = CFrame.Angles(-math.sin(since * 13) * 0.7, 0, 0) }
		h.bubble.Text = "OOF!"
	else -- waiting outside, slapping his bat into his hand
		pose = Rig.idle(time)
		pose.armR = CFrame.Angles(1.1 + math.abs(math.sin(time * 4)) * 0.7, 0, -0.35)
		pose.armL = CFrame.Angles(1.1, 0, 0.35)
		h.bubble.Text = if Workspace:GetServerTimeNow() < start then "I'M WAITING..." else ""
	end
	if sinceSwing < 0.45 then -- the big swing
		pose.armR = CFrame.Angles(2.6 - sinceSwing / 0.45 * 3.4, 0, 0)
		spin = -sinceSwing * 3
	end
	Rig.pose(h.rig, CFrame.new(x, y, -d) * CFrame.Angles(0, h.face + spin, 0) * CFrame.Angles(tilt, 0, 0), pose)
	-- He touches you on your screen, so he hits you, however slow the connection is
	if h.mode == "chase" and not slowSince and far < Config.Husatron.CatchReach and not Runner.flying and time > touchedAt + 0.3 then
		touchedAt = time
		Ask:FireServer("touched")
	end
end

local function setMode(index: number)
	local h = hus
	local mode = MODES[index]
	if h and h.mode ~= mode then
		if h.mode == "leap" then
			local d, x = h.move.d, h.move.x
			local root = Runner.body()
			if root then
				local loud = math.clamp(1.1 - (root.Position - Vector3.new(x, 0, -d)).Magnitude / 170, 0, 1)
				Sounds.play("Land", loud)
			end
			pop(Vector3.new(x, 1, -d), Color3.fromRGB(230, 214, 180), 10)
		end
		h.mode, h.since = mode, os.clock()
	end
end

local function onSnap(snap: { number })
	local h = hus
	if not running or not h then
		return
	end
	setMode(snap[3])
	heard(h.move, snap[1], snap[2], false)
	h.speed = snap[4]
	for i, bot in bots do
		local at = 4 + (i - 1) * 4
		if snap[at + 4] then
			heard(bot.move, snap[at + 1], snap[at + 2], false)
			bot.state, bot.best = snap[at + 3], snap[at + 4]
		end
	end
end

-- PICKUPS
local near: ProximityPrompt? = nil -- the one you can pick up right now

-- "Hold E", or a button to hold on a phone
local function addPrompt(one: Pickup, rig: Rig.Rig, order: number)
	local spot = Instance.new("Attachment")
	spot.Position = Vector3.new(0, rig.height * 0.45, 0)
	spot.Parent = rig.spot
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PickUp"
	prompt.ActionText = "Pick up egg"
	prompt.ObjectText = ""
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = Config.HoldSeconds[order]
	prompt.MaxActivationDistance = Config.GrabReach
	prompt.RequiresLineOfSight = false
	prompt.PromptShown:Connect(function()
		near = prompt
		Hud.offer(prompt, "HOLD TO\nPICK UP")
	end)
	prompt.PromptHidden:Connect(function()
		if near == prompt then
			near = nil
			Runner.grabbing = false
			Hud.offer(nil)
		end
	end)
	prompt.PromptButtonHoldBegan:Connect(function()
		local state = State.now
		if state and #carry >= state.capacity then
			if os.clock() - fullAt > 1 then
				fullAt = os.clock()
				Hud.toast("Bag full! Tap Eggs to drop one.", "bad")
			end
		elseif not Runner.flying then
			Runner.grabbing = true
			Ask:FireServer("hold", one.id)
		end
	end)
	prompt.PromptButtonHoldEnded:Connect(function()
		Runner.grabbing = false
	end)
	prompt.Triggered:Connect(function()
		Runner.grabbing = false
		local state = State.now
		if not Runner.flying and not (state and #carry >= state.capacity) then
			Ask:FireServer("grab", one.id)
		end
	end)
	prompt.Parent = spot
end

local function showPickup(one: Pickup)
	local kind = Brainrots.ById[one.kind]
	local order = Brainrots.RarityById[kind.rarity].order
	local shell = Looks.eggKey(one.kind)
	local rig = Rig.new(Looks.get(shell), folder, Looks.fit(shell, 6.6 + order * 0.9, 11)) -- rarer is bigger
	Rig.pose(rig, CFrame.new(one.x, 0, -one.d) * CFrame.Angles(0, math.pi, 0), {})
	Rig.ground(rig, CFrame.new(one.x, 0.12, -one.d), rig.height * 0.8, true)
	one.rig = rig
	one.shown=nil
	one.clock=Displays.trackTag(rig,kind.rarity,#mine.kinds)
	one.shown=nil
	if not tour then
		addPrompt(one, rig, order)
	end
	if order >= 3 or one.mine then -- a ring of light under the good ones
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Cylinder
		ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
		ring.Material = Enum.Material.Neon
		ring.Color = if kind.rarity == "Fantastic" then Color3.fromRGB(255,202,38) else Brainrots.RarityById[kind.rarity].color
		ring.Transparency = 0.35
		ring.Size = Vector3.new(0.15, 10, 10)
		ring.CFrame = CFrame.new(one.x, 0.25, -one.d) * CFrame.Angles(0, 0, math.pi / 2)
		ring.Parent = rig.folder
	end
end

local function hidePickup(one: Pickup)
	if one.rig then
		if near and near:IsDescendantOf(one.rig.folder) then
			near = nil
			Runner.grabbing = false
			Hud.offer(nil)
		end
		Rig.remove(one.rig)
		one.rig, one.clock = nil, nil
	end
end

local function drawPickups(root: BasePart, time: number)
	local d = -root.Position.Z
	local made = 0
	local now = Workspace:GetServerTimeNow()
	for _, one in pickups do
		local gap = one.d - d
		if gap < AHEAD and gap > -BEHIND then
			if not one.rig then
				if made < 2 then -- a couple a frame, so nothing stutters
					made += 1
					showPickup(one)
				end
			else
				Rig.outline(one.rig :: Rig.Rig, gap)
			end
			if one.clock and one.gone<math.huge then
				local left=math.max(0,math.ceil(one.gone-now))
				if one.shown~=left then
					one.shown=left
					one.clock.Text=string.format("%d:%02d",left//60,left%60)
					one.clock.TextColor3=if left<=5 then Color3.fromRGB(255,78,61) else Ui.White
				end
			end
			if one.rig and gap < 110 then
				local pose = Rig.idle(time + one.id)
				Rig.pose(one.rig :: Rig.Rig, CFrame.new(one.x, 0, -one.d) * CFrame.Angles(0, math.pi + math.sin(time + one.id) * 0.5, 0), pose)
			end
		elseif one.rig then
			hidePickup(one)
		end
	end
end

local function setCarry(list: { string })
	carry = list
	Runner.weigh(list)
	Stack.set(mine, list, if #list > #mine.rigs then grabbedAt else nil)
	grabbedAt = nil
	local state = State.now
	Hud.carry(list, if state then state.capacity else Config.StartBackpack)
end

-- Other people racing right now would only be confusing, so they're hidden
local function hideOthers(hide: boolean)
	for _, player in Players:GetPlayers() do
		if player ~= Players.LocalPlayer and player.Character then
			for _, part in player.Character:GetDescendants() do
				if part:IsA("BasePart") or part:IsA("Decal") then
					(part :: any).LocalTransparencyModifier = if hide and player:GetAttribute("Racing") then 1 else 0
				end
			end
		end
	end
end

-- What Don Voltino says in their first long races: each thing once, one at a time, and most of
-- them just when it's in front of them
type Hint = { id: string, after: number, words: () -> string, now: (d: number) -> boolean }
local function always(): boolean
	return true
end
local HINTS: { Hint } = {
	{ id = "far", after = 3, words = function()
		return "Farther is harder, but rarer!"
	end, now = always },
	{ id = "power", after = 5, words = function()
		return "Grab the spinning power-ups!"
	end, now = function(d)
		return FunView.ahead(d, 110)
	end },
	{ id = "heavy", after = 12.5, words = function()
		return "The more you carry, the slower you are!"
	end, now = always },
	{ id = "bat", after = 8, words = function()
		return `{Hud.bats()} to bonk racers! They drop stuff!`
	end, now = function(d)
		if not FunView.on then
			return false
		end
		for _, bot in bots do
			if #bot.carry > 0 and math.abs(bot.move.seenD - d) < 45 then
				return true
			end
		end
		return false
	end },
	{ id = "trap", after = 24, words = function()
		return "Drop a trap to stop racers behind you!"
	end, now = function()
		return FunView.on
	end },
	{ id = "jump", after = 5, words = function()
		return "The ramps jump over the trucks!"
	end, now = function(d)
		return Runner.rampAhead(d, 130)
	end },
}
local function tips(state: State.State)
	local left: { Hint } = {}
	for _, one in HINTS do
		if not state.tips[one.id] then
			table.insert(left, one)
		end
	end
	if #left == 0 then
		return
	end
	task.spawn(function()
		local time, rest = -Config.LineUpSeconds, 0
		task.wait(0.1)
		local mine = start
		while running and start == mine and #left > 0 do
			local dt = task.wait(0.25)
			time += dt
			rest -= dt
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not root or rest > 0 or Talk.talking() then
				continue
			end
			for i, one in left do
				if time >= one.after and one.now(-root.Position.Z) then
					Talk.say(one.words(), 6)
					Ask:FireServer("tip", one.id)
					state.tips[one.id] = true
					table.remove(left, i)
					rest = 8
					break -- one at a time
				end
			end
		end
		if not running and rest > 2 then
			Talk.say("", 0) -- it was about a race that's over
		end
	end)
end

-- Before 3, 2, 1: the camera looks back at everyone on the line, and at who's waiting
-- outside behind them. Then it goes behind you.
local lining = false
local portal: BasePart? = nil
local function lineUp()
	local camera = Workspace.CurrentCamera
	if not lining or not camera then
		return
	end
	local left = start - Config.CountdownSeconds - Workspace:GetServerTimeNow()
	if left > 0 then
		local share = 1 - left / Config.LineUpSeconds
		local line = Config.StartD
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(Vector3.new(15 - share * 30, 9.5 - share * 2, -line - 33 + share * 5), Vector3.new(0, 6, -line + 14))
	else
		lining = false
		camera.CameraType = Enum.CameraType.Custom
		camera.CFrame = CFrame.lookAt(Vector3.new(0, 12, -Config.StartD + 15), Vector3.new(0, 4, -Config.StartD - 26))
	end
end

local function frame(dt: number)
	local root = Runner.body()
	if not root or not running then
		return
	end
	local time = os.clock()
	local since = slowSince
	local left = start + seconds - Workspace:GetServerTimeNow() + (if since then time - since else 0)
	if since and time - since > Config.First.waits then
		Runner.dash() -- didn't find the button
	end
	Hud.clock(left, seconds)
	lineUp()
	drawPickups(root, time)
	for _, bot in bots do
		drawBot(bot, dt, time)
	end
	drawHusatron(dt, time, root.Position)
	FunView.draw(root, time)
	if left < seconds then
		best = math.max(best, Economy.meters(root.Position.Z))
	end
end

local lastSlow = 0
local function slowFrame()
	if not running or os.clock() - lastSlow < 0.2 then
		return
	end
	lastSlow = os.clock()
	local root = Runner.body()
	local h = hus
	if not root or not h then
		return
	end
	local here = Economy.meters(root.Position.Z)
	local zone, index = Zones.at(here)
	Valleys.show(index)
	Hud.distance(here, zone.name, zone.color)
	local gap = math.sqrt((h.move.seenD + root.Position.Z) ^ 2 + (h.move.seenX - root.Position.X) ^ 2) / Config.StudsPerMeter
	Hud.husatron(gap)
	local list: { Hud.Row } = { { name = "You", meters = best, you = true } }
	for _, bot in bots do
		table.insert(list, { name = bot.friend.name, meters = bot.best / Config.StudsPerMeter, you = false, home = bot.home })
		if not bot.home and not bot.avatar and bot.friend.model then
			dress(bot) -- their avatar has arrived
		end
	end
	table.sort(list, function(a, b)
		return a.meters > b.meters
	end)
	Hud.standings(list)
	if first or glance then -- shows them what to do: grab that one, and bring it home
		local goal: Vector3?, words = nil, ""
		if #carry > 0 then
			if first then
				goal, words = Vector3.new(0, 0, -6), "RUN HOME!"
			else
				words = "RUN!"
			end
		else
			for _, one in pickups do
				if one.mine and (first or Workspace:GetServerTimeNow() >= start) then
					goal, words = Vector3.new(one.x, 0, -one.d), if glance then "GET IT!" else "GRAB IT!"
				end
			end
		end
		if RaceView.pointing ~= words then
			RaceView.pointing = words
			Arrow.to(goal, words)
			if first then
				Talk.task(if #carry > 0 then "Nice! Now bring it to your base!" elseif goal then `{Hud.holds()} next to it to grab it!` else nil)
			end
		end
	end
	hideOthers(true)
end

local function stop()
	running, first, tour, glance = false, false, false, false
	WallView.stop()
	RaceView.pointing = nil
	Talk.task(nil)
	slowMotion(false)
	Hud.alert(nil)
	if lining then
		lining = false
		local camera = Workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Custom
		end
	end
	if portal then
		portal.LocalTransparencyModifier = 0
	end
	for _, one in pickups do
		hidePickup(one)
	end
	for _, bot in bots do
		Stack.clear(bot.stack)
	end
	table.clear(pickups)
	table.clear(kinds)
	table.clear(bots)
	hus = nil
	FunView.stop()
	folder:ClearAllChildren()
	Runner.racing, Runner.held = false, false
	hideOthers(false)
	Hud.racing(false)
	Valleys.show(1)
end

-- The doors are solid. Yours opens for you if you have the pass, once a race.
local doors: { BasePart } = {}
local visited: { [number]: number } = {} -- until when
local function openDoors()
	if #doors == 0 then
		for _, one in Workspace:WaitForChild("Map"):WaitForChild("Track"):WaitForChild("Vip"):GetChildren() do
			if one.Name == "Door" then
				table.insert(doors, one :: BasePart)
			end
		end
		table.sort(doors, function(a, b) -- the server counts them from the start too
			return a.Position.Z > b.Position.Z
		end)
	end
	local pass = State.now ~= nil and State.now.passes.vip == true
	for i, door in doors do
		door.CanCollide = not (pass and running and (not visited[i] or os.clock() < visited[i]))
	end
end

local BONKS = { "BONK!", "POW!", "WHAM!", "HUSS OFF!", "TIMBER!" }
local EVENTS: { [string]: (...any) -> () } = {}
local card: Frame? = nil -- the results of the last race

local function addPickup(one: any)
	pickups[one.id] = { id = one.id, d = one.d, x = one.x, kind = one.kind, gone = one.gone, mine = one.mine, dropped = one.dropped, rig = nil }
	kinds[one.id] = one.kind
end

function EVENTS.start(info: any)
	Looks.shuffleEggs()
	stop()
	Hud.caption(nil)
	Talk.say("", 0) -- what was being said at home
	Panels.close()
	if card then
		card:Destroy()
		card = nil
	end
	running = true
	start, seconds, first, tour, glance = info.start, info.seconds, info.first, info.jumps ~= nil, false
	best = 0
	for _, one in info.pickups do
		addPickup(one)
	end
	local friends = Friends.pick(#info.bots)
	for i, one in info.bots do
		local bot: Bot = {
			index = i, friend = friends[i], move = mover(one.d, one.x), state = 1, best = 0, rig = nil, avatar = nil, feet = 3, track = nil,
			carry = {}, stack = Stack.new(3, 3), phase = i, arc = nil, tag = nil,
			face = 0, home = false,
		}
		bots[i] = bot
		dress(bot)
	end
	makeHusatron()
	Runner.reset(info.husses, info.hussSeconds)
	Runner.racing, Runner.held = true, true
	Runner.saving = first
	table.clear(visited)
	openDoors()
	setCarry({})
	Hud.racing(true)
	FunView.begin(info, folder)
	WallView.begin()
	lining = true
	if not portal then
		portal = Workspace:WaitForChild("Map"):WaitForChild("Gate"):WaitForChild("Portal") :: BasePart
	end
	if portal then
		portal.LocalTransparencyModifier = 1 -- so you can see him through the entrance
	end
	if State.now and not first and not tour then
		tips(State.now)
	end
	Ask:FireServer("tip", "race")
	task.spawn(function()
		local mineStart = start
		local last = 0
		while running and start == mineStart do
			local wait = math.ceil(start - Workspace:GetServerTimeNow())
			if wait <= 0 then
				break
			end
			if wait ~= last and wait <= Config.CountdownSeconds then
				last = wait
				Hud.shout(tostring(wait), Ui.Yellow, 0.95)
				Sounds.play("Tick", 1, 1.2)
				if hus then
					Sounds.play("Tung", 0.7, 0.9 + (3 - wait) * 0.12)
				end
			end
			task.wait()
		end
		if running and start == mineStart then
			Runner.held = false
			Sounds.play("Go")
			Hud.shout("GO!", Ui.Money, 1)
			if info.jumps then
				task.wait(info.jumps - 0.35)
				if running and start == mineStart then
					Hud.cover(0.3)
					Sounds.play("Whoosh", 1, 0.6)
				end
			end
			local rare = info.surprise
			if rare then
				task.wait(1.6)
				if running and start == mineStart then
					local rarity = Brainrots.RarityById[Brainrots.ById[rare.kind].rarity]
					local far = Economy.meters(-rare.d)
					Hud.alert(`A {string.upper(rarity.id)} MYSTERY EGG SPAWNED\nIN {string.upper((Zones.at(far)).name)}!`, rarity.color)
					Sounds.play("Win", 1, 0.7)
				end
			end
		end
	end)
end

-- In the middle of the race: everyone is suddenly in a valley far away
function EVENTS.jump(info: any)
	if not running then
		return
	end
	glance, start, seconds, best = true, info.start, info.seconds, 0
	WallView.stop()
	Runner.reset(info.husses, info.hussSeconds)
	Runner.racing = true
	for i, one in info.bots do
		if bots[i] then
			bots[i].move = mover(one.d, one.x)
		end
	end
	if hus then
		hus.move = mover(info.from - Config.Husatron.LandBehind, 0)
	end
	Runner.held = true
	Hud.uncover(0.45)
	do
		local root, camera = Runner.body(), Workspace.CurrentCamera
		if root and camera then
			-- First right in front of the rare one, then back to where you stand
			local behind = CFrame.lookAt(Vector3.new(0, 13, -info.from + 18), Vector3.new(0, 5, -info.from - 40))
			local near = behind
			for _, one in pickups do
				if one.kind == Config.Glance.kind then
					near = CFrame.lookAt(Vector3.new(one.x + 3, 9, -one.d + 27), Vector3.new(one.x, 12.5, -one.d))
				end
			end
			camera.CFrame = near
			local mineStart, stay = start, Config.Glance.wait - 0.7
			Scene.play(function(time)
				if not running or start ~= mineStart or time > stay + 0.7 then
					return nil
				end
				local share = math.clamp((time - stay) / 0.6, 0, 1)
				return near:Lerp(behind, share * share * (3 - 2 * share))
			end, true)
		end
		local rarity = Brainrots.RarityById[Brainrots.ById[Config.Glance.kind].rarity]
		Hud.alert(`A {string.upper(rarity.id)} MYSTERY EGG SPAWNED\nIN THIS BIOME!`, rarity.color)
		Sounds.play("Win", 1, 0.7)
	end
	local mineStart = start
	task.delay(start - Workspace:GetServerTimeNow(), function()
		if running and start == mineStart then
			Runner.held = false
			Sounds.play("Go")
			Hud.shout("GET IT!", Ui.Money, 1)
		end
	end)
end

function EVENTS.took(by: number, id: number)
	local one = pickups[id]
	if not one then
		return
	end
	local color = Brainrots.RarityById[Brainrots.ById[one.kind].rarity].color
	if one.rig then
		pop(Vector3.new(one.x, 3, -one.d), color, if by == 0 then 10 else 4)
	end
	if by == 0 then
		grabbedAt = Vector3.new(one.x, 0.5, -one.d)
		Sounds.play("Grab", 1, 1 + #carry * 0.08)
		words(Vector3.new(one.x, 6, -one.d), "Mystery Egg", color, 2.4)
	elseif bots[by] then
		table.insert(bots[by].carry, one.kind)
		Stack.set(bots[by].stack, bots[by].carry, Vector3.new(one.x, 0.5, -one.d))
	end
	hidePickup(one)
	pickups[id] = nil
end

EVENTS.new = addPickup

-- The time of these is up, and others take their places
function EVENTS.swap(gone: { number }, new: { any })
	for _, id in gone do
		local one = pickups[id]
		if one then
			if one.rig then
				pop(Vector3.new(one.x, 3, -one.d), Ui.White, 5)
			end
			hidePickup(one)
			pickups[id] = nil
		end
	end
	for _, one in new do
		addPickup(one)
	end
end

-- Hit by a truck
function EVENTS.truck(toD: number, toX: number)
	local root = Runner.body()
	if root then
		pop(root.Position, Ui.White, 14)
	end
	Sounds.play("Bonk")
	Hud.shout("BEEP BEEP!", Ui.Yellow, 1.1)
	Runner.fling(toD, toX, function()
		Sounds.play("Land", 0.6, 1.3)
	end)
	Sounds.play("Whoosh", 1, 0.8)
end

function EVENTS.vip(who: number, room: number)
	visited[room] = os.clock() + Config.VipSeconds
	task.delay(Config.VipSeconds + 0.1, openDoors)
	Sounds.play("Win")
	local bot = bots[who]
	Hud.toast(if bot then `V.I.P! The Husatron is after {bot.friend.name} now!` else "V.I.P! The Husatron leaves you alone!", "big")
end

-- The test menu goes past closed valleys
function EVENTS.open()
	WallView.stop()
end

function EVENTS.vipOnly()
	Hud.toast("V.I.P only! You can get the pass in the SHOP", "info")
end

-- A disaster changed one
function EVENTS.mutated(id: number, kind: string)
	local one = pickups[id]
	if not one then
		return
	end
	kinds[id] = kind
	local shown = one.rig ~= nil
	hidePickup(one)
	one.kind = kind
	if shown then
		local _, mutation = Storms.split(kind)
		pop(Vector3.new(one.x, 3, -one.d), Storms.ById[mutation :: string].color, 8)
		showPickup(one)
	end
end

function EVENTS.carry(list: { string })
	setCarry(list)
end

-- The one you just took got a trait from the Husatron
function EVENTS.trait(id: string, d: number, x: number)
	local trait = Traits.ById[id]
	if trait then
		pop(Vector3.new(x, 5, -d), trait.color, 12)
		Sounds.play("Bonk", 0.6, 1.4)
		Hud.shout(`{string.upper(trait.name)}!`, trait.color, 1.2)
		Hud.toast(`The Husatron gave it a trait: {trait.name}! {trait.bonus}x money`, "good")
	end
end

function EVENTS.full()
	Hud.toast("Your backpack is full!", "bad")
end

-- A lost brainrot tumbles away and is gone
local function tumble(kind: string, from: Vector3)
	local rig = Rig.new(Looks.get(Looks.eggKey(kind)), folder, 0.6)
	local started = os.clock()
	local side = (math.random() - 0.5) * 40
	local loop: RBXScriptConnection
	loop = RunService.PreRender:Connect(function()
		local t = os.clock() - started
		if t > 1.1 or not rig.folder.Parent then
			loop:Disconnect()
			pop(from + Vector3.new(side, 4, 14), Ui.White, 8)
			Rig.remove(rig)
			return
		end
		Rig.pose(rig, CFrame.new(from + Vector3.new(side * t, 34 * t - 32 * t * t, 13 * t)) * CFrame.Angles(t * 9, t * 6, 0), {})
	end)
end

function EVENTS.caught(lost: { string }, d: number, x: number, toD: number, toX: number, left: { string }, saved: boolean?)
	local h = hus
	if h then
		h.swingAt = os.clock()
	end
	local at = Vector3.new(x, 5, -d)
	Sounds.play("Bonk")
	Hud.shout("BONK!", Ui.Red, 1.1)
	pop(at, Ui.Yellow, 16)
	for _, kind in lost do
		tumble(kind, at)
	end
	setCarry(left)
	Runner.fling(toD, toX, function()
		Sounds.play("Land", 0.6, 1.3)
	end)
	Sounds.play("Whoosh", 1, 0.8)
	if saved then
		Hud.toast("Your helmet saved your eggs! Run!", "good")
	elseif #lost > 0 then
		Hud.toast(if #lost == 1 then `Your egg is gone! Run!` else `All {#lost} eggs are gone! Run!`, "bad")
	else
		Hud.toast("You got bonked! Run!", "bad")
	end
end

local function lookAhead()
	local root, camera = Runner.body(), Workspace.CurrentCamera
	if root and camera then
		local way = root.CFrame.LookVector
		camera.CFrame = CFrame.lookAt(root.Position - way * 16 + Vector3.new(0, 9, 0), root.Position + way * 12)
	end
end

-- In their first race he never gets them, only almost
function EVENTS.slow()
	Runner.saving = false
	Runner.grabbing = false
	slowMotion(true)
end

function EVENTS.missed(hussed: boolean?, lasts: number?)
	slowMotion(false)
	Runner.saving = false
	seconds = lasts or seconds
	local h = hus
	if h then
		h.swingAt = os.clock()
		pop(Vector3.new(h.move.seenX, 1, -h.move.seenD), Color3.fromRGB(230, 214, 180), 14)
	end
	Sounds.play("Whoosh", 1, 0.7)
	Sounds.play("Land", 1)
	if hussed then
		Sounds.play("Bonk", 1, 0.6)
		shake(1)
	end
	Hud.shout(if hussed then "HUSSED HIM!" else "THAT WAS CLOSE!", Ui.Yellow, 1.6)
end

-- A huss right next to him: this has to feel big
function EVENTS.hussed(pay: number)
	local h = hus
	if h then
		h.swingAt = os.clock()
		local at = Vector3.new(h.move.seenX, 4, -h.move.seenD)
		pop(at, Color3.fromRGB(255, 226, 120), 22)
		pop(at - Vector3.new(0, 3, 0), Color3.fromRGB(230, 214, 180), 16)
		words(at + Vector3.new(0, 6, 0), "BONK!", Ui.Yellow, 5)
	end
	shake(1)
	Sounds.play("Bonk", 1, 0.6)
	Sounds.play("Land", 1, 0.8)
	Sounds.play("Whoosh", 1, 0.7)
	if pay > 0 then
		EVENTS.close(pay)
	end
	Hud.shout(if pay > 0 then "CLOSE CALL!" else "HUSSED HIM!", Ui.Yellow, 1.3)
end

-- He almost had them, and they got away
function EVENTS.close(pay: number)
	Sounds.play("Cash", 1)
	Hud.shout("CLOSE CALL!", Ui.Money, 1.2)
	local root = Runner.body()
	if root then
		words(root.Position + Vector3.new(0, 5, 0), `+${Economy.short(pay)}`, Ui.Money, 3)
	end
end

-- Back home from the far valley
function EVENTS.woke()
	stop()
	setCarry({})
	Hud.caption(nil)
	Sounds.play("Whoosh", 1, 0.6)
	lookAhead()
end

-- Meteors, only for them
function EVENTS.meteor(kind: string, slot: number)
	RaceView.meteor = { kind = kind, slot = slot }
end

function EVENTS.caughtBot(who: number, count: number, toD: number, toX: number)
	local bot = bots[who]
	local h = hus
	if not bot or not h then
		return
	end
	h.swingAt = os.clock()
	local at = Vector3.new(bot.move.seenX, 4, -bot.move.seenD)
	bot.arc = { from = at, to = Vector3.new(toX, 0, -toD), at = os.clock() }
	for _ = 1, count do
		local kind = table.remove(bot.carry)
		if kind then
			tumble(kind, at)
		end
	end
	Stack.set(bot.stack, bot.carry)
	local root = Runner.body()
	if root and (root.Position - at).Magnitude < 200 then
		Sounds.play("Bonk", 0.5)
		words(at + Vector3.new(0, 5, 0), "BONK!", Ui.Red, 4)
	end
end

-- A bot ran back out with its brainrots
function EVENTS.botHome(who: number, first: boolean)
	local bot = bots[who]
	if not bot then
		return
	end
	bot.home = true
	Stack.clear(bot.stack)
	if bot.avatar then
		bot.avatar:Destroy()
		bot.avatar = nil
	end
	if bot.rig then
		Rig.remove(bot.rig)
		bot.rig = nil
	end
end

-- Your bat hit one of them: off they go, and what they carried is yours to take
function EVENTS.batted(who: number, toD: number, toX: number, dropped: { any })
	local bot = bots[who]
	if not bot then
		return
	end
	local at = Vector3.new(bot.move.seenX, 4, -bot.move.seenD)
	bot.arc = { from = at, to = Vector3.new(toX, 0, -toD), at = os.clock() }
	table.clear(bot.carry)
	Stack.set(bot.stack, bot.carry)
	for _, one in dropped do
		addPickup(one)
		pop(Vector3.new(one.x, 2, -one.d), Brainrots.RarityById[Brainrots.ById[one.kind].rarity].color, 6)
	end
	pop(at, Ui.Yellow, 16)
	words(at + Vector3.new(0, 5, 0), BONKS[math.random(#BONKS)], Ui.Yellow, 4.4)
	shake(0.7)
	Sounds.play("Bonk", 1, 1.05 + math.random() * 0.2)
	Sounds.play("Land", 0.5, 1.3)
	if #dropped > 0 then
	end
end

-- One of them wants yours: the bat goes up, so there's a moment to get away
function EVENTS.lift(who: number)
	local bot = bots[who]
	if bot and not bot.bat and not bot.home then
		bot.bat = { rig = FunView.makeBat(false, 1.25), at = os.clock() }
		words(Vector3.new(bot.move.seenX, 9, -bot.move.seenD), "!", Ui.Red, 5)
		Sounds.play("Tick", 1, 1.5)
	end
end

function EVENTS.whiff(who: number)
	local bot = bots[who]
	if bot then
		words(Vector3.new(bot.move.seenX, 8, -bot.move.seenD), "MISSED!", Ui.White, 3)
		Sounds.play("Whoosh", 0.6, 1.4)
	end
end

function EVENTS.struck(who: number, toD: number, toX: number, left: { string }, lost: any)
	local root, bot = Runner.body(), bots[who]
	if root then
		pop(root.Position, Ui.Yellow, 14)
		words(root.Position + Vector3.new(0, 5, 0), "BONK!", Ui.Red, 4)
	end
	Sounds.play("Bonk", 1, 1.15)
	setCarry(left)
	addPickup(lost)
	Runner.fling(toD, toX, function()
		Sounds.play("Land", 0.6, 1.3)
	end)
	Hud.toast(`{if bot then bot.friend.name else "A racer"} bonked you! Grab your egg back!`, "bad")
end

-- The shield took it. who is 0 if it was the Husatron.
function EVENTS.shielded(who: number)
	FunView.shieldGone()
	local root = Runner.body()
	if root then
		pop(root.Position, Config.Powers.ById.shield.color, 22)
	end
	local h = hus
	if who == 0 and h then
		h.swingAt = os.clock()
	end
	shake(0.7)
	Sounds.play("Bonk", 1, 1.5)
	Hud.shout("BLOCKED!", Config.Powers.ById.shield.color, 1.2)
end

function EVENTS.power(id: number, kind: string)
	local at, rules = FunView.take(id, kind)
	if at then
		pop(at, rules.color, 14)
	end
	Hud.shout(`{rules.name}!`, rules.color, 1)
	Hud.toast(rules.about, "good")
end

EVENTS.powers = FunView.add
EVENTS.snare = FunView.snare
EVENTS.snareEnd = FunView.snareEnd

function EVENTS.tossed(kind: string, d: number, x: number)
	tumble(kind, Vector3.new(x, 4, -d))
	Sounds.play("Whoosh", 0.6, 1.2)
end

-- Turns the camera to where you've been put, so you see your base and not a wall

-- After their look at the far valley: the brainrot they almost got floats over them for a moment
local DREAM_SECONDS = 6
function RaceView.closeResults()
	if card then
		card:Destroy()
	end
end

function RaceView.dream()
	RaceView.dreaming = true
	Hud.quiet(true)
	Arrow.to(nil)
	-- The one they almost got, and what it takes
	local kind = Brainrots.ById[Config.Glance.kind]
	local zone = Zones.at(Config.Glance.meters)
	local speed = (State.now :: State.State).speedShown
	local rig = Rig.new(Looks.get(kind.id), Workspace, Looks.fit(kind.id, 7, 7.5))
	rig.folder.Name = "Dream"
	local rarity = Brainrots.RarityById[kind.rarity]
	Hud.aim(kind.name, rarity.color, `Speed {Economy.short(speed)} / {Economy.short(zone.needs)}`, speed / zone.needs)
	Talk.say(`Too slow! You need {Economy.short(zone.needs)} speed for this one.`, DREAM_SECONDS - 0.5)
	local shine = Instance.new("PointLight")
	shine.Color, shine.Range, shine.Brightness = rarity.color, 26, 1.4
	shine.Parent = rig.spot
	Sounds.play("Win", 1, 0.8)
	-- From the side of the COLLECT ZONE without the court, so they and the whole brainrot are in view
	local plot = (State.now :: State.State).plot
	local _, court = Plots.court(plot)
	local way = Plots.place(plot):VectorToWorldSpace(Vector3.new(-court, 0, 0.05))
	Scene.play(function()
		local root = Runner.body()
		return if RaceView.dreaming and root then CFrame.lookAt(root.Position + way * 21 + Vector3.new(0, 4, 0), root.Position + Vector3.new(0, 6.5, 0)) else nil
	end)
	local began = os.clock()
	local loop: RBXScriptConnection
	loop = RunService.PreRender:Connect(function()
		local time = os.clock() - began
		local root = Runner.body()
		if time > DREAM_SECONDS or running or not root then
			loop:Disconnect()
			Rig.remove(rig)
			RaceView.dreaming = false
			Hud.aim(nil)
			Hud.quiet(false)
			return
		end
		local grow = math.min(1, time / 0.5, (DREAM_SECONDS - time) / 0.5) -- comes down, and goes up again
		local at = root.Position + Vector3.new(0, 4 + (1 - grow) * 16 + math.sin(time * 2) * 0.3, 0)
		Rig.pose(rig, CFrame.lookAt(at, at + way) * CFrame.Angles(0, math.sin(time * 1.3) * 0.5, 0), Rig.idle(time))
	end)
end

local PLACES = { "1st", "2nd", "3rd", "4th", "5th", "6th" }
function EVENTS.finish(info: any)
	local names = {}
	for i, bot in bots do
		names[i] = bot.friend.name
	end
	stop()
	Sounds.play(if info.place <= 3 then "Win" else "Go")
	RaceView.results(info, names)
	Stack.clear(mine)
	lookAhead()
end

-- Spawned at home, or sent to a shop
function EVENTS.moved(to: CFrame)
	local camera = Workspace.CurrentCamera
	if camera and not running then
		camera.CFrame = CFrame.lookAt(to.Position - to.LookVector * 16 + Vector3.new(0, 8, 0), to.Position + to.LookVector * 12)
	end
end

-- Walked back out through the entrance
function EVENTS.left(list: { string }, bonus: number)
	stop()
	Sounds.play("Win")
	Stack.clear(mine)
	if bonus > 0 then
		Hud.toast(`FIRST ONE BACK! +${bonus}`, "good")
	end
	Hud.toast(if #list > 0 then `You got out with {#list} egg{if #list > 1 then "s" else ""}!` else "You left the race", if #list > 0 then "big" else "info")
	lookAhead()
end

-- They brought a rare one home: a look at it in its place, in a ring of its own color
local function celebrate(kind: string, slot: number?)
	local one = Brainrots.ById[kind]
	local rarity = Brainrots.RarityById[one.rarity]
	local state = State.now :: State.State
	RaceView.closeResults()
	Hud.quiet(true)
	Hud.caption({ { words = `{string.upper(one.rarity)}!`, color = rarity.color, rainbow = rarity.order >= 5 }, { words = one.name, color = Ui.White }, { words = `+${Economy.short(one.income * state.bonus)}/s`, color = Ui.Money } })
	Sounds.play("Win", 1, 0.8)
	Sounds.play("Land", 0.7)
	local root = Runner.body()
	local at = if root then root.Position + Vector3.new(0, 4, 0) else Vector3.zero
	local shine = Instance.new("Part")
	shine.Name, shine.Transparency, shine.Anchored = "Shine", 1, true
	shine.CanCollide, shine.CanQuery, shine.CanTouch = false, false, false
	shine.Size = Vector3.new(1, 1, 1)
	if slot then
		local base = Plots.place(state.plot)
		local index = slot
		local function target(): Vector3
			return (base * Plots.roam(index,Economy.slots(state.baseLevel),Workspace:GetServerTimeNow())).Position + Vector3.new(0,3,0)
		end
		at = target()
		Scene.play(function(time)
			at = target()
			if time > 3.2 or not Hud.quieted() then return nil end
			shine.Position = at
			return CFrame.lookAt(Vector3.new(base.Position.X,8,at.Z-9),at)
		end)
	end
	shine.Position = at
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = rarity.color, 22, 1.6
	light.Parent = shine
	shine.Parent = folder
	for i = 0, 3 do
		task.delay(0.3 + i * 0.6, function()
			pop(at + Vector3.new(0, 2, 0), if i % 2 == 0 then rarity.color else Ui.Yellow, 18)
			Sounds.play("Pop", 0.7, 1 + i * 0.15)
		end)
	end
	task.delay(3.3, function()
		shine:Destroy()
		Hud.caption(nil)
		Hud.quiet(false)
	end)
end

function EVENTS.home(count: number)
	Stack.clear(mine)
	RaceView.closeResults()
	if count == 0 then Hud.toast("Your egg is ready! Go and hatch it.","good") return end
	Sounds.play("Pop")
	Hud.toast(if count == 1 then "Egg timer started!" else `{count} egg timers started!`, "info")
end

local nextReveal = 0
-- Out of the egg comes: a brainrot they never had, or a really rare one, gets a look of its own.
-- Later on an ordinary one is only a line of text.
function EVENTS.eggReady(kind: string, slot: number?, kept: boolean, new: boolean?)
	local one = Brainrots.ById[kind]
	if not one then return end
	local order = Brainrots.RarityById[one.rarity].order
	if not running and State.now and slot and (order >= 5 or (new and (order >= 2 or State.now.races <= 5))) and os.clock() >= nextReveal and not Hud.quieted() then
		nextReveal = os.clock() + 3.5
		celebrate(kind, slot)
	end
	if kept then
		local rate = Economy.short(one.income * (if State.now then State.now.bonus else 1))
		local suffix = if slot then `+${rate}/s` else "In storage"
		Hud.toast(`Hatched {one.name} • {suffix}`, "good")
	else
		Hud.toast(`Hatched {one.name} • Sold because storage is full`, "info")
	end
end

function EVENTS.cash(_index: number, amount: number)
	Sounds.play("Cash", 0.8)
	local root = Runner.body()
	if root then
		words(root.Position + Vector3.new(0, 4, 0), `+${Economy.short(amount)}`, Ui.Money, if _index == 0 then 5 else 2)
		if _index == 0 then
			pop(root.Position + Vector3.new(0, 3, 0), Ui.Money, 26)
			Sounds.play("Win", 0.7, 1.3)
		end
	end
end

function EVENTS.away(amount: number)
	Hud.toast(`Your base made ${Economy.short(amount)} while you were away!`, "big")
end

-- The card after a race
function RaceView.results(info: any, names: { [number]: string })
	if card then
		card:Destroy()
	end
	local tall = 284 + #info.results * 27
	local new = Ui.box("Results", UDim2.new(1, -172, 0.5, 0), UDim2.fromOffset(360, tall), Vector2.new(1, 0.5), Ui.Panel, Hud.gui, 18)
	card = new
	Ui.text("Place", `{PLACES[info.place] or info.place} PLACE!`, UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 46), 42, new, if info.place == 1 then Ui.Yellow else Ui.White)
	Ui.text("Prize", `+${Economy.short(info.prize)}`, UDim2.fromOffset(0, 54), UDim2.new(1, 0, 0, 34), 30, new, Ui.Money)
	Ui.text("Meters", (if info.record then `{info.meters}m  NEW RECORD!` else `{info.meters}m`) .. (if (info.hits or 0) > 0 then `   {info.hits} bonk{if info.hits > 1 then "s" else ""}!` else ""), UDim2.fromOffset(0, 88), UDim2.new(1, 0, 0, 28), 23, new, if info.record then Ui.Yellow else Ui.White)
	for i, row in info.results do
		local you = row.who == 0
		local left = Ui.text("Row", `{i}. {if you then "You" else names[row.who] or "Racer"}`, UDim2.fromOffset(18, 96 + i * 27), UDim2.fromOffset(200, 26), 20, new, if you then Ui.Yellow else Ui.White)
		left.TextXAlignment, left.TextTruncate, left.TextWrapped = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd, false
		Ui.text("Count", `{row.meters}m   x{row.count}`, UDim2.new(1, -140, 0, 96 + i * 27), UDim2.fromOffset(124, 26), 20, new, if you then Ui.Yellow else Ui.White).TextXAlignment = Enum.TextXAlignment.Right
	end
	-- What they are closest to
	local state = State.now
	if state then
		local goal = Goals.next(state)
		local part = Ui.group("Next", UDim2.new(0.5, 0, 1, -72), UDim2.fromOffset(324, 58), Vector2.new(0.5, 1), new)
		local what = Ui.text("What", goal.words, UDim2.new(), UDim2.new(1, 0, 0, 25), 20, part, Ui.Yellow)
		Ui.fit(what, 20)
		local bar = Ui.box("Bar", UDim2.fromOffset(0, 28), UDim2.new(1, 0, 0, 26), Vector2.zero, Color3.fromRGB(24, 26, 38), part, 8)
		Ui.box("Fill", UDim2.new(), UDim2.fromScale(math.max(0.04, goal.share), 1), Vector2.zero, Ui.Green, bar, 8)
		Ui.text("Detail", goal.detail, UDim2.new(), UDim2.fromScale(1, 1), 18, bar).ZIndex = 3
	end
	local close = Ui.button("Ok", if #info.kinds > 0 then `NICE! {#info.kinds} EGG{if #info.kinds > 1 then "S" else ""}` else "OK", UDim2.new(0.5, 0, 1, -14), UDim2.fromOffset(320, 50), Vector2.new(0.5, 1), Ui.Green, new, 26)
	close.Activated:Connect(function()
		new:Destroy()
	end)
	Ui.bounce(new)
	task.delay(12, function()
		new:Destroy()
	end)
end

function RaceView.begin()
	State.watch(openDoors)
	Runner.onHuss = function()
		local root = Runner.body()
		if root then
			words(root.Position + Vector3.new(0, 5, 0), "HUSS!", Ui.White, 2.6)
			pop(root.Position - Vector3.new(0, 2.4, 0), Color3.fromRGB(235, 230, 215), 6)
		end
	end
	Runner.onEmpty = function()
		Hud.toast("No husses left! The basketball court at your base gives you more.", "info")
	end
	folder = Instance.new("Folder")
	folder.Name = "Race"
	folder.Parent = Workspace
	Hands.start()
	FunView.start()
	Runner.onJump = function()
		local root = Runner.body()
		if root then
			pop(root.Position - Vector3.new(0, 2.4, 0), Color3.fromRGB(255, 180, 70), 12)
			words(root.Position + Vector3.new(0, 5, 0), "WHEEE!", Ui.White, 3)
		end
	end
	mine = Stack.new(3, 10, "MyPile")
	mine.landed = function() -- it's on the pile: the arms give, and there's a little burst of its color
		local character = Players.LocalPlayer.Character
		local top = mine.rigs[#mine.rigs]
		if character and top then
			Hands.push(character)
			local one = Brainrots.ById[mine.kinds[#mine.kinds]]
			pop(top.spot.Position + Vector3.new(0, 1, 0), Brainrots.RarityById[one.rarity].color, 12)
			Sounds.play("Pop", 0.6, 0.9 + #mine.rigs * 0.1)
		end
	end;
	(Remotes:WaitForChild("Race") :: RemoteEvent).OnClientEvent:Connect(function(what: string, ...: any)
		local act = EVENTS[what]
		if act then
			act(...)
		end
	end);
	(Remotes:WaitForChild("Snap") :: UnreliableRemoteEvent).OnClientEvent:Connect(onSnap)
	table.insert(loops, RunService.PreRender:Connect(function(dt)
		frame(dt)
		slowFrame()
		shaking()
		local character = Players.LocalPlayer.Character
		local head = character and character:FindFirstChild("Head") :: BasePart?
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if character then
			Hud.gui:SetAttribute("RaceEggs",#mine.kinds)
			Hands.hold(character, #mine.rigs > 0)
		end
		if head and root and #mine.rigs > 0 then -- turned like the body, because heads nod
			local up = head.Position + root.CFrame.UpVector * (head.Size.Y / 2 + PALMS)
			Stack.place(mine, CFrame.new(up) * root.CFrame.Rotation, os.clock(), dt)
		end
	end))
	local input=game:GetService("UserInputService")
	local action=Ui.button("EggAction","Place Egg",UDim2.new(.5,0,1,-155),UDim2.fromOffset(235,49),Vector2.new(.5,1),Ui.Green,Hud.gui,22)
	local caption=action:FindFirstChild("Words") :: TextLabel
	action.Visible=false
	-- For a thumb it's big and above SPRINT, clear of the words. On a computer it sits in the middle.
	local thumb:boolean?=nil
	local function place()
		if thumb==Hud.touch() then return end
		thumb=Hud.touch()
		action.AnchorPoint=if thumb then Vector2.new(1,1) else Vector2.new(.5,1)
		action.Position=if thumb then UDim2.new(1,-104,1,-186) else UDim2.new(.5,0,1,-155)
		action.Size=if thumb then UDim2.fromOffset(250,86) else UDim2.fromOffset(235,49)
		caption.TextSize=if thumb then 32 else 22
	end
	place()
	local held:Rig.Rig?=nil
	local shownKind:string?=nil
	local previous=0
	local cooldown=0
	local nestId:number?=nil
	local function useEgg()
		local state=State.now
		if not action.Visible or not state or not Hud.free() or Hud.quieted() or Runner.racing or os.clock()<cooldown then return end
		cooldown=os.clock()+.32
		if nestId then
			Ask:FireServer("openEgg",nestId)
		else
			Ask:FireServer("placeEgg",Hud.gui:GetAttribute("HeldEgg"),#state.holding)
		end
	end
	action.Activated:Connect(useEgg)
	input.InputBegan:Connect(function(key,used)
		if not used and (key.KeyCode==Enum.KeyCode.E or key.KeyCode==Enum.KeyCode.ButtonX) then useEgg() end
	end)
	RunService.PreRender:Connect(function()
		local state=State.now
		local char=Players.LocalPlayer.Character
		local root=char and char:FindFirstChild("HumanoidRootPart")
		local hand=char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
		local available=state and root and hand and not Runner.racing and not Players.LocalPlayer:GetAttribute("Racing")
		local count=if available and state then #state.holding else 0
		if count~=previous then
			Hud.gui:SetAttribute("HeldEgg",if count>previous then previous+1 else 0)
			previous=count
		end
		local index=Hud.gui:GetAttribute("HeldEgg") or 0
		local kind=if available and state then state.holding[index] else nil
		if kind~=shownKind then
			if held then Rig.remove(held) held=nil end
			shownKind=kind
			if kind and char then
				local human=char:FindFirstChildOfClass("Humanoid")
				if human then human:UnequipTools() end
				local shell=Looks.eggKey(kind)
				held=Rig.new(Looks.get(shell),Workspace,Looks.fit(shell,2.25,2.65))
			end
		end
		action.Visible=false
		nestId=nil
		if not available or not state or not root or not root:IsA("BasePart") then return end
		if held and hand and hand:IsA("BasePart") then
			local at=hand.Position+root.CFrame.LookVector*1.12+Vector3.new(0,-held.height*.38,0)
			Rig.pose(held,CFrame.new(at)*root.CFrame.Rotation,{})
		end
		if not Hud.free() or Hud.quieted() or state.egg==1 or os.clock()<cooldown then return end
		local p=Plots.place(state.plot):PointToObjectSpace(root.Position)
		if math.abs(p.X)>=Plots.Width/2 or math.abs(p.Z)>=Plots.Depth/2 or p.Y<0 or p.Y>11 then return end
		if not held then
			local bases=Workspace:FindFirstChild("Bases")
			local base=bases and bases:FindFirstChild(`Base{state.plot}`)
			local group=base and base:FindFirstChild("Incubating")
			if not group then return end
			local now=Workspace:GetServerTimeNow()
			local limit=9
			for _,pad in group:GetChildren() do
				if pad:IsA("BasePart") and not pad:GetAttribute("Locked") and (pad:GetAttribute("Ready") or math.huge)<=now then
					local distance=(pad.Position-root.Position).Magnitude
					if distance<limit then
						limit=distance
						nestId=tonumber(string.sub(pad.Name,5))
					end
				end
			end
			if not nestId then return end
		end
		place()
		local prefix=if thumb then "" elseif input.PreferredInput==Enum.PreferredInput.Gamepad then "[X] " else "[E] "
		caption.Text=prefix..(if held then "Place Egg" else "Hatch Egg")
		action.Visible=true
	end)
end

return RaceView
