--!strict
-- The first thing anyone sees: the title over a glowing Spirit Tree, while the
-- rest of the game arrives. It uses nothing but this file, so it shows at once.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

local LONGEST = 15 -- never keeps anyone waiting longer than this
local FADE = 0.7
local rgb = Color3.fromRGB
local GOLD, ORANGE = rgb(255, 206, 96), rgb(255, 132, 36)

local gui = Instance.new("ScreenGui")
gui.Name = "Loading"
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local group = Instance.new("CanvasGroup") -- so it all fades as one
group.Size = UDim2.fromScale(1, 1)
group.BorderSizePixel = 0
group.BackgroundColor3 = Color3.new(1, 1, 1)
group.Parent = gui

local function shade(parent: Instance, colors: { Color3 })
	local points = {}
	for i, color in colors do
		table.insert(points, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color))
	end
	local new = Instance.new("UIGradient")
	new.Color = ColorSequence.new(points)
	new.Rotation = 90
	new.Parent = parent
end
shade(group, { rgb(24, 20, 58), rgb(104, 52, 104), rgb(238, 126, 92) })

-- The tree, in a square that keeps its shape on any screen
local tree = Instance.new("Frame")
tree.AnchorPoint = Vector2.new(0.5, 0.5)
tree.Position = UDim2.fromScale(0.5, 0.34)
tree.Size = UDim2.fromScale(0.5, 0.5)
tree.BackgroundTransparency = 1
tree.Parent = group
local square = Instance.new("UIAspectRatioConstraint")
square.Parent = tree

local function blob(x: number, y: number, wide: number, tall: number, color: Color3, clear: number, turn: number, parent: Instance): Frame
	local new = Instance.new("Frame")
	new.AnchorPoint = Vector2.new(0.5, 0.5)
	new.Position = UDim2.fromScale(x, y)
	new.Size = UDim2.fromScale(wide, tall)
	new.BackgroundColor3 = color
	new.BackgroundTransparency = clear
	new.BorderSizePixel = 0
	new.Rotation = turn
	new.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = new
	return new
end

local halo = blob(0.5, 0.42, 1.06, 1.06, rgb(255, 214, 140), 0.84, 0, tree)
blob(0.5, 0.42, 0.82, 0.82, rgb(255, 224, 160), 0.78, 0, tree)
local INK = rgb(36, 20, 50)
blob(0.5, 0.95, 0.94, 0.12, INK, 0, 0, tree) -- the island
blob(0.5, 1.0, 0.6, 0.12, INK, 0, 0, tree)
blob(0.52, 0.72, 0.11, 0.5, INK, 0, 7, tree) -- a leaning trunk, roots and boughs
blob(0.43, 0.9, 0.2, 0.06, INK, 0, -28, tree)
blob(0.6, 0.9, 0.2, 0.06, INK, 0, 30, tree)
blob(0.38, 0.5, 0.34, 0.06, INK, 0, 34, tree)
blob(0.66, 0.48, 0.32, 0.06, INK, 0, -32, tree)
for _, leaf in { { 0.24, 0.38, 0.38, 0.2 }, { 0.77, 0.36, 0.38, 0.2 }, { 0.5, 0.22, 0.52, 0.26 }, { 0.5, 0.42, 0.42, 0.2 } } do
	blob(leaf[1], leaf[2], leaf[3], leaf[4], rgb(46, 108, 104), 0, 0, tree)
	blob(leaf[1] - 0.02, leaf[2] - 0.025, leaf[3] * 0.84, leaf[4] * 0.68, rgb(82, 168, 138), 0, 0, tree)
end
local wisps = {}
for i = 1, 7 do
	wisps[i] = blob(0.5, 0.5, 0.024, 0.024, rgb(190, 255, 232), 0.1, 0, tree)
end

local function line(text: string, y: number, tall: number, color: Color3, parent: Instance): TextLabel
	local new = Instance.new("TextLabel")
	new.AnchorPoint = Vector2.new(0.5, 0.5)
	new.Position = UDim2.fromScale(0.5, y)
	new.Size = UDim2.fromScale(0.86, tall)
	new.BackgroundTransparency = 1
	new.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
	new.Text = text
	new.TextColor3 = color
	new.TextScaled = true
	new.Parent = parent
	return new
end
for depth = 4, 1, -1 do -- the orange side behind the title
	line("ANIME AURA TRAINER", 0.7 + depth * 0.0022, 0.13, ORANGE:Lerp(rgb(150, 50, 16), depth / 4), group)
end
local title = line("ANIME AURA TRAINER", 0.7, 0.13, Color3.new(1, 1, 1), group)
shade(title, { rgb(120, 168, 226), rgb(30, 44, 110), rgb(14, 20, 60) })
local rim = Instance.new("UIStroke")
rim.Color = rgb(206, 228, 250)
rim.Thickness = 3
rim.Parent = title
line("Gathering aura...", 0.83, 0.036, rgb(255, 236, 214), group)

local track = blob(0.5, 0.88, 0.34, 0.016, rgb(30, 18, 48), 0.2, 0, group)
local fill = blob(0, 0.5, 0, 1, GOLD, 0, 0, track)
fill.AnchorPoint = Vector2.new(0, 0.5)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
gui.Parent = playerGui
ReplicatedFirst:RemoveDefaultLoadingScreen()

-- How much of the game is here: the world, the screen, then your save
local function ready(): number
	local count = 0
	for _, there in { game:IsLoaded(), playerGui:FindFirstChild("Hud") ~= nil, player:GetAttribute("Loaded") == true } do
		if there then
			count += 1
		end
	end
	return count / 3
end

local started, shown = os.clock(), 0
while true do
	local now = os.clock() - started
	local target = math.max(ready(), math.min(0.9, now / LONGEST))
	shown += (target - shown) * 0.12
	fill.Size = UDim2.fromScale(math.clamp(shown, 0, 1), 1)
	halo.Size = UDim2.fromScale(1.06 + math.sin(now * 1.4) * 0.03, 1.06 + math.sin(now * 1.4) * 0.03)
	for i, wisp in wisps do -- they drift slowly up through the leaves
		local along = (now * 0.09 + i / #wisps) % 1
		wisp.Position = UDim2.fromScale(0.5 + math.sin(i * 2.4 + now * 0.5) * 0.38, 0.95 - along * 0.95)
		wisp.BackgroundTransparency = 1 - math.sin(along * math.pi) * 0.9
	end
	if (target == 1 and shown > 0.97) or now > LONGEST then
		break
	end
	task.wait(1 / 30)
end
TweenService:Create(group, TweenInfo.new(FADE), { GroupTransparency = 1 }):Play()
task.wait(FADE)
gui:Destroy()
