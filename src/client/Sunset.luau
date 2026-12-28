--!strict
-- The sky behind the islands: it goes wherever you look from, with a low sun and
-- long bands of cloud. The Under has its own, with no sun at all. The real sun is in the same place, so
-- the shadows agree with it.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local FAR = 1100 -- behind everything on the map
local PANELS = 24
local LOW, HIGH = -700, 1000 -- how far down and up the painting goes
local SUN_UP, SUN_SIDE = math.rad(11), math.rad(-20) -- how high, and how far to the side of the real one, clear of the gym
local MOVED = 2 -- studs you move before it follows

local rgb = Color3.fromRGB

-- From far below you, to the horizon, to high overhead
local PAINT = {
	{ at = -700, color = rgb(110, 62, 98) },
	{ at = -260, color = rgb(196, 98, 104) },
	{ at = -40, color = rgb(255, 176, 112) },
	{ at = 40, color = rgb(255, 190, 116) },
	{ at = 170, color = rgb(255, 142, 96) },
	{ at = 360, color = rgb(232, 98, 112) },
	{ at = 600, color = rgb(158, 82, 136) },
	{ at = 1000, color = rgb(86, 66, 130) },
}
-- Down below: black overhead, and a fire somewhere past the edge of the world
local DEEP = {
	{ at = -700, color = rgb(8, 4, 6) },
	{ at = -260, color = rgb(26, 9, 11) },
	{ at = -40, color = rgb(118, 38, 26) },
	{ at = 40, color = rgb(132, 44, 28) },
	{ at = 170, color = rgb(68, 22, 25) },
	{ at = 360, color = rgb(32, 13, 21) },
	{ at = 600, color = rgb(15, 8, 14) },
	{ at = 1000, color = rgb(7, 4, 8) },
}
local GLOW_RINGS, GLOW_WIDEST, GLOW_STEP = 24, 960, 37 -- circles that add up to a soft glow
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
-- Thin clouds, pulled out sideways: side to side, up, width, height, how solid
local BANDS = {
	{ -210, -170, 560, 46, 0.75 }, { 170, -120, 480, 40, 0.6 }, { -60, -70, 420, 30, 0.5 }, { 290, -30, 520, 44, 0.55 }, { -370, -10, 460, 38, 0.5 },
	{ 80, -200, 640, 50, 0.8 }, { -280, 60, 360, 26, 0.4 }, { 380, 90, 380, 30, 0.4 },
}

local Sunset = {}
local parts: { BasePart } = {}
local homes: { CFrame } = {}
local gradients: { UIGradient } = {}
local sun: SurfaceGui? = nil
local last: Vector3? = nil

local function panel(name: string, size: Vector3, home: CFrame): SurfaceGui
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Parent = Workspace:FindFirstChild("PaintedSky")
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.LightInfluence = 0
	gui.MaxDistance = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.Parent = part
	table.insert(parts, part)
	table.insert(homes, home)
	return gui
end

local function sequence(from: { { at: number, color: Color3 } }): ColorSequence
	local colors = {}
	for i = #from, 1, -1 do -- a gradient runs from the top down
		table.insert(colors, ColorSequenceKeypoint.new(1 - (from[i].at - LOW) / (HIGH - LOW), from[i].color))
	end
	return ColorSequence.new(colors)
end

local function paint(gui: SurfaceGui)
	gui.CanvasSize = Vector2.new(8, 512)
	local sheet = Instance.new("Frame")
	sheet.Size = UDim2.fromScale(1, 1)
	sheet.BorderSizePixel = 0
	sheet.BackgroundColor3 = Color3.new(1, 1, 1)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = sequence(PAINT)
	gradient.Transparency = NumberSequence.new({ -- its top melts into the sky above
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.22, 0),
		NumberSequenceKeypoint.new(1, 0),
	})
	gradient.Parent = sheet
	table.insert(gradients, gradient)
	sheet.Parent = gui
end

local function round(gui: SurfaceGui, x: number, y: number, wide: number, tall: number, color: Color3, clear: number)
	local shape = Instance.new("Frame")
	shape.AnchorPoint = Vector2.new(0.5, 0.5)
	shape.Position = UDim2.fromOffset(x, y)
	shape.Size = UDim2.fromOffset(wide, tall)
	shape.BackgroundColor3 = color
	shape.BackgroundTransparency = clear
	shape.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = shape
	shape.Parent = gui
end

-- Changes the sky for the Under, and back. light is from 0 to 1: how much of the
-- Under shines again.
function Sunset.under(on: boolean, light: number)
	local look = PAINT
	if on then
		look = {}
		for i, step in DEEP do
			look[i] = { at = step.at, color = step.color:Lerp(PAINT[i].color, light * 0.45) }
		end
	end
	for _, gradient in gradients do
		gradient.Color = sequence(look)
	end
	if sun then
		sun.Enabled = not on
	end
end

local function follow()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local at = camera.CFrame.Position
	if last and (at - last).Magnitude < MOVED then
		return
	end
	last = at
	local places: { CFrame } = {}
	for i, home in homes do
		places[i] = home + at
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

function Sunset.start()
	local folder = Instance.new("Folder")
	folder.Name = "PaintedSky"
	folder.Parent = Workspace
	local wide = 2 * FAR * math.tan(math.pi / PANELS) + 2 -- so no gap shows between two of them
	for i = 1, PANELS do
		local home = CFrame.Angles(0, i / PANELS * math.pi * 2, 0) * CFrame.new(0, (LOW + HIGH) / 2, -FAR)
		paint(panel("SkyPanel", Vector3.new(wide, HIGH - LOW, 1), home))
	end
	local real = Lighting:GetSunDirection()
	local turn = math.atan2(-real.X, -real.Z) + SUN_SIDE
	local near = FAR - 210 -- so its edges stay in front of the panels too
	local gui = panel("SkySun", Vector3.new(1000, 1000, 1), CFrame.Angles(0, turn, 0) * CFrame.new(0, math.tan(SUN_UP) * near, -near))
	sun = gui
	gui.CanvasSize = Vector2.new(1000, 1000)
	for i = 0, GLOW_RINGS - 1 do
		local across = GLOW_WIDEST - i * GLOW_STEP
		round(gui, 500, 500, across, across, rgb(255, 214, 160), 0.988 - (i / GLOW_RINGS) ^ 3 * 0.11)
	end
	round(gui, 500, 500, 92, 92, rgb(255, 247, 226), 0)
	for _, band in BANDS do
		local cloud = Instance.new("ImageLabel")
		cloud.BackgroundTransparency = 1
		cloud.AnchorPoint = Vector2.new(0.5, 0.5)
		cloud.Position = UDim2.fromOffset(500 + band[1], 500 - band[2])
		cloud.Size = UDim2.fromOffset(band[3], band[4])
		cloud.Image = SMOKE
		cloud.ImageColor3 = rgb(255, 196, 160)
		cloud.ImageTransparency = 1 - band[5]
		cloud.Parent = gui
	end
	RunService.PreRender:Connect(follow)
end

return Sunset
