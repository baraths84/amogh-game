--!strict
-- The loading screen, for when the game really has to load. The bar shows what has really loaded: the game itself, the map, the
-- menus, and every sound. When it is full you can press SKIP, or it goes by itself.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local WORDS = "BRAINROT 5 GAMES" -- the name on the screen. Change it here.
local WAIT = 8 -- seconds until it goes by itself once everything is there
local QUICK = 1.5 -- if everything is there within this many seconds, the screen never shows
local LONGEST = 25 -- a sound that never arrives doesn't keep anyone waiting

local camera = Workspace.CurrentCamera
local k = math.clamp((if camera then camera.ViewportSize.Y else 720) / 720, 0.5, 1.3) -- smaller on phones
local heavy = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local screen = Instance.new("ScreenGui")
screen.Name = "Loading"
screen.IgnoreGuiInset = true
screen.ScreenInsets = Enum.ScreenInsets.None
screen.ResetOnSpawn = false
screen.DisplayOrder = 100

local function box(name: string, at: UDim2, size: UDim2, color: Color3, round: number, parent: Instance): Frame
	local new = Instance.new("Frame")
	new.Name = name
	new.AnchorPoint = Vector2.new(0.5, 0.5)
	new.Position, new.Size = at, size
	new.BackgroundColor3 = color
	new.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, round)
	corner.Parent = new
	new.Parent = parent
	return new
end
local function edge(on: GuiObject, thick: number, mode: Enum.ApplyStrokeMode)
	local line = Instance.new("UIStroke")
	line.Thickness = thick
	line.Color = Color3.fromRGB(14, 14, 18)
	line.ApplyStrokeMode = mode
	line.Parent = on
end
local function text(name: string, words: string, at: UDim2, size: UDim2, most: number, parent: Instance): TextLabel
	local new = Instance.new("TextLabel")
	new.Name = name
	new.AnchorPoint = Vector2.new(0.5, 0.5)
	new.Position, new.Size = at, size
	new.BackgroundTransparency = 1
	new.FontFace = heavy
	new.Text = words
	new.TextColor3 = Color3.new(1, 1, 1)
	new.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = most
	limit.Parent = new
	edge(new, 4, Enum.ApplyStrokeMode.Contextual)
	new.Parent = parent
	return new
end

local back = box("Back", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), Color3.fromRGB(143, 224, 74), 0, screen)
-- Studs, like the ground of the safe zone
for i = 0, 15 do
	for n = 0, 8 do
		local stud = box("Stud", UDim2.fromScale((i + 0.5) / 16, (n + 0.5) / 9), UDim2.fromScale(0.026, 0.046), Color3.fromRGB(158, 234, 92), 6, back)
		local shade = Instance.new("UIStroke")
		shade.Thickness = 2
		shade.Color = Color3.fromRGB(118, 196, 56)
		shade.Parent = stud
	end
end
text("Words", WORDS, UDim2.fromScale(0.5, 0.3), UDim2.fromScale(0.86, 0.17), 110, back)
-- Five blocks that jump one after the other
local blocks: { Frame } = {}
for i, color in { Color3.fromRGB(246, 154, 56), Color3.fromRGB(122, 58, 220), Color3.fromRGB(52, 146, 246), Color3.fromRGB(226, 66, 58), Color3.fromRGB(255, 205, 56) } do
	local block = box("Block", UDim2.new(0.5, (i - 3) * 62 * k, 0.55, 0), UDim2.fromOffset(48 * k, 48 * k), color, 8, back)
	edge(block, 3, Enum.ApplyStrokeMode.Border)
	for n = 0, 3 do
		box("Stud", UDim2.fromScale(0.3 + n % 2 * 0.4, 0.3 + n // 2 * 0.4), UDim2.fromScale(0.24, 0.24), color:Lerp(Color3.new(1, 1, 1), 0.25), 3, block)
	end
	blocks[i] = block
end
local bar = box("Bar", UDim2.fromScale(0.5, 0.73), UDim2.new(0.5, 0, 0, 34 * k), Color3.fromRGB(28, 32, 44), 10, back)
edge(bar, 4, Enum.ApplyStrokeMode.Border)
local fill = box("Fill", UDim2.fromScale(0, 0.5), UDim2.fromScale(0, 1), Color3.fromRGB(255, 205, 56), 10, bar)
fill.AnchorPoint = Vector2.new(0, 0.5)
local percent = text("Percent", "0%", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 0.84), 28, bar)
local skip = Instance.new("TextButton")
skip.Name = "Skip"
skip.AnchorPoint = Vector2.new(0.5, 0.5)
skip.Position, skip.Size = UDim2.fromScale(0.5, 0.87), UDim2.fromOffset(200 * k, 56 * k)
skip.BackgroundColor3 = Color3.fromRGB(64, 200, 76)
skip.FontFace = heavy
skip.Text = "SKIP"
skip.TextSize = 32 * k
skip.TextColor3 = Color3.new(1, 1, 1)
skip.Visible = false
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(0, 12)
round.Parent = skip
edge(skip, 4, Enum.ApplyStrokeMode.Border)
skip.Parent = back

local player = Players.LocalPlayer

local done, all = 0, 4 -- the game, the map, the menus, the character. Sounds are added below.
local shown, full, gone = 0, false, false
local began = os.clock()

local function leave()
	if gone then
		return
	end
	gone = true
	TweenService:Create(back, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0.5, -0.6) }):Play()
	task.delay(0.5, function()
		screen:Destroy()
	end)
end
skip.Activated:Connect(leave)

local function step(wait: () -> ())
	task.spawn(function()
		wait()
		done += 1
	end)
end
step(function()
	while not game:IsLoaded() do
		task.wait(0.1)
	end
end)
step(function()
	Workspace:WaitForChild("Map"):WaitForChild("Track")
end)
step(function()
	player:WaitForChild("PlayerGui"):WaitForChild("Game")
end)
step(function()
	if not player.Character then
		player.CharacterAdded:Wait()
	end
end)
-- Nobody has to look at this when there is hardly anything left to load
while done < all and os.clock() - began < QUICK do
	task.wait(0.05)
end
if done >= all then
	ReplicatedFirst:RemoveDefaultLoadingScreen()
	screen:Destroy()
	return
end
-- The sounds
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")) :: any
local sounds: { Instance } = {}
for _, id in { Config.HussSound, table.unpack(Config.Music) } do
	local sound = Instance.new("Sound")
	sound.SoundId = `rbxassetid://{id}`
	table.insert(sounds, sound)
end
all += #sounds
for _, sound in sounds do
	step(function()
		pcall(function()
			ContentProvider:PreloadAsync({ sound })
		end)
	end)
end

screen.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()
local loop: RBXScriptConnection
loop = RunService.PreRender:Connect(function(dt)
	if not screen.Parent then
		loop:Disconnect()
		return
	end
	local real = if os.clock() - began > LONGEST then 1 else math.min(1, done / all)
	shown += (real - shown) * math.min(1, dt * 7)
	if real == 1 and shown > 0.985 then
		shown = 1
	end
	fill.Size = UDim2.fromScale(shown, 1)
	percent.Text = `{math.floor(shown * 100)}%`
	for i, block in blocks do
		local jump = math.max(0, math.sin(os.clock() * 5 - i * 0.7))
		block.Position = UDim2.new(0.5, (i - 3) * 62 * k, 0.55, -jump * 34 * k)
		block.Rotation = jump * 12
	end
	if shown == 1 and not full then
		full = true
		skip.Visible = true
		task.delay(WAIT, leave)
	end
end)
