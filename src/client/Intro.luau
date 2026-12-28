--!strict
-- The opening. A fight that gets cut short, then a short legend told over slow shots of the islands, then
-- ANIME AURA TRAINER slams in as the music drops. The music and the storyteller
-- are the only sounds.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Lettering = require(Shared:WaitForChild("Lettering"))
local Music = require(script.Parent.Music)
local Opening = require(script.Parent.Opening)
local Ui = require(script.Parent.Ui)
local Voice = require(script.Parent.Voice)

local LINES = { { text = "ANIME", y = 0.17 }, { text = "AURA", y = 0.42 }, { text = "TRAINER", y = 0.67 } }
local TAGS = { "TRAIN", "REBIRTH", "FIGHT" }
local BEAT = 0.23 -- half a beat at 130 beats a minute
local LETTER_WIDTH = 0.098
local BLUE = Color3.fromRGB(110, 170, 255)

local Intro = {}
local gui: ScreenGui? = nil
local filming: RBXScriptConnection? = nil

-- Each line of the legend, and a slow camera move to go with it: from, to, and
-- what it looks at. Positions match scripts/build_map.py.
type Shot = { text: string, from: Vector3, to: Vector3, at: Vector3 }
local TREE = Vector3.new(0, 26, 128)
local STORY: { Shot } = {
	{ text = "Far, far ago, one great Spirit Tree held the whole world together.", from = Vector3.new(-10, 5, 84), to = Vector3.new(-22, 14, 74), at = TREE },
	{ text = "Then came the Hush... a silence that drinks aura.", from = Vector3.new(-40, 34, -70), to = Vector3.new(-62, 26, -112), at = Vector3.new(-110, 6, -200) },
	{ text = "The world shattered! Its pieces drifted into the sky.", from = Vector3.new(-70, -26, 40), to = Vector3.new(-120, -8, 110), at = Vector3.new(20, 4, 10) },
	{ text = "Now the tree is waking. And it chose... you.", from = Vector3.new(0, 14, 34), to = Vector3.new(0, 9, 18), at = Vector3.new(0, 6, -20) },
}

local function tween(item: Instance, seconds: number, style: Enum.EasingStyle, goal: { [string]: any })
	TweenService:Create(item, TweenInfo.new(seconds, style, Enum.EasingDirection.Out), goal):Play()
end

-- Things in a layer move and fade together.
local function layer(name: string, order: number, parent: Instance): CanvasGroup
	local new = Instance.new("CanvasGroup")
	new.Name = name
	new.AnchorPoint = Vector2.new(0.5, 0.5)
	new.Position = UDim2.fromScale(0.5, 0.5)
	new.Size = UDim2.fromScale(1, 1)
	new.BackgroundTransparency = 1
	new.ZIndex = order
	new.Parent = parent
	return new
end

local function lettering(name: string, text: string, x: number, y: number, width: number, height: number, parent: Instance): Frame
	local new = Ui.frame(name, UDim2.fromScale(x, y), UDim2.fromScale(width, height), Vector2.new(0.5, 0.5), parent)
	new.BackgroundTransparency = 1
	Lettering.write(text, nil, new, Vector2.new(if #text == 1 then 0.05 else 0.006, 0.07))
	return new
end

function Intro.stop()
	if gui then
		gui:Destroy()
		gui = nil
		Voice.stop()
		Music.release()
	end
	if filming then
		filming:Disconnect()
		filming = nil
		local camera = Workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Custom -- back behind the player
		end
		local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("Hud")
		if hud and hud:IsA("ScreenGui") then
			hud.Enabled = true
		end
	end
end

-- Waits, and says whether to carry on
local function hold(seconds: number, stillWanted: () -> boolean): boolean
	task.wait(seconds)
	return stillWanted()
end

-- Tells the legend. Returns false if it was skipped.
local function tell(screen: ScreenGui, shade: Frame, stillWanted: () -> boolean): boolean
	local hud = screen.Parent and screen.Parent:FindFirstChild("Hud")
	if hud and hud:IsA("ScreenGui") then
		hud.Enabled = false
	end
	local shot, started, seconds = STORY[1], os.clock(), 4
	filming = RunService.PreSimulation:Connect(function()
		local camera = Workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Scriptable
			local along = math.min(1, (os.clock() - started) / seconds)
			camera.CFrame = CFrame.lookAt(shot.from:Lerp(shot.to, along), shot.at)
		end
	end)
	local film = layer("Story", 5, screen)
	for _, top in { true, false } do -- black bars, like a film
		local bar = Ui.frame("Bar", UDim2.fromScale(0, if top then 0 else 0.88), UDim2.fromScale(1, 0.12), Vector2.zero, film)
		bar.BackgroundColor3 = Color3.fromRGB(6, 6, 14)
		bar.BackgroundTransparency = 0
	end
	local line = Ui.label("Line", UDim2.fromScale(0.12, 0.68), UDim2.fromScale(0.76, 0.16), 40, film)
	line.TextScaled = true
	line.TextWrapped = true
	local most = Instance.new("UITextSizeConstraint")
	most.MaxTextSize = 46
	most.Parent = line
	local ink = Instance.new("UIStroke")
	ink.Thickness = 2.5
	ink.Color = Color3.fromRGB(12, 12, 34)
	ink.Parent = line
	local onward = false -- a press anywhere goes to the next part
	local press = Instance.new("TextButton")
	press.Name, press.Size, press.Text = "Press", UDim2.fromScale(1, 1), ""
	press.BackgroundTransparency, press.ZIndex = 1, 2
	press.Activated:Connect(function()
		onward = true
	end)
	press.Parent = film
	for _, scene in STORY do
		onward = false
		-- The picture dims, changes, and comes back.
		shot, started = scene, os.clock()
		seconds = 1.9 + #scene.text * 0.03
		line.Text = scene.text
		line.TextTransparency = 1
		ink.Transparency = 1
		tween(shade, 0.7, Enum.EasingStyle.Quad, { BackgroundTransparency = 0.72 })
		tween(line, 0.7, Enum.EasingStyle.Quad, { TextTransparency = 0 })
		tween(ink, 0.7, Enum.EasingStyle.Quad, { Transparency = 0 })
		Voice.say("Story", scene.text)
		local stop = os.clock() + seconds - 0.5
		while not onward and os.clock() < stop do
			if not hold(0.1, stillWanted) then
				return false
			end
		end
		local cap = os.clock() + 2.5
		while not onward and Voice.speaking() and os.clock() < cap do
			if not hold(0.1, stillWanted) then
				return false
			end
		end
		tween(shade, 0.5, Enum.EasingStyle.Quad, { BackgroundTransparency = 0 })
		tween(line, 0.4, Enum.EasingStyle.Quad, { TextTransparency = 1 })
		tween(ink, 0.4, Enum.EasingStyle.Quad, { Transparency = 1 })
		if not hold(0.5, stillWanted) then
			return false
		end
	end
	film:Destroy()
	return true
end

-- Streaks of light that shoot past behind the title
local function streak(parent: Instance, index: number)
	local y = (index * 0.37) % 1
	local fromLeft = index % 2 == 0
	local new = Ui.frame("Streak", UDim2.fromScale(if fromLeft then -0.4 else 1.4, y), UDim2.new(0.35, 0, 0, 2 + index % 4), Vector2.new(0.5, 0.5), parent)
	new.BackgroundColor3 = if index % 3 == 0 then BLUE else Ui.Orange
	new.BackgroundTransparency = 0.45
	tween(new, 0.7, Enum.EasingStyle.Quad, { Position = UDim2.fromScale(if fromLeft then 1.4 else -0.4, y) })
end

local function burst(parent: Instance)
	for i = 1, 4 do
		local ring = Ui.frame("Ring", UDim2.fromScale(0.5, 0.43), UDim2.fromScale(0.05, 0.05), Vector2.new(0.5, 0.5), parent)
		ring.BackgroundTransparency = 1
		Ui.round(ring, 2000)
		local square = Instance.new("UIAspectRatioConstraint")
		square.Parent = ring
		local stroke = Ui.outline(ring, if i % 2 == 0 then BLUE else Ui.Orange)
		stroke.Thickness = 16 - i * 3
		tween(ring, 0.8 + i * 0.35, Enum.EasingStyle.Quad, { Size = UDim2.fromScale(1.9, 1.9) })
		tween(stroke, 0.8 + i * 0.35, Enum.EasingStyle.Quad, { Transparency = 1 })
	end
	for i = 1, 26 do -- embers thrown out from the middle
		local angle, reach = i * 2.4, 0.3 + i % 5 * 0.09
		local size = 5 + i % 4 * 3
		local ember = Ui.frame("Ember", UDim2.fromScale(0.5, 0.43), UDim2.fromOffset(size, size), Vector2.new(0.5, 0.5), parent)
		ember.BackgroundColor3 = if i % 3 == 0 then BLUE else Ui.Orange
		ember.BackgroundTransparency = 0
		ember.Rotation = i * 20
		tween(ember, 1.4 + i % 4 * 0.3, Enum.EasingStyle.Quint, {
			Position = UDim2.fromScale(0.5 + math.cos(angle) * reach, 0.43 + math.sin(angle) * reach * 1.3),
			BackgroundTransparency = 1,
			Rotation = i * 20 + 260,
		})
	end
end

-- Has the story's voice made ahead of time
function Intro.rehearse()
	for _, scene in STORY do
		Voice.prepare("Story", scene.text)
	end
end

-- Before anything makes a sound: a quiet card asking you to turn it up
local function volume(screen: ScreenGui, stillWanted: () -> boolean): boolean
	local card = layer("Volume", 6, screen)
	local speaker = Ui.frame("Speaker", UDim2.fromScale(0.5, 0.38), UDim2.fromOffset(120, 90), Vector2.new(0.5, 0.5), card)
	speaker.BackgroundTransparency = 1
	local back = Ui.frame("Back", UDim2.fromOffset(14, 28), UDim2.fromOffset(22, 34), Vector2.zero, speaker)
	back.BackgroundColor3, back.BackgroundTransparency = Color3.new(1, 1, 1), 0
	local cone = Ui.frame("Cone", UDim2.fromOffset(40, 45), UDim2.fromOffset(40, 40), Vector2.new(0.5, 0.5), speaker)
	cone.BackgroundColor3, cone.BackgroundTransparency, cone.Rotation = Color3.new(1, 1, 1), 0, 45
	local cut = Ui.frame("Cut", UDim2.fromOffset(41, 0), UDim2.fromOffset(40, 90), Vector2.zero, speaker)
	cut.BackgroundColor3, cut.BackgroundTransparency = Color3.fromRGB(14, 18, 46), 0
	local waves: { Frame } = {}
	for i = 1, 3 do -- sound, as three bars that rise in turn
		local wave = Ui.frame("Wave", UDim2.fromOffset(44 + i * 17, 45), UDim2.fromOffset(8, 14 + i * 16), Vector2.new(0.5, 0.5), speaker)
		wave.BackgroundColor3, wave.BackgroundTransparency = Ui.Gold, 0.8
		Ui.round(wave, 4)
		waves[i] = wave
	end
	local text = Ui.label("Text", UDim2.fromScale(0.1, 0.52), UDim2.fromScale(0.8, 0.09), 40, card)
	text.Text, text.TextScaled = "TURN YOUR VOLUME UP", true
	local small = Ui.label("Small", UDim2.fromScale(0.15, 0.62), UDim2.fromScale(0.7, 0.055), 24, card)
	small.Text, small.TextScaled = "We recommend playing with sound", true
	small.TextColor3 = Ui.Gold
	card.GroupTransparency = 1
	tween(card, 0.5, Enum.EasingStyle.Quad, { GroupTransparency = 0 })
	for step = 1, 7 do
		for i, wave in waves do
			tween(wave, 0.3, Enum.EasingStyle.Quad, { BackgroundTransparency = if i <= (step - 1) % 4 then 0 else 0.8 })
		end
		if not hold(0.3, stillWanted) then
			return false
		end
	end
	tween(card, 0.4, Enum.EasingStyle.Quad, { GroupTransparency = 1 })
	if not hold(0.4, stillWanted) then
		return false
	end
	card:Destroy()
	return true
end

-- The fight comes first, so people play within seconds. Stops early if stillWanted says so. guide is who to talk to.
function Intro.play(stillWanted: () -> boolean, guide: () -> string)
	local screen = Instance.new("ScreenGui")
	screen.Name = "Intro"
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 4
	screen.ResetOnSpawn = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui = screen
	Music.hush()
	local shade = Ui.frame("Shade", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.1, 1.1), Vector2.new(0.5, 0.5), screen)
	shade.BackgroundColor3 = Color3.new(1, 1, 1)
	shade.BackgroundTransparency = 0
	Lettering.shade(shade, {
		{ at = 0, color = Color3.fromRGB(8, 10, 28) },
		{ at = 0.55, color = Color3.fromRGB(22, 28, 70) },
		{ at = 1, color = Color3.fromRGB(92, 36, 20) },
	})
	local back, front = layer("Back", 2, screen), layer("Title", 3, screen)
	local punch = Instance.new("UIScale")
	punch.Parent = front
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	while screen.Parent and screen.Parent:FindFirstChild("Loading") do -- its curtain is still coming down
		task.wait(0.1)
	end
	if not stillWanted() or not volume(screen, stillWanted) then
		return
	end
	Music.release()
	Opening.play(screen, shade, stillWanted)
	if not stillWanted() then
		return
	end
	Music.hush()
	if not tell(screen, shade, stillWanted) then
		return
	end

	-- Each letter flies in from the side and lands on the beat.
	local count = 0
	for _, line in LINES do
		for i = 1, #line.text do
			if not stillWanted() then
				return
			end
			count += 1
			local x = 0.5 + (i - (#line.text + 1) / 2) * LETTER_WIDTH
			local side = if count % 2 == 0 then 1 else -1
			local letter = lettering("Letter", string.sub(line.text, i, i), x + side * 0.7, line.y - 0.1, 0.24, 0.62, front)
			letter.Rotation = side * 50
			tween(letter, BEAT * 0.9, Enum.EasingStyle.Back, {
				Position = UDim2.fromScale(x, line.y),
				Size = UDim2.fromScale(0.12, 0.27),
				Rotation = (i - (#line.text + 1) / 2) * 1.5,
			})
			streak(back, count * 2)
			streak(back, count * 2 + 1)
			task.wait(BEAT / 2)
		end
	end
	task.wait(BEAT * 2) -- a breath before the drop
	if not stillWanted() then
		return
	end

	-- The drop
	Music.drop()
	burst(back)
	for i = 1, 6 do -- a shake that settles
		task.delay(i * 0.05, function()
			front.Position = UDim2.new(0.5, (if i % 2 == 0 then 1 else -1) * (6 - i) * 3, 0.5, (6 - i) * 2)
		end)
	end
	-- From here the title swells with how loud the music is.
	local pulse = 0
	local beat = RunService.PreSimulation:Connect(function(elapsed)
		pulse += (Music.loudness() - pulse) * math.min(1, elapsed * 14)
		punch.Scale = 1 + pulse * 0.09
	end)
	screen.Destroying:Once(function()
		beat:Disconnect()
	end)
	for i, word in TAGS do
		task.wait(BEAT * 2)
		if not stillWanted() then
			return
		end
		local tag = lettering("Tagline", word, 0.5 + (i - 2) * 0.24, 1.05, 0.2, 0.09, front)
		tween(tag, BEAT, Enum.EasingStyle.Back, { Position = UDim2.fromScale(0.5 + (i - 2) * 0.24, 0.9) })
		streak(back, i * 5)
	end
	task.wait(1)
	if not stillWanted() then
		return
	end

	-- The title fades and the islands appear behind the next line.
	tween(front, 0.5, Enum.EasingStyle.Quad, { GroupTransparency = 1 })
	tween(shade, 1.2, Enum.EasingStyle.Quad, { BackgroundTransparency = 0.45 })
	task.wait(0.5)
	if not stillWanted() then
		return
	end
	local last = layer("Last", 4, screen)
	local trainee = lettering("Trainee", "A NEW TRAINEE...", 0.5, 0.3, 0.7, 0.12, last)
	tween(trainee, 0.4, Enum.EasingStyle.Back, { Position = UDim2.fromScale(0.5, 0.4) })
	task.wait(0.7)
	if not stillWanted() then
		return
	end
	local talk = Ui.label("Talk", UDim2.fromScale(0.2, 0.5), UDim2.fromScale(0.6, 0.08), 40, last)
	talk.TextScaled = true
	talk.TextColor3 = Ui.Gold
	talk.Text = `Talk to {guide()}`
	task.wait(0.9)
	if not stillWanted() then
		return
	end
	tween(shade, 0.6, Enum.EasingStyle.Quad, { BackgroundTransparency = 1 })
	tween(last, 0.6, Enum.EasingStyle.Quad, { GroupTransparency = 1 })
	task.wait(0.6)
	if stillWanted() then
		Intro.stop()
	end
end

return Intro
