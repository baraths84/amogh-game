--!strict
-- What the huss trainer looks like to you: locked with an arrow until you buy it, and
-- cooler with every upgrade. Everyone sees their own.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Hud = require(script.Parent.Hud)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local player = Players.LocalPlayer

local TrainerView = {}

-- The treadmill's color, one for each level
local COLORS = {
	Color3.fromRGB(150, 158, 176), Color3.fromRGB(88, 200, 110), Color3.fromRGB(64, 150, 246), Color3.fromRGB(154, 88, 240), Color3.fromRGB(236, 84, 180),
	Color3.fromRGB(240, 72, 72), Color3.fromRGB(255, 146, 44), Color3.fromRGB(255, 205, 56), Color3.fromRGB(60, 226, 226), Color3.fromRGB(255, 255, 255),
}

function TrainerView.start()
	local court = Workspace:WaitForChild("Map"):WaitForChild("Trainer")
	local function all(name: string): { BasePart }
		local out = {}
		for _, one in court:GetChildren() do
			if one.Name == name then
				table.insert(out, one :: BasePart)
			end
		end
		return out
	end
	local frames, glows, locks, arrows, stripes = all("Frame"), all("Glow"), all("Lock"), all("Arrow"), all("Stripe")
	local zone, screen = court:WaitForChild("Zone") :: BasePart, court:WaitForChild("Screen") :: BasePart
	-- The words on the screen
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Words"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local title = Ui.text("Title", "", UDim2.fromScale(0.04, 0.08), UDim2.fromScale(0.92, 0.27), 80, gui)
	local under = Ui.text("Under", "", UDim2.fromScale(0.04, 0.38), UDim2.fromScale(0.92, 0.17), 50, gui, Ui.Money)
	local plate = Ui.box("Plate", UDim2.fromScale(0.16, 0.6), UDim2.fromScale(0.68, 0.28), Vector2.zero, Ui.Green, gui, 4)
	local price = Ui.text("Price", "", UDim2.fromScale(0.05, 0.08), UDim2.fromScale(0.9, 0.84), 70, plate)
	for _, one in { title, under, price } do
		one.TextScaled = true
	end
	gui.Parent = screen
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 30
	click.Parent = screen
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Buy"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.35
	prompt.MaxActivationDistance = 12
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
	-- Your huss, over the treadmill
	local board = Instance.new("BillboardGui")
	board.Name = "Huss"
	board.Size = UDim2.fromScale(12, 3.5)
	board.StudsOffsetWorldSpace = Vector3.new(0, 4.2, 0)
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
		back.Visible = trained ~= nil and state ~= nil and state.trainer > 0
		fill.Size = UDim2.fromScale(if needs then math.clamp((trained or 0) / needs, 0, 1) else 1, 1)
	end
	State.watch(function(state)
		local cost = Economy.trainerPrice(state.trainer)
		title.Text = if state.trainer == 0 then "Buy Huss Trainer" elseif cost then "Upgrade Trainer" else "Huss Trainer"
		under.Text = if state.trainer == 0 then "Train to huss longer!" elseif cost then `Level {state.trainer} > {state.trainer + 1}: trains {Config.Trainer.faster}x faster` else `Level {state.trainer}, the best one!`
		price.Text = if cost then "$" .. Economy.short(cost) else "MAX"
		plate.BackgroundColor3 = if not cost then Ui.Yellow elseif state.money >= cost then Ui.Green else Ui.Grey
		prompt.ActionText = if state.trainer == 0 then "Buy" else "Upgrade"
		prompt.Enabled = cost ~= nil
		local seconds, husses = Economy.huss(state.huss)
		level.Text = if state.huss >= Config.Huss.most then "HUSS LEVEL MAX" else `HUSS LEVEL {state.huss}`
		what.Text = `{string.format("%.1f", seconds)} seconds, {husses} per race`
		board.Enabled = state.trainer > 0
		for _, one in locks do
			one.LocalTransparencyModifier = if state.trainer > 0 then 1 else 0
		end
		for _, one in arrows do
			one.LocalTransparencyModifier = if state.trainer > 0 then 1 else 0
		end
		local color = COLORS[math.max(1, state.trainer)]
		for _, one in frames do
			one.Color = color
		end
		for _, one in glows do -- from level 4 on it glows
			one.Color = color
			one.LocalTransparencyModifier = if state.trainer >= 4 then 0 else 1
		end
		bar()
	end)
	player:GetAttributeChangedSignal("Trained"):Connect(bar)

	-- The arrow bobs, the belt rolls under you, and you run on it
	local homes: { [BasePart]: CFrame } = {}
	for _, list in { arrows, stripes } do
		for _, one in list do
			homes[one] = one.CFrame
		end
	end
	local run: AnimationTrack? = nil
	local rolled = 0
	RunService.PreRender:Connect(function(dt)
		local state, camera = State.now, Workspace.CurrentCamera
		if not state or not camera or (camera.CFrame.Position - zone.Position).Magnitude > 220 then
			return
		end
		if state.trainer == 0 then
			local up = Vector3.new(0, math.sin(os.clock() * 3) * 0.7, 0)
			for _, one in arrows do
				one.CFrame = homes[one] + up
			end
		end
		local on = state.trainer > 0 and player:GetAttribute("Trained") ~= nil
		if on then
			rolled = (rolled + dt * (10 + state.trainer * 1.5)) % 2
			for _, one in stripes do
				one.CFrame = homes[one] + Vector3.new(0, 0, rolled)
			end
		end
		if on and not run then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
			local animate = character and character:FindFirstChild("Animate")
			local running = animate and animate:FindFirstChild("run")
			local animation = running and running:FindFirstChildOfClass("Animation")
			if animator and animation then
				local track = animator:LoadAnimation(animation)
				track.Priority = Enum.AnimationPriority.Action
				track.Looped = true
				track:Play(0.15)
				track:AdjustSpeed(1 + state.trainer * 0.08)
				run = track
			end
		elseif not on and run then
			run:Stop(0.15)
			run:Destroy()
			run = nil
		end
	end)
end

return TrainerView
