--!strict
-- The games on the rebirth islands, as you see them: a button when you're on
-- one, a strip with your score and time, and the anvil and the bells.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local List = require(Shared:WaitForChild("Trials"))
local Glow = require(script.Parent.Glow)
local Icons = require(script.Parent.Icons)
local Panels = require(script.Parent.Panels)
local Popup = require(script.Parent.Popup)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local rgb = Color3.fromRGB
local PINK, GOLD, ICE = rgb(255, 170, 205), rgb(255, 206, 96), rgb(168, 214, 232)
local RUNS: { [string]: Color3 } = { petals = PINK, climb = GOLD, lights = rgb(150, 240, 255) } -- games about running to things

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Trial") :: RemoteEvent
local zones = Workspace:WaitForChild("Map"):WaitForChild("Zones")
local Trials = {}

local playButton: TextButton
local strip: Frame
local anvil: Frame
local bells: Frame
local swing: { strike: number, began: number, gold: number }? = nil
local here: List.Trial? = nil

local function rootOf(): BasePart?
	local character = player.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	return if part and part:IsA("BasePart") then part else nil
end

local function over(text: string, color: Color3)
	local root = rootOf()
	if root then
		Popup.over(root, text, color)
	end
end

local function buildStrip(gui: Instance): () -> ()
	strip = Ui.frame("Trial", UDim2.new(0.5, 0, 0, 62), UDim2.fromOffset(420, 66), Vector2.new(0.5, 0), gui)
	strip.BackgroundTransparency = 0
	strip.BackgroundColor3 = Panels.Card
	strip.Visible = false
	Ui.outline(strip, Ui.Ink)
	local name = Ui.label("Name", UDim2.fromOffset(16, 6), UDim2.fromOffset(190, 24), 19, strip)
	local score = Ui.label("Score", UDim2.fromOffset(196, 6), UDim2.fromOffset(142, 24), 19, strip)
	name.TextXAlignment, score.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
	score.TextColor3 = GOLD
	local how = Ui.label("How", UDim2.fromOffset(16, 30), UDim2.fromOffset(322, 18), 14, strip)
	how.TextXAlignment = Enum.TextXAlignment.Left
	how.TextColor3 = Panels.Soft
	local time = Ui.frame("Time", UDim2.fromOffset(16, 53), UDim2.fromOffset(322, 5), Vector2.zero, strip)
	time.BackgroundTransparency = 0
	time.BackgroundColor3 = GOLD
	local quit = Ui.button("Quit", UDim2.new(1, -10, 0.5, 0), UDim2.fromOffset(62, 44), Vector2.new(1, 0.5), Ui.Panel, strip)
	quit.Text = "STOP"
	quit.TextSize = 15
	quit.Activated:Connect(function()
		remote:FireServer("Stop")
	end)
	return function()
		local id = player:GetAttribute("Trial")
		for _, trial in List.List do
			if trial.id == id then
				name.Text, how.Text = trial.name, trial.how
				score.Text = if id == "echo" then "" elseif id == "climb" or id == "shades" then `{player:GetAttribute("TrialScore") or 0}/{trial.goal} {trial.unit}` else `{player:GetAttribute("TrialScore") or 0} {trial.unit}`
				local left = (player:GetAttribute("TrialUntil") :: number? or 0) - Workspace:GetServerTimeNow()
				time.Size = UDim2.fromOffset(322 * math.clamp(left / trial.seconds, 0, 1), 5)
			end
		end
	end
end

-- Catching petals -------------------------------------------------------------

local function petals(): (number) -> ()
	local folder = Instance.new("Folder")
	folder.Name = "Petals"
	folder.Parent = Workspace
	local leaves: { BasePart } = {}
	for i = 1, 5 do
		local leaf = Glow.solid("Petal", Vector3.new(1.5, 0.18, 0.95), PINK, folder, true)
		leaf.Anchored, leaf.CanCollide = true, false
		leaf.Transparency = 1
		leaves[i] = leaf
	end
	local pop = Sounds.phonk("Pop", player:WaitForChild("PlayerGui"))
	local shown: number? = nil
	local tint = PINK
	local at, landed = Vector3.zero, 0
	return function(time: number)
		local number = if RUNS[player:GetAttribute("Trial") :: any] then player:GetAttribute("Petal") :: number? else nil
		if number ~= shown then
			if shown and number then -- caught it
				Glow.sparks(at, tint, 16, 14)
				over("+1", tint)
				pop()
			end
			shown, landed = number, time
			local zone = zones:FindFirstChild("Arena1")
			local id = player:GetAttribute("Trial") :: any
			tint = RUNS[id] or PINK
			if number and zone and zone:IsA("BasePart") then
				at = List.spot(id, zone.Position, number)
				Glow.ripple(at - Vector3.new(0, 2, 0), tint, List.PetalReach, 1.4)
			end
			for _, leaf in leaves do
				leaf.Transparency = if number then 0 else 1
				leaf.Color = tint
			end
		end
		if not number then
			return
		end
		local drop = math.max(0, 1 - (time - landed) * 2.4) -- drifts down, then floats
		for i, leaf in leaves do
			local turn = i / #leaves * math.pi * 2 + time * 1.4
			leaf.CFrame = CFrame.new(at + Vector3.new(math.cos(turn) * 1.1, drop * 9 + math.sin(time * 3) * 0.3, math.sin(turn) * 1.1)) * CFrame.Angles(0.5, -turn, 0.35)
		end
	end
end

-- The anvil -------------------------------------------------------------------

local function buildAnvil(gui: Instance): () -> ()
	anvil = Ui.frame("Anvil", UDim2.new(0.5, 0, 1, -112), UDim2.fromOffset(480, 148), Vector2.new(0.5, 1), gui)
	anvil.BackgroundTransparency = 0
	anvil.BackgroundColor3 = Panels.Card
	anvil.Visible = false
	Ui.outline(anvil, Ui.Ink)
	local bar = Ui.frame("Bar", UDim2.fromOffset(20, 22), UDim2.fromOffset(440, 34), Vector2.zero, anvil)
	bar.BackgroundTransparency = 0
	bar.BackgroundColor3 = rgb(44, 28, 30)
	Ui.round(bar, 6)
	local function zone(name: string, width: number, color: Color3): Frame
		local new = Ui.frame(name, UDim2.fromScale(0.5, 0.5), UDim2.new(width, 0, 1, -6), Vector2.new(0.5, 0.5), bar)
		new.BackgroundTransparency = 0
		new.BackgroundColor3 = color
		Ui.round(new, 4)
		return new
	end
	-- The mark goes from -1 to 1, so half as wide on a bar that goes from 0 to 1
	local good, perfect = zone("Good", List.Good, rgb(178, 84, 48)), zone("Perfect", List.Perfect, GOLD)
	local mark = Ui.frame("Mark", UDim2.fromScale(0, 0.5), UDim2.new(0, 7, 1, 16), Vector2.new(0.5, 0.5), bar)
	mark.BackgroundTransparency = 0
	mark.BackgroundColor3 = Ui.White
	mark.ZIndex = 3
	Ui.outline(mark, Ui.Ink)
	local hit = Ui.button("Strike", UDim2.fromOffset(20, 78), UDim2.fromOffset(440, 54), Vector2.zero, Ui.Red, anvil)
	hit.Text = if UserInputService.TouchEnabled then "STRIKE!" else "STRIKE! (SPACE or click)"
	hit.TextSize = 22

	local clang, dull = Sounds.phonk("Drop", player:WaitForChild("PlayerGui")), Sounds.phonk("Peg", player:WaitForChild("PlayerGui"))
	local function press()
		local now = swing
		local time = Workspace:GetServerTimeNow()
		if now and anvil.Visible and time > now.began then
			remote:FireServer("Strike", time)
			mark.Position = UDim2.fromScale((List.mark(time - now.began, now.strike) + 1) / 2, 0.5)
			swing = nil -- it stays where you hit until the next one
		end
	end
	hit.Activated:Connect(press)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.Space then
			press()
		end
	end)
	local size = Instance.new("UIScale")
	size.Parent = bar
	remote.OnClientEvent:Connect(function(what: string, one: any, began: any, gold: any)
		if what == "Swing" then
			swing = { strike = one, began = began, gold = gold }
			good.Position, perfect.Position = UDim2.fromScale((gold + 1) / 2, 0.5), UDim2.fromScale((gold + 1) / 2, 0.5)
		elseif what == "Struck" then
			over(if one == 2 then "PERFECT!" elseif one == 1 then "GOOD" else "MISS", if one == 2 then GOLD elseif one == 1 then Ui.White else rgb(200, 150, 140))
			if one > 0 then
				clang()
				size.Scale = 1 + one * 0.03
				TweenService:Create(size, TweenInfo.new(0.2), { Scale = 1 }):Play()
			else
				dull()
			end
		end
	end)
	return function()
		if swing then
			local along = List.mark(Workspace:GetServerTimeNow() - swing.began, swing.strike)
			mark.Position = UDim2.fromScale((along + 1) / 2, 0.5)
		end
	end
end

-- Evening lanterns: they drift up in front of you, and you tap them -----------
local FINGER = 74 -- how close a tap has to be, in pixels
type Lantern = { number: number, at: Vector3, born: number, sway: number, paper: BasePart, caps: { BasePart } }
local function loose(): (number) -> ()
	local folder = Instance.new("Folder")
	folder.Name = "LooseLanterns"
	folder.Parent = Workspace
	local list: { Lantern } = {}
	local bell = Sounds.phonk("Bell", player:WaitForChild("PlayerGui"), 1.2)

	local function gone(lantern: Lantern)
		local index = table.find(list, lantern)
		if index then
			table.remove(list, index)
		end
		lantern.paper:Destroy()
		for _, cap in lantern.caps do
			cap:Destroy()
		end
	end

	local function float(lantern: Lantern, time: number)
		local age = time - lantern.born
		local at = lantern.at + Vector3.new(math.sin(age * 1.7 + lantern.sway) * 1.2, age * 2.7, 0)
		local turn = CFrame.new(at) * CFrame.Angles(math.sin(age * 2 + lantern.sway) * 0.1, age * 0.6, 0)
		lantern.paper.CFrame = turn * CFrame.Angles(0, 0, math.pi / 2)
		for i, cap in lantern.caps do
			cap.CFrame = turn * CFrame.new(0, if i == 1 then 1.5 else -1.5, 0) * CFrame.Angles(0, 0, math.pi / 2)
		end
		-- It fades as it gets away.
		lantern.paper.Transparency = math.max(0.05, (age / List.LanternLife - 0.75) * 3.6)
	end

	remote.OnClientEvent:Connect(function(what: string, number: any)
		local root, camera = rootOf(), Workspace.CurrentCamera
		if what ~= "Lantern" or not root or not camera then
			return
		end
		local look = camera.CFrame.LookVector
		local ahead = math.atan2(look.X, look.Z) + (math.random() - 0.5) * 1.1
		local far = 13 + math.random() * 9
		local paper = Glow.solid("Lantern", Vector3.new(2.7, 2.6, 2.6), if number % 4 == 0 then PINK else rgb(255, 178, 84), folder, true)
		paper.Shape = Enum.PartType.Cylinder
		local caps: { BasePart } = {}
		for i = 1, 2 do
			local cap = Glow.solid("Cap", Vector3.new(0.36, 1.9, 1.9), rgb(72, 34, 30), folder, false)
			cap.Shape = Enum.PartType.Cylinder
			caps[i] = cap
		end
		for _, part in { paper, caps[1], caps[2] } do
			part.Anchored, part.CanCollide = true, false
		end
		local lantern: Lantern = { number = number :: number, at = root.Position + Vector3.new(math.sin(ahead) * far, -1.5, math.cos(ahead) * far), born = os.clock(), sway = (number :: number) * 1.3, paper = paper, caps = caps }
		float(lantern, lantern.born)
		table.insert(list, lantern)
	end)

	-- The lantern closest to where you tapped, if one is close enough
	local function tap(x: number, y: number, reach: number)
		local camera = Workspace.CurrentCamera
		local best: Lantern?, near = nil, reach
		for _, lantern in list do
			local spot, seen = camera:WorldToViewportPoint(lantern.paper.Position)
			local gap = (Vector2.new(spot.X, spot.Y) - Vector2.new(x, y)).Magnitude
			if seen and gap < near then
				best, near = lantern, gap
			end
		end
		if best then
			remote:FireServer("Pop", best.number)
			Glow.sparks(best.paper.Position, best.paper.Color, 18, 14)
			Glow.ripple(best.paper.Position, best.paper.Color, 5, 0.4)
			over("+1", GOLD)
			bell()
			gone(best)
		end
	end
	UserInputService.InputBegan:Connect(function(input: InputObject, used: boolean)
		if used or player:GetAttribute("Trial") ~= "toll" then
			return
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local inset = game:GetService("GuiService"):GetGuiInset()
			tap(input.Position.X, input.Position.Y + inset.Y, FINGER)
		elseif input.KeyCode == Enum.KeyCode.ButtonR2 then -- a controller takes the one nearest the middle
			local middle = Workspace.CurrentCamera.ViewportSize / 2
			tap(middle.X, middle.Y, middle.Y)
		end
	end)
	return function(time: number)
		local done = player:GetAttribute("Trial") ~= "toll"
		for _, lantern in table.clone(list) do
			if done or time - lantern.born > List.LanternLife then
				gone(lantern)
			else
				float(lantern, time)
			end
		end
	end
end

-- The bells -------------------------------------------------------------------

local function buildBells(gui: Instance)
	bells = Ui.frame("Bells", UDim2.new(0.5, 0, 1, -112), UDim2.fromOffset(480, 190), Vector2.new(0.5, 1), gui)
	bells.BackgroundTransparency = 0
	bells.BackgroundColor3 = Panels.Card
	bells.Visible = false
	Ui.outline(bells, Ui.Ink)
	local say = Ui.label("Say", UDim2.fromOffset(0, 158), UDim2.new(1, 0, 0, 24), 18, bells)
	local spirit = Ui.frame("Spirit", UDim2.fromOffset(0, 118), UDim2.fromOffset(46, 46), Vector2.new(0.5, 0.5), bells)
	spirit.BackgroundTransparency = 1
	local face = Ui.frame("Face", UDim2.fromScale(0.5, 0.56), UDim2.fromScale(0.86, 0.8), Vector2.new(0.5, 0.5), spirit)
	face.BackgroundTransparency = 0
	face.BackgroundColor3 = rgb(250, 240, 222)
	Ui.round(face, 20)
	Ui.outline(face, Ui.Ink)
	for side = -1, 1, 2 do -- ears and eyes
		local ear = Ui.frame("Ear", UDim2.fromScale(0.5 + side * 0.26, 0.2), UDim2.fromScale(0.26, 0.26), Vector2.new(0.5, 0.5), spirit)
		ear.BackgroundTransparency = 0
		ear.BackgroundColor3 = PINK
		ear.Rotation = 45
		ear.ZIndex = 0
		local eye = Ui.frame("Eye", UDim2.fromScale(0.5 + side * 0.2, 0.5), UDim2.fromScale(0.13, 0.2), Vector2.new(0.5, 0.5), face)
		eye.BackgroundTransparency = 0
		eye.BackgroundColor3 = Ui.Ink
		Ui.round(eye, 6)
	end

	local LEFT, GAP, LOW, HIGH = 90, 150, 86, 42
	local places: { TextButton } = {}
	local choosing = false
	local ring, knock = Sounds.phonk("Win", player:WaitForChild("PlayerGui")), Sounds.phonk("Peg", player:WaitForChild("PlayerGui"))
	local function spot(number: number, y: number): UDim2
		return UDim2.fromOffset(LEFT + (number - 1) * GAP, y)
	end
	for i = 1, 3 do
		local bell = Ui.button("Bell" .. i, spot(i, LOW), UDim2.fromOffset(92, 100), Vector2.new(0.5, 0.5), ICE, bells)
		bell.Text = ""
		bell.ZIndex = 3
		local top = Ui.frame("Top", UDim2.new(0.5, 0, 0, -6), UDim2.fromOffset(26, 16), Vector2.new(0.5, 0.5), bell)
		top.BackgroundTransparency = 0
		top.BackgroundColor3 = rgb(116, 160, 186)
		Ui.round(top, 6)
		Ui.outline(top, Ui.Ink)
		local band = Ui.frame("Band", UDim2.fromScale(0.5, 0.74), UDim2.new(1, -6, 0, 9), Vector2.new(0.5, 0.5), bell)
		band.BackgroundTransparency = 0
		band.BackgroundColor3 = rgb(116, 160, 186)
		places[i] = bell
		bell.Activated:Connect(function()
			if choosing then
				choosing = false
				remote:FireServer("Pick", table.find(places, bell))
			end
		end)
	end
	local function lift(bell: TextButton, number: number, up: boolean)
		TweenService:Create(bell, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Position = spot(number, if up then HIGH else LOW) }):Play()
	end
	local shows = 0
	remote.OnClientEvent:Connect(function(what: string, one: any, two: any, swaps: any)
		if what == "Bells" then
			shows += 1
			local show = shows
			choosing = false
			say.Text = `ROUND {one}`
			for i, bell in places do
				bell.Position = spot(i, LOW)
			end
			spirit.Position, spirit.Visible = spot(two, 112), true
			lift(places[two], two, true)
			task.wait(List.Look - 0.4)
			lift(places[two], two, false)
			task.wait(0.4)
			spirit.Visible = false
			local seconds = List.swapSeconds(one)
			for _, pair in swaps do
				if shows ~= show then
					return
				end
				local a, b = places[pair[1]], places[pair[2]]
				places[pair[1]], places[pair[2]] = b, a
				local slide = TweenInfo.new(seconds * 0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				TweenService:Create(a, slide, { Position = spot(pair[2], LOW) }):Play()
				TweenService:Create(b, slide, { Position = spot(pair[1], LOW) }):Play()
				knock()
				task.wait(seconds)
			end
			if shows == show then
				say.Text = "WHICH ONE?"
				choosing = true
			end
		elseif what == "Picked" then
			spirit.Position, spirit.Visible = spot(two, 112), true
			lift(places[two], two, true)
			say.Text = if one then "FOUND IT!" else "NOPE. OVER HERE!"
			if one then
				ring()
				over("FOUND!", ICE)
			end
		end
	end)
end

-- free is false in fights, workouts and the tutorial. Runs a few times a second.
-- True if there's a game here, so nothing else uses the same spot on the screen.
function Trials.update(zone: string?, free: boolean): boolean
	local id = player:GetAttribute("Trial")
	local trial = List.at(zone)
	here = if trial and free and not id and Panels.stat("Top") >= trial.rebirths then trial else nil
	playButton.Visible = here ~= nil and not Panels.isOpen()
	if here then
		local best = Panels.count("TrialBest", here.id)
		playButton.Text = `      {here.name}{if best > 0 and here.id ~= "echo" then `  •  BEST {best}` else ""}`
	end
	return id ~= nil or here ~= nil
end

function Trials.build(gui: Instance)
	playButton = Ui.button("PlayTrial", UDim2.new(0.5, 0, 1, -112), UDim2.fromOffset(310, 48), Vector2.new(0.5, 1), Ui.Red, gui)
	playButton.TextSize = 18
	playButton.Visible = false
	Icons.draw("Missions", UDim2.new(0, 28, 0.5, 0), 30, playButton)
	playButton.Activated:Connect(function()
		remote:FireServer("Start")
	end)
	local refresh, moveMark = buildStrip(gui), buildAnvil(gui)
	buildBells(gui)
	local movePetal, moveLanterns = petals(), loose()
	local function look()
		local id = player:GetAttribute("Trial")
		anvil.Visible = id == "anvil"
		strip.Visible = id ~= nil
		if id == "bells" then
			bells.Visible = true
		else
			swing = if id == "anvil" then swing else nil
			task.delay(1.4, function() -- so you see where it was
				bells.Visible = player:GetAttribute("Trial") == "bells"
			end)
		end
	end
	player:GetAttributeChangedSignal("Trial"):Connect(look)
	look()
	RunService.PreSimulation:Connect(function()
		movePetal(os.clock())
		moveLanterns(os.clock())
		if strip.Visible then
			refresh()
			moveMark()
		end
	end)
end

return Trials
