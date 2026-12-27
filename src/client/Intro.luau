--!strict
-- The opening animation: AURA BATTLES slams in letter by letter, an aura ring
-- bursts out behind it, and then you're told to find Josh.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local TITLE = "AURA BATTLES"
local LETTER_WIDTH = 0.066
local PURPLE = Color3.fromRGB(150, 110, 235)

local Intro = {}
local gui: ScreenGui? = nil

local function tween(item: Instance, seconds: number, style: Enum.EasingStyle, goal: { [string]: any })
	TweenService:Create(item, TweenInfo.new(seconds, style, Enum.EasingDirection.Out), goal):Play()
end

local function text(name: string, message: string, x: number, y: number, width: number, height: number, parent: Instance): TextLabel
	local new = Ui.label(name, UDim2.fromScale(x, y), UDim2.fromScale(width, height), 40, parent)
	new.AnchorPoint = Vector2.new(0.5, 0.5)
	new.TextScaled = true
	new.Text = message
	new.TextTransparency = 1
	return new
end

function Intro.stop()
	if gui then
		gui:Destroy()
		gui = nil
	end
end

-- Takes about seven seconds. Stops early if stillWanted says so.
function Intro.play(stillWanted: () -> boolean)
	local screen = Instance.new("ScreenGui")
	screen.Name = "Intro"
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 4
	screen.ResetOnSpawn = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui = screen
	local shade = Ui.frame("Shade", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.1, 1.1), Vector2.new(0.5, 0.5), screen)
	shade.BackgroundColor3 = Color3.fromRGB(10, 10, 18)
	shade.BackgroundTransparency = 0
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local slam, boom = Sounds.new("swordslash", 0.2, screen), Sounds.new("collide", 0.25, screen)

	task.wait(0.5)
	local letters: { TextLabel } = {}
	for i = 1, #TITLE do
		local letter = string.sub(TITLE, i, i)
		if letter ~= " " then
			if not stillWanted() then
				return
			end
			local x = 0.5 + (i - (#TITLE + 1) / 2) * LETTER_WIDTH
			local label = text("Letter", letter, x, 0.2, 0.2, 0.55, screen)
			label.Font = Enum.Font.GrenzeGotisch
			label.ZIndex = 3
			table.insert(letters, label)
			tween(label, 0.22, Enum.EasingStyle.Quad, {
				Position = UDim2.fromScale(x, 0.44),
				Size = UDim2.fromScale(0.09, 0.24),
				TextTransparency = 0,
			})
			slam.PlaybackSpeed = 0.8 + i * 0.05
			slam:Play()
			task.wait(0.11)
		end
	end
	task.wait(0.25)
	if not stillWanted() then
		return
	end

	-- The aura burst
	boom:Play()
	for i = 1, 3 do
		local ring = Ui.frame("Ring", UDim2.fromScale(0.5, 0.44), UDim2.fromScale(0.05, 0.05), Vector2.new(0.5, 0.5), screen)
		ring.BackgroundTransparency = 1
		ring.ZIndex = 2
		Ui.round(ring, 2000)
		local square = Instance.new("UIAspectRatioConstraint")
		square.Parent = ring
		local stroke = Instance.new("UIStroke")
		stroke.Color = PURPLE
		stroke.Thickness = 10 - i * 2
		stroke.Parent = ring
		tween(ring, 0.9 + i * 0.35, Enum.EasingStyle.Quad, { Size = UDim2.fromScale(1.6, 1.6) })
		tween(stroke, 0.9 + i * 0.35, Enum.EasingStyle.Quad, { Transparency = 1 })
	end
	for _, label in letters do
		local glow = Instance.new("UIStroke")
		glow.Color = PURPLE
		glow.Thickness = 3
		glow.Parent = label
		tween(label, 0.6, Enum.EasingStyle.Quad, { TextColor3 = Color3.fromRGB(226, 212, 255) })
	end
	local line = Ui.frame("Line", UDim2.fromScale(0.5, 0.59), UDim2.new(0, 0, 0, 3), Vector2.new(0.5, 0.5), screen)
	line.BackgroundColor3 = PURPLE
	line.BackgroundTransparency = 0
	tween(line, 0.7, Enum.EasingStyle.Quad, { Size = UDim2.new(0.6, 0, 0, 3) })
	local tagline = text("Tagline", "TRAIN.  REBIRTH.  FIGHT.", 0.5, 0.645, 0.5, 0.045, screen)
	tween(tagline, 0.8, Enum.EasingStyle.Quad, { TextTransparency = 0 })
	task.wait(2.2)
	if not stillWanted() then
		return
	end

	-- The title fades and the city appears behind the next line
	for _, item in screen:GetChildren() do
		if item:IsA("TextLabel") then
			tween(item, 0.5, Enum.EasingStyle.Quad, { TextTransparency = 1 })
			local glow = item:FindFirstChildOfClass("UIStroke")
			if glow then
				tween(glow, 0.5, Enum.EasingStyle.Quad, { Transparency = 1 })
			end
		end
	end
	tween(line, 0.5, Enum.EasingStyle.Quad, { BackgroundTransparency = 1 })
	tween(shade, 1.2, Enum.EasingStyle.Quad, { BackgroundTransparency = 0.45 })
	task.wait(0.5)
	if not stillWanted() then
		return
	end
	local trainee = text("Trainee", "A new trainee...", 0.5, 0.4, 0.8, 0.1, screen)
	trainee.Font = Enum.Font.GrenzeGotisch
	tween(trainee, 0.5, Enum.EasingStyle.Quad, { TextTransparency = 0 })
	task.wait(1)
	if not stillWanted() then
		return
	end
	local talk = text("Talk", "Talk to Josh", 0.5, 0.52, 0.6, 0.08, screen)
	talk.TextColor3 = Ui.Gold
	tween(talk, 0.4, Enum.EasingStyle.Quad, { TextTransparency = 0 })
	task.wait(1.8)
	if not stillWanted() then
		return
	end
	tween(shade, 0.6, Enum.EasingStyle.Quad, { BackgroundTransparency = 1 })
	tween(trainee, 0.6, Enum.EasingStyle.Quad, { TextTransparency = 1 })
	tween(talk, 0.6, Enum.EasingStyle.Quad, { TextTransparency = 1 })
	task.wait(0.6)
	if stillWanted() then
		Intro.stop()
	end
end

return Intro
