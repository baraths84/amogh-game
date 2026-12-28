--!strict
-- A trail of arrows on the ground, from you to where you should go, and a big
-- one bouncing above the spot.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Runner = require(script.Parent.Runner)

local COUNT, GAP = 60, 2.6
local COLOR = Color3.fromRGB(255, 255, 255)
local ON_SNOW = Color3.fromRGB(58, 132, 226) -- white can't be seen there

local Arrow = {}
local target: Vector3? = nil
local folder: Folder
local marks: { { BasePart } } = {}
local big: { BasePart } = {}
local chevrons: { any } = {}
local sign: TextLabel
local gui: BillboardGui

local function bar(size: Vector3): BasePart
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Material = Enum.Material.Neon
	part.Color = COLOR
	part.Size = size
	part.Parent = folder
	return part
end

-- Points somewhere, with words over it. nil turns it off.
function Arrow.to(where: Vector3?, words: string?)
	target = where
	local plaza = Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("Plaza")
	if plaza and #chevrons == 0 then
		for _, one in plaza:GetChildren() do
			if one.Name == "Chevron" then
				table.insert(chevrons, one)
			end
		end
	end
	for _, one in chevrons do -- never two trails at once
		one.LocalTransparencyModifier = if where then 1 else 0
	end
	local color = if where and where.Z > 0 and Config.Winter then ON_SNOW else COLOR
	if big[1].Color ~= color then
		for _, mark in marks do
			mark[1].Color, mark[2].Color = color, color
		end
		for _, part in big do
			part.Color = color
		end
	end
	folder.Parent = if where then Workspace else nil
	sign.Text = words or ""
end

function Arrow.start(font: Font)
	folder = Instance.new("Folder")
	folder.Name = "Arrow"
	for i = 1, COUNT do
		marks[i] = { bar(Vector3.new(1.5, 0.1, 0.5)), bar(Vector3.new(1.5, 0.1, 0.5)) }
	end
	big = { bar(Vector3.new(1.8, 5, 1.8)), bar(Vector3.new(4.4, 1.6, 1.8)), bar(Vector3.new(4.4, 1.6, 1.8)) }
	gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(26, 3.6)
	gui.StudsOffset = Vector3.new(0, 4.6, 0)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	sign = Instance.new("TextLabel")
	sign.Size = UDim2.fromScale(1, 1)
	sign.BackgroundTransparency = 1
	sign.TextScaled = true
	sign.FontFace = font
	sign.TextColor3 = Color3.new(1, 1, 1)
	local line = Instance.new("UIStroke")
	line.Thickness = 3
	line.Parent = sign
	sign.Parent = gui
	gui.Parent = big[1]
	RunService.PreRender:Connect(function()
		local to = target
		local root = Runner.body()
		if not to or not root then
			return
		end
		local from = Vector3.new(root.Position.X, 0.3, root.Position.Z)
		local flat = Vector3.new(to.X, 0.3, to.Z)
		local far = (flat - from).Magnitude
		local time = os.clock()
		local way = if far > 0.5 then CFrame.lookAt(from, flat) else CFrame.new(from)
		for i, pair in marks do
			local along = (i - 1 + time * 1.4 % 1) * GAP + 3
			local seen = along < far - 2
			local at = way * CFrame.new(0, 0, -along)
			for s, part in pair do
				local side = if s == 1 then -1 else 1
				part.Transparency = if seen then 0.1 else 1
				part.CFrame = at * CFrame.new(side * 0.48, 0, 0) * CFrame.Angles(0, side * -0.7, 0)
			end
		end
		local top = CFrame.new(to.X, to.Y + 9 + math.sin(time * 4) * 1.2, to.Z) * CFrame.Angles(0, time, 0)
		big[1].CFrame = top * CFrame.new(0, 2.6, 0)
		big[2].CFrame = top * CFrame.new(-1.25, 0, 0) * CFrame.Angles(0, 0, -0.8)
		big[3].CFrame = top * CFrame.new(1.25, 0, 0) * CFrame.Angles(0, 0, 0.8)
	end)
end

return Arrow
