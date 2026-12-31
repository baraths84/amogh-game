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
local big: { { part: BasePart, at: CFrame } } = {}
local chevrons: { any } = {}
local sign: TextLabel
local gui: BillboardGui

local function bar(size: Vector3, class: string?): BasePart
	local part = Instance.new((class or "Part") :: any) :: BasePart
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Material = Enum.Material.Neon
	part.Color = COLOR
	part.Size = size
	part.Parent = folder
	return part
end

-- The big arrow: white, a thick black edge with round corners, and a blue rim at the tip. Its
-- point is at 0, 0, 0, it looks toward -Z, and it's 6 studs tall.
function Arrow.shape(parent: Instance): { { part: BasePart, at: CFrame } }
	local all = {}
	local CORNERS = { { 0, 0.5 }, { 2.3, 3.6 }, { 1.15, 3.6 }, { 1.15, 5.5 }, { -1.15, 5.5 }, { -1.15, 3.6 }, { -2.3, 3.6 } }
	local function layer(color: Color3, round: number, up: number, back: number)
		local function put(class: string, size: Vector3, at: CFrame): BasePart
			local part = bar(size, class)
			part.Material, part.Color = Enum.Material.SmoothPlastic, color
			part.Parent = parent
			table.insert(all, { part = part, at = CFrame.new(0, up, back) * at })
			return part
		end
		for _, s in { -1, 1 } do -- the inside: two wedges standing on their heads, and the stem
			put("WedgePart", Vector3.new(0.3, 3.1, 2.3), CFrame.new(s * 1.15, 2.05, 0) * CFrame.Angles(0, s * math.pi / 2, 0) * CFrame.Angles(math.pi, 0, 0))
		end
		put("Part", Vector3.new(2.3, 2, 0.3), CFrame.new(0, 4.5, 0))
		for i, one in CORNERS do -- the edge
			local after = CORNERS[i % #CORNERS + 1]
			local from, to = Vector3.new(one[1], one[2], 0), Vector3.new(after[1], after[2], 0)
			local way = to - from
			put("Part", Vector3.new(way.Magnitude, round * 2, 0.3), CFrame.new((from + to) / 2) * CFrame.Angles(0, 0, math.atan2(way.Y, way.X)))
			local dot = put("Part", Vector3.new(0.3, round * 2, round * 2), CFrame.new(from) * CFrame.Angles(0, math.pi / 2, 0));
			(dot :: Part).Shape = Enum.PartType.Cylinder
		end
	end
	layer(Color3.fromRGB(27, 27, 29), 0.62, 0.1, 0)
	layer(Color3.fromRGB(128, 186, 219), 0.24, 0, -0.35)
	layer(Color3.new(1, 1, 1), 0.24, 0.42, -0.7)
	return all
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
	if marks[1][1].Color ~= color then
		for _, mark in marks do
			mark[1].Color, mark[2].Color = color, color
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
	big = Arrow.shape(folder)
	gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(26, 3.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 7.6, 0)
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
	gui.Parent = big[1].part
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
			local clear = if seen then 0.1 else 1
			if pair[1].Transparency ~= clear then
				pair[1].Transparency, pair[2].Transparency = clear, clear
			end
			if not seen then -- past the end of the trail
				continue
			end
			local at = way * CFrame.new(0, 0, -along)
			for s, part in pair do
				local side = if s == 1 then -1 else 1
				part.CFrame = at * CFrame.new(side * 0.48, 0, 0) * CFrame.Angles(0, side * -0.7, 0)
			end
		end
		local tip = Vector3.new(to.X, to.Y + 6.5 + math.sin(time * 4) * 0.8, to.Z)
		local camera = Workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else from
		local size = Vector3.new(eye.X - tip.X, 0, eye.Z - tip.Z)
		local facing = if size.Magnitude > 0.5 then CFrame.lookAt(tip, tip + size) else CFrame.new(tip)
		local near = far < 17 -- they see it themselves by now
		gui.Enabled = not near
		for _, one in big do
			one.part.CFrame = facing * one.at
			one.part.Transparency = if near then 1 else 0
		end
	end)
end

return Arrow
