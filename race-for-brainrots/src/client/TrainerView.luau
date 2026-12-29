--!strict
-- What the basketball courts look like: the words on their signs, the arrow over your own
-- locked one, and the ball. Whoever trains on their court shoots hoops by themselves.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Plots = require(Shared:WaitForChild("Plots"))
local Hud = require(script.Parent.Hud)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local player = Players.LocalPlayer
local ORANGE = Color3.fromRGB(240, 130, 40)
-- One round, in seconds: bouncing the ball, the shot, and dropping out of the net
local BOUNCE, SHOT, DROP = 1.5, 0.8, 0.5

local TrainerView = {}
type Court = {	mirror: () -> (), -- the sign says the same on its back
 model: Model, owner: number, frame: CFrame, hoop: Vector3, ball: Part, arrows: { [BasePart]: CFrame }, time: number, from: Vector3, scored: boolean, draw: ((State.State) -> ())?, bar: (() -> ())? }
local courts: { [Model]: Court } = {}
local shot: AnimationTrack? = nil

-- Your own court: what it costs, and how far your huss is
local function yours(model: Model, gui: SurfaceGui, title: TextLabel, under: TextLabel): ((State.State) -> (), () -> ())
	local screen, zone = model:WaitForChild("Screen") :: BasePart, model:WaitForChild("Zone") :: BasePart
	local plate = Ui.box("Plate", UDim2.fromScale(0.16, 0.6), UDim2.fromScale(0.68, 0.28), Vector2.zero, Ui.Green, gui, 4)
	local price = Ui.text("Price", "", UDim2.fromScale(0.05, 0.08), UDim2.fromScale(0.9, 0.84), 70, plate)
	price.TextScaled = true
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 30
	click.Parent = screen
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Buy"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.35
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = screen
	local function buy()
		Ask:FireServer("trainer")
	end
	click.MouseClick:Connect(buy)
	prompt.Triggered:Connect(buy)
	prompt.PromptShown:Connect(function()
		Hud.offer(prompt, "HOLD TO\nBUY")
	end)
	prompt.PromptHidden:Connect(function()
		Hud.offer(nil)
	end)
	local board = Instance.new("BillboardGui")
	board.Name = "Huss"
	board.Size = UDim2.fromScale(12, 3.5)
	board.StudsOffsetWorldSpace = Vector3.new(0, 14.5, 0)
	board.LightInfluence = 0
	board.MaxDistance = 130
	local level = Ui.text("Level", "", UDim2.new(), UDim2.fromScale(1, 0.36), 40, board)
	local what = Ui.text("What", "", UDim2.fromScale(0, 0.36), UDim2.fromScale(1, 0.28), 30, board, Color3.fromRGB(130, 220, 255))
	level.TextScaled, what.TextScaled = true, true
	local back = Ui.box("Bar", UDim2.fromScale(0.1, 0.7), UDim2.fromScale(0.8, 0.24), Vector2.zero, Color3.fromRGB(24, 26, 34), board, 6)
	local fill = Ui.box("Fill", UDim2.new(), UDim2.fromScale(0, 1), Vector2.zero, Ui.Green, back, 6)
	board.Parent = zone
	local function bar()
		local state = State.now
		local needs = if state then Economy.training(state.huss) else nil
		local trained = player:GetAttribute("Trained") :: number?
		back.Visible = trained ~= nil
		fill.Size = UDim2.fromScale(if needs then math.clamp((trained or 0) / needs, 0, 1) else 1, 1)
	end
	return function(state)
		local cost = Economy.trainerPrice(state.trainer)
		title.Text = if state.trainer == 0 then "Buy Court" elseif cost then "Upgrade Court" else "Huss Court"
		under.Text = if state.trainer == 0 then "Train here to get more husses!" elseif cost then `Level {state.trainer} > {state.trainer + 1}: trains {Config.Trainer.faster}x faster` else `Level {state.trainer}, the best one!`
		price.Text = if cost then "$" .. Economy.short(cost) else "MAX"
		plate.BackgroundColor3 = if not cost then Ui.Yellow elseif state.money >= cost then Ui.Green else Ui.Grey
		prompt.ActionText = if state.trainer == 0 then "Buy" else "Upgrade"
		prompt.Enabled = cost ~= nil
		local seconds, husses = Economy.huss(state.huss)
		level.Text = if state.huss >= Config.Huss.most then "HUSS LEVEL MAX" else `HUSS LEVEL {state.huss}`
		what.Text = `{string.format("%.1f", seconds)} seconds, {husses} per race`
		board.Enabled = state.trainer > 0
		bar()
	end, bar
end

local function add(model: Model)
	local screen = model:WaitForChild("Screen") :: BasePart
	local plot = tonumber(string.match(model.Name, "%d+")) or 1
	local frame, side = Plots.court(plot)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Words"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local title = Ui.text("Title", "", UDim2.fromScale(0.04, 0.08), UDim2.fromScale(0.92, 0.27), 80, gui)
	local under = Ui.text("Under", "", UDim2.fromScale(0.04, 0.38), UDim2.fromScale(0.92, 0.17), 50, gui, Ui.Money)
	title.TextScaled, under.TextScaled = true, true
	gui.Parent = screen
	-- The same words on the back, for who comes from the race
	local behind = gui:Clone()
	behind.Name, behind.Face = "Behind", Enum.NormalId.Front
	local back, backUnder = behind:FindFirstChild("Title") :: TextLabel, behind:FindFirstChild("Under") :: TextLabel
	behind.Parent = model:WaitForChild("Rim")
	local ball = Instance.new("Part")
	ball.Name = "Ball"
	ball.Shape = Enum.PartType.Ball
	ball.Anchored, ball.CanCollide, ball.CanTouch, ball.CanQuery, ball.CastShadow = true, false, false, false, false
	ball.Material = Enum.Material.SmoothPlastic
	ball.Size = Vector3.new(1.7, 1.7, 1.7)
	ball.Color = ORANGE
	ball.CFrame = frame * CFrame.new(-6 * side, 1.3, 6)
	ball.Transparency = if (model:GetAttribute("Level") :: number? or 0) > 0 then 0 else 1
	ball.Parent = model
	local owner = model:GetAttribute("Owner") :: number
	local court: Court = {
		model = model, owner = owner, frame = frame, hoop = (frame * CFrame.new(Plots.Hoop.X * side, Plots.Hoop.Y, 0)).Position,
		ball = ball, arrows = {}, time = 0, mirror = function()
			back.Text, backUnder.Text = title.Text, under.Text
		end, from = Vector3.zero, scored = false, draw = nil, bar = nil,
	}
	local mine = owner == player.UserId
	for _, one in model:GetChildren() do
		if one.Name == "Arrow" then
			local arrow = one :: BasePart
			court.arrows[arrow] = arrow.CFrame
			arrow.LocalTransparencyModifier = if mine then 0 else 1 -- only yours tells you to buy it
		end
	end
	if mine then
		court.draw, court.bar = yours(model, gui, title, under)
		if State.now then
			(court.draw :: any)(State.now)
		end
	else
		local other = Players:GetPlayerByUserId(owner)
		title.Text = `{if other then other.DisplayName else "Someone"}'s Court`
		local level = model:GetAttribute("Level") :: number? or 0
		under.Text = if level > 0 then `Level {level}` else "Not bought yet"
	end
	courts[model] = court
end

-- Arms up for the shot, with Roblox's own jump
local function throw(who: Player)
	if who ~= player then
		return -- everyone else sees it from the character itself
	end
	local character = who.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local animate = character and character:FindFirstChild("Animate")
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

local function play(court: Court, dt: number)
	local who = Players:GetPlayerByUserId(court.owner)
	local character = who and who.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not who or not root or who:GetAttribute("Trained") == nil then
		if court.time > 0 then
			court.time = 0
			court.ball.CFrame = court.frame * CFrame.new(-6, 1.3, 6)
		end
		return
	end
	local before = court.time
	court.time += dt
	local time = court.time
	local floor = court.frame.Position.Y + 1.3
	if time < BOUNCE then
		local hand = root.CFrame * Vector3.new(1.6, 0, -1.3)
		court.ball.CFrame = CFrame.new(hand.X, floor + math.abs(math.cos(time / BOUNCE * math.pi * 3)) * 2.4, hand.Z)
		if who == player then
			local humanoid = (character :: Model):FindFirstChildOfClass("Humanoid")
			if before == 0 and humanoid and humanoid.MoveDirection.Magnitude < 0.1 then -- standing still: look at the hoop
				root.CFrame = CFrame.lookAt(root.Position, Vector3.new(court.hoop.X, root.Position.Y, court.hoop.Z))
			end
		end
	elseif time < BOUNCE + SHOT then
		if before < BOUNCE then
			court.from = root.Position + Vector3.new(0, 3, 0)
			court.scored = false
			throw(who)
		end
		local t = (time - BOUNCE) / SHOT
		court.ball.CFrame = CFrame.new(court.from:Lerp(court.hoop, t) + Vector3.new(0, math.sin(t * math.pi) * 5, 0)) * CFrame.Angles(-t * 9, 0, 0)
	elseif time < BOUNCE + SHOT + DROP then
		if not court.scored then
			court.scored = true
			if who == player then
				Sounds.play("Grab", 0.5, 1.3)
			end
		end
		local t = (time - BOUNCE - SHOT) / DROP
		court.ball.CFrame = CFrame.new(court.hoop.X, court.hoop.Y + (floor - court.hoop.Y) * t * t, court.hoop.Z)
	else
		court.time = 0
	end
end

function TrainerView.start()
	local folder = Workspace:WaitForChild("Courts")
	folder.ChildAdded:Connect(function(new)
		add(new :: Model)
	end)
	folder.ChildRemoved:Connect(function(old)
		if courts[old :: Model] and courts[old :: Model].owner == player.UserId then
			Hud.offer(nil)
		end
		courts[old :: Model] = nil
	end)
	for _, one in folder:GetChildren() do
		if not courts[one :: Model] then
			task.spawn(add, one :: Model)
		end
	end
	State.watch(function(state)
		for _, court in courts do
			if court.draw then
				court.draw(state)
			end
		end
	end)
	player:GetAttributeChangedSignal("Trained"):Connect(function()
		for _, court in courts do
			if court.bar then
				court.bar()
			end
		end
	end)
	RunService.PreRender:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		for _, court in courts do
			if (camera.CFrame.Position - court.frame.Position).Magnitude < 220 then
				court.mirror()
				local up = Vector3.new(0, math.sin(os.clock() * 3) * 0.7, 0)
				for one, home in court.arrows do
					one.CFrame = home + up
				end
				play(court, dt)
			end
		end
	end)
end

return TrainerView
