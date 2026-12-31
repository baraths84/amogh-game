--!strict
-- Your basketball court. Only you see it, so your own screen builds it: the grey floor with the
-- hoop, the sign to buy it at, the lock and the arrow. What pops up over it (the arrow, the lock
-- and your huss level) fades away when you leave and comes back when you're near.
-- Whoever trains bounces a ball. That, everybody sees.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Plots = require(Shared:WaitForChild("Plots"))
local Arrow = require(script.Parent.Arrow)
local CourtButton = require(script.Parent.CourtButton)
local Hud = require(script.Parent.Hud)
local Runner = require(script.Parent.Runner)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local player = Players.LocalPlayer
-- One round of training, in seconds: bouncing the ball, the shot, and dropping out of the net
local BOUNCE, SHOT, DROP = 5, 0.8, 0.5
-- What pops up shows from this near, and hides a little farther out so that it never flickers
local NEAR, FAR = 10 * Config.StudsPerMeter, 11.5 * Config.StudsPerMeter

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local NAVY, STEEL, RED = rgb(20, 26, 44), rgb(108, 117, 138), rgb(244, 52, 28)
-- The key on the floor, for a locked court and then for every level
local KEYS = {
	rgb(118, 160, 220), rgb(118, 160, 220), rgb(88, 200, 110), rgb(154, 88, 240), rgb(236, 84, 180), rgb(240, 72, 72),
	rgb(255, 146, 44), rgb(255, 205, 56), rgb(60, 226, 226), rgb(255, 120, 220), rgb(90, 255, 150),
}

local TrainerView = {}
TrainerView.where = nil :: Vector3? -- the sign to buy it at
local model: Model? = nil
local built = 0 -- which base it stands at
local frame = CFrame.new()
local key: Part, sign: Part
local arrow: { { part: BasePart, at: CFrame } } = {}
local lock: CanvasGroup, lockBoard: BillboardGui
local level: CanvasGroup, levelBoard: BillboardGui
local drawSign: { (State.State) -> () } = {}
local fill: Frame, back: Frame
local shown, near = 0, false
type Ball = { part: Part, time: number, from: Vector3, scored: boolean }
local balls: { [Player]: Ball } = {}
local resting: Part
local shot: AnimationTrack? = nil

local function part(name: string, at: CFrame, w: number, h: number, d: number, color: Color3, solid: boolean?): Part
	local new = Instance.new("Part")
	new.Name = name
	new.Anchored, new.CanCollide, new.CanTouch, new.CastShadow = true, solid == true, false, false
	new.Size = Vector3.new(w, h, d)
	new.CFrame = at
	new.Color = color
	new.Material = Enum.Material.SmoothPlastic
	new.TopSurface, new.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	new.Parent = model
	return new
end

-- A bar from one place to another
local function rod(name: string, from: Vector3, to: Vector3, thick: number, color: Color3): Part
	local middle, way = (from + to) / 2, to - from
	local upright = math.abs(way.X) + math.abs(way.Z) < 0.01
	local new = part(name, if upright then CFrame.new(middle) * CFrame.Angles(0, 0, math.pi / 2) else CFrame.lookAt(middle, to) * CFrame.Angles(0, math.pi / 2, 0), (to - from).Magnitude + thick * 0.3, thick, thick, color)
	new.Shape = Enum.PartType.Cylinder
	return new
end

-- Squares in two colors
local function checks(parent: Instance, across: number, down: number, light: Color3, dark: Color3)
	for i = 0, across - 1 do
		for k = 0, down - 1 do
			local one = Instance.new("Frame")
			one.Name = "Check"
			one.BorderSizePixel = 0
			one.Position, one.Size = UDim2.fromScale(i / across, k / down), UDim2.new(1 / across, 1, 1 / down, 1)
			one.BackgroundColor3 = if (i + k) % 2 == 0 then light else dark
			one.Parent = parent
		end
	end
end

local function words(face: Enum.NormalId, name: string)
	local gui = Instance.new("SurfaceGui")
	gui.Name = name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 0
	checks(gui, 14, 8, rgb(38, 42, 54), rgb(20, 24, 36))
	local title = Ui.text("Title", "", UDim2.fromScale(0.05, 0.08), UDim2.fromScale(0.9, 0.26), 90, gui)
	local under = Ui.text("Under", "", UDim2.fromScale(0.05, 0.39), UDim2.fromScale(0.9, 0.15), 50, gui, rgb(96, 240, 40))
	title.TextScaled, under.TextScaled = true, true
	local plate = Instance.new("Frame")
	plate.Name = "Plate"
	plate.Position, plate.Size = UDim2.fromScale(0.17, 0.6), UDim2.fromScale(0.66, 0.28)
	plate.BorderSizePixel = 0
	checks(plate, 9, 2, rgb(104, 232, 48), rgb(70, 214, 26))
	plate.Parent = gui
	local price = Ui.text("Price", "", UDim2.fromScale(0.05, 0.12), UDim2.fromScale(0.9, 0.76), 70, plate)
	price.TextScaled = true
	local grey = Ui.box("Grey", UDim2.new(), UDim2.fromScale(1, 1), Vector2.zero, Ui.Grey, plate, 0) -- can't pay for it yet
	price.ZIndex, grey.ZIndex = 3, 2
	table.insert(drawSign, function(state: State.State)
		local cost = Economy.trainerPrice(state.trainer)
		title.Text = if state.trainer == 0 then "Buy Court" elseif cost then "Upgrade Court" else "Your Court"
		under.Text = if state.trainer == 0 then "Dribble to gain Huss!" elseif cost then `Gain Huss {Config.Trainer.faster}x faster!` else "The best one there is!"
		price.Text = if cost then "$" .. Economy.short(cost) else "MAX"
		grey.Visible = cost ~= nil and state.money < cost
	end)
	gui.Parent = sign
end

local function build(plot: number)
	if model then
		model:Destroy()
	end
	drawSign, arrow = {}, {}
	built = plot
	frame = (Plots.court(plot))
	local new = Instance.new("Model")
	new.Name = "Court"
	model = new
	local function at(x: number, y: number, z: number): CFrame
		return frame * CFrame.new(x, y, z)
	end
	-- The floor: one slab, with big soft squares on it
	local half = Plots.Court
	part("Slab", at(0, 0.15, 0), half * 2, 0.5, half * 2, rgb(178, 181, 194), true)
	for i = 0, 2 do
		for k = 0, 2 do
			part("Tile", at(i * 4 - 4, 0.42, k * 4 - 4), 4, 0.06, 4, if (i + k) % 2 == 0 then rgb(222, 219, 226) else rgb(202, 201, 211))
		end
	end
	key = part("Key", at(half - 2.1, 0.46, 0), 4.2, 0.06, 4.6, KEYS[1])
	local line = rgb(238, 220, 205)
	for _, s in { -1, 1 } do
		part("Line", at(half - 2.1, 0.47, s * 2.3), 4.2, 0.06, 0.1, line)
	end
	part("Line", at(half - 4.2, 0.47, 0), 0.1, 0.06, 4.7, line)
	local before: Vector3? = nil
	for i = 0, 12 do -- the big half circle
		local a = math.pi * i / 12
		local spot = at(half - 0.1 - math.sin(a) * 7.4, 0.45, math.cos(a) * 5.2).Position
		if before then
			part("Line", CFrame.lookAt((before + spot) / 2, spot), 0.1, 0.06, (spot - before).Magnitude + 0.05, line)
		end
		before = spot
	end
	-- The hoop stands just behind the floor and reaches over it
	local pole = at(half + 0.7, 0, 0).Position
	local up = Vector3.new(0, 1, 0)
	rod("Pole", pole, pole + up * 8.6, 0.6, STEEL).CanCollide = true
	rod("Foot", pole, pole + up * 0.35, 1, STEEL)
	local bend, board = at(half + 0.2, 9.7, 0).Position, at(3.55, 10.7, 0)
	rod("Pole", pole + up * 8.6, bend, 0.6, STEEL)
	rod("Pole", bend, at(3.8, 10.7, 0).Position, 0.6, STEEL)
	part("Backboard", board, 0.3, 3.6, 5, rgb(150, 154, 178))
	for _, box in { { 0, 3.6, 5, 0.14 }, { -0.35, 1.7, 2.2, 0.12 } } do -- the red lines
		local y, h, w, thick = box[1], box[2], box[3], box[4]
		for _, s in { -1, 1 } do
			part("Red", at(3.38, 10.7 + y, s * (w - thick) / 2), 0.06, h, thick, RED)
			part("Red", at(3.38, 10.7 + y + s * (h - thick) / 2, 0), 0.06, thick, w, RED)
		end
	end
	for i = 0, 11 do
		local a, b = i * math.pi / 6, (i + 1) * math.pi / 6
		local hoop = Plots.Hoop
		local function around(angle: number, wide: number, y: number): Vector3
			return at(hoop.X + math.cos(angle) * wide, hoop.Y + y, math.sin(angle) * wide).Position
		end
		rod("Ring", around(a, 0.95, 0), around(b, 0.95, 0), 0.16, RED)
		for _, s in { -1, 1 } do -- the net crosses over itself
			rod("Net", around(a, 0.92, -0.05), around(a + s * 0.52, 0.6, -1.4), 0.05, Color3.new(1, 1, 1)).Transparency = 0.25
		end
	end
	-- The sign, turned to who comes from the base, on a foot in a ring
	local spot = at(0, 0, -10.6)
	local turned = CFrame.lookAt(spot.Position, spot.Position + (frame:VectorToWorldSpace(Vector3.new(-1, 0, 1))))
	local function disc(name: string, wide: number, y: number, color: Color3, see: number)
		local one = part(name, turned * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.pi / 2), 0.08, wide, wide, color)
		one.Shape = Enum.PartType.Cylinder
		one.Transparency = see
	end
	disc("Glow", 8.4, 0.04, rgb(196, 204, 220), 0.6)
	disc("Ring", 5.8, 0.06, rgb(126, 142, 168), 0)
	disc("Ring", 5.6, 0.08, rgb(206, 203, 212), 0)
	disc("Ring", 4.3, 0.1, rgb(126, 142, 168), 0)
	disc("Ring", 4.1, 0.12, rgb(240, 241, 248), 0)
	part("Foot", turned * CFrame.new(0, 1, 0), 1.6, 2, 0.6, NAVY, true)
	part("Rim", turned * CFrame.new(0, 3.85, 0), 7.7, 4.4, 0.6, NAVY, true)
	sign = part("Screen", turned * CFrame.new(0, 3.85, 0), 7.4, 4.1, 0.66, rgb(20, 24, 36))
	TrainerView.where = sign.Position
	words(Enum.NormalId.Front, "Words")
	words(Enum.NormalId.Back, "Behind") -- for who comes from the race
	local function buy()
		Ask:FireServer("trainer")
	end
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 30
	click.MouseClick:Connect(buy)
	click.Parent = sign
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Buy"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.35
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(buy)
	prompt.PromptShown:Connect(function()
		Hud.offer(prompt, "HOLD TO\nBUY")
	end)
	prompt.PromptHidden:Connect(function()
		Hud.offer(nil)
	end)
	prompt.Parent = sign
	table.insert(drawSign, function(state: State.State)
		prompt.ActionText = if state.trainer == 0 then "Buy" else "Upgrade"
		prompt.Enabled = Economy.trainerPrice(state.trainer) ~= nil
	end)
	-- What pops up: the arrow, the lock and the huss level
	arrow = Arrow.shape(new)
	local function pop(name: string, w: number, h: number, over: CFrame): (BillboardGui, CanvasGroup)
		local gui = Instance.new("BillboardGui")
		gui.Name = name
		gui.Size = UDim2.fromScale(w, h)
		gui.LightInfluence = 0
		local holder = part(name .. "Spot", over, 0.2, 0.2, 0.2, NAVY)
		holder.Transparency = 1
		local group = Instance.new("CanvasGroup")
		group.Name = "Group"
		group.BackgroundTransparency = 1
		group.Size = UDim2.fromScale(1, 1)
		group.Parent = gui
		gui.Parent = holder
		return gui, group
	end
	lockBoard, lock = pop("Lock", 2.4, 2.9, at(0.6, 3.1, 0))
	local function piece(name: string, x: number, y: number, w: number, h: number, color: Color3, round: number, edge: number, edgeColor: Color3?): Frame
		local one = Instance.new("Frame")
		one.Name = name
		one.Position, one.Size, one.BackgroundColor3 = UDim2.fromScale(x, y), UDim2.fromScale(w, h), color
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(round, 0)
		corner.Parent = one
		if edge > 0 then
			local stroke = Instance.new("UIStroke")
			stroke.Thickness, stroke.Color = edge, edgeColor or rgb(24, 24, 28)
			stroke.Parent = one
		end
		one.Parent = lock
		return one
	end
	piece("Bow", 0.2, 0.06, 0.6, 0.62, rgb(24, 24, 28), 0.5, 0)
	piece("Bow", 0.25, 0.1, 0.5, 0.56, rgb(178, 186, 196), 0.5, 0)
	piece("Bow", 0.36, 0.2, 0.28, 0.4, rgb(24, 24, 28), 0.5, 0)
	piece("Body", 0.08, 0.42, 0.84, 0.54, rgb(24, 24, 28), 0.14, 0)
	piece("Body", 0.13, 0.46, 0.74, 0.46, rgb(255, 200, 24), 0.1, 0)
	piece("Body", 0.13, 0.76, 0.74, 0.16, rgb(240, 166, 10), 0.2, 0)
	piece("Hole", 0.42, 0.55, 0.16, 0.14, rgb(230, 60, 30), 0.5, 0)
	piece("Hole", 0.46, 0.63, 0.08, 0.18, rgb(230, 60, 30), 0.3, 0)
	levelBoard, level = pop("Huss", 9, 2.6, at(0, 9.4, 0))
	levelBoard.StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0)
	local top = Ui.text("Level", "", UDim2.new(), UDim2.fromScale(1, 0.4), 40, level)
	local what = Ui.text("What", "", UDim2.fromScale(0, 0.4), UDim2.fromScale(1, 0.28), 30, level, rgb(130, 220, 255))
	top.TextScaled, what.TextScaled = true, true
	back = Ui.box("Bar", UDim2.fromScale(0.12, 0.73), UDim2.fromScale(0.76, 0.2), Vector2.zero, rgb(24, 26, 34), level, 6)
	fill = Ui.box("Fill", UDim2.new(), UDim2.fromScale(0, 1), Vector2.zero, Ui.Green, back, 6)
	table.insert(drawSign, function(state: State.State)
		local seconds, husses = Economy.huss(state.huss)
		top.Text = if state.huss >= Config.Huss.most then "HUSS LEVEL MAX" else `HUSS LEVEL {state.huss}`
		what.Text = `{string.format("%.1f", seconds)} s, {husses} per race`
		key.Color = KEYS[state.trainer + 1] or KEYS[#KEYS]
		resting.Transparency = if state.trainer > 0 and not balls[player] then 0 else 1
	end)
	resting = part("Ball", at(-4.4, 1.15, 4.4), 1.5, 1.5, 1.5, rgb(240, 130, 40))
	resting.Shape = Enum.PartType.Ball
	new.Parent = Workspace
end

local function bar()
	local state = State.now
	if not state or not model then
		return
	end
	local needs = Economy.training(state.huss)
	local trained = player:GetAttribute("Trained") :: number?
	back.Visible = trained ~= nil
	fill.Size = UDim2.fromScale(if needs then math.clamp((trained or 0) / needs, 0, 1) else 1, 1)
end

local function draw(state: State.State)
	local plot = player:GetAttribute("Plot") :: number?
	if not plot then
		return
	end
	if plot ~= built then
		build(plot)
	end
	for _, one in drawSign do
		one(state)
	end
	bar()
end

-- Shows or hides what pops up. 1 is all there and 0 is gone.
local function fade(dt: number)
	local root = Runner.body()
	local state = State.now
	if not root or not state then
		return
	end
	local far = (root.Position - frame.Position).Magnitude
	near = far < if near then FAR else NEAR
	shown = math.clamp(shown + (if near then dt else -dt) * 3, 0, 1)
	local locked = state.trainer == 0
	lock.GroupTransparency, level.GroupTransparency = 1 - shown, 1 - shown
	lockBoard.Enabled, levelBoard.Enabled = locked and shown > 0, not locked and shown > 0
	local camera = Workspace.CurrentCamera
	local tip = sign.Position + Vector3.new(0, 2.5 + math.sin(os.clock() * 3) * 0.3, 0)
	local way = camera.CFrame.Position - tip
	local facing = CFrame.lookAt(tip, tip + Vector3.new(way.X, 0, way.Z))
	local ready = locked and state.money >= (Economy.trainerPrice(0) or 0) -- it only points at what you can buy
	for _, one in arrow do
		one.part.Transparency = if ready then 1 - shown else 1
		one.part.CFrame = facing * one.at
	end
end

-- Arms up for the shot, with Roblox's own jump
local function throw(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local animate = character:FindFirstChild("Animate")
	local jump = animate and animate:FindFirstChild("jump")
	local animation = jump and jump:FindFirstChildOfClass("Animation")
	if animator and animation then
		if shot then
			shot:Destroy()
		end
		local track = animator:LoadAnimation(animation)
		track.Priority = Enum.AnimationPriority.Action
		track.Looped = false
		track:Play(0.1)
		shot = track
		task.delay(0.55, function()
			track:Stop(0.2)
		end)
	end
end

local function play(who: Player, dt: number)
	local character = who.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local ball = balls[who]
	if not root or who:GetAttribute("Trained") == nil then
		if ball then
			ball.part:Destroy()
			balls[who] = nil
			if who == player and State.now then
				draw(State.now)
			end
		end
		return
	end
	if not ball then
		local new = Instance.new("Part")
		new.Name = "Ball"
		new.Shape = Enum.PartType.Ball
		new.Anchored, new.CanCollide, new.CanTouch, new.CanQuery, new.CastShadow = true, false, false, false, false
		new.Material = Enum.Material.SmoothPlastic
		new.Size, new.Color = Vector3.new(1.5, 1.5, 1.5), rgb(240, 130, 40)
		new.Parent = Workspace
		ball = { part = new, time = 0, from = Vector3.zero, scored = false }
		balls[who] = ball
		if who == player then
			resting.Transparency = 1
			local humanoid = (character :: Model):FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.MoveDirection.Magnitude < 0.1 then -- standing still: look at the hoop
				local hoop = (frame * CFrame.new(Plots.Hoop.X, 0, 0)).Position
				root.CFrame = CFrame.lookAt(root.Position, Vector3.new(hoop.X, root.Position.Y, hoop.Z))
			end
		end
	end
	local before = ball.time
	ball.time += dt
	local time = ball.time
	local floor = root.Position.Y - 3 + 0.75
	if time < BOUNCE or who ~= player then -- nobody sees another one's hoop, so there they only bounce it
		local hand = root.CFrame * Vector3.new(1.6, 0, -1.3)
		ball.part.CFrame = CFrame.new(hand.X, floor + math.abs(math.cos(time * 5.5)) * 2.4, hand.Z)
		return
	end
	local hoop = (frame * CFrame.new(Plots.Hoop.X, Plots.Hoop.Y, 0)).Position
	if time < BOUNCE + SHOT then
		if before < BOUNCE then
			ball.from = root.Position + Vector3.new(0, 3, 0)
			ball.scored = false
			throw(character :: Model)
		end
		local t = (time - BOUNCE) / SHOT
		ball.part.CFrame = CFrame.new(ball.from:Lerp(hoop, t) + Vector3.new(0, math.sin(t * math.pi) * 4, 0)) * CFrame.Angles(-t * 9, 0, 0)
	elseif time < BOUNCE + SHOT + DROP then
		if not ball.scored then
			ball.scored = true
			Sounds.play("Grab", 0.5, 1.3)
			CourtButton.scored(hoop)
		end
		local t = (time - BOUNCE - SHOT) / DROP
		ball.part.CFrame = CFrame.new(hoop.X, hoop.Y + (floor - hoop.Y) * t * t, hoop.Z)
	else
		ball.time = 0
	end
end

function TrainerView.start()
	CourtButton.start()
	State.watch(draw)
	player:GetAttributeChangedSignal("Trained"):Connect(bar)
	Players.PlayerRemoving:Connect(function(who)
		if balls[who] then
			balls[who].part:Destroy()
			balls[who] = nil
		end
	end)
	RunService.PreRender:Connect(function(dt)
		if not model or player:GetAttribute("Racing") then -- nobody sees the courts from the track
			return
		end
		fade(dt)
		for _, who in Players:GetPlayers() do
			play(who, dt)
		end
	end)
end

return TrainerView
