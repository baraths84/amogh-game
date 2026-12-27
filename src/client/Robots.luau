--!strict
-- Draws every robot: the lap robots, and the bots you fight.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Track = require(Shared:WaitForChild("Track"))
local Glow = require(script.Parent.Glow)

type Piece = { part: BasePart, offset: CFrame }
type Robot = { folder: Folder, pieces: { Piece }, scale: number }
type Fighter = { robot: Robot, position: Vector3, yaw: number, fill: Frame, tag: BillboardGui }

local ENEMY, ALLY, LAP = Color3.fromRGB(255, 70, 70), Color3.fromRGB(80, 200, 255), Color3.fromRGB(255, 190, 60)
local METAL, DARK = Color3.fromRGB(150, 155, 170), Color3.fromRGB(45, 48, 62)

local lapRobots: { Robot } = {}
local fighters: { [Instance]: Fighter } = {}

-- Standing height is 5.4 studs, and offsets are from 3 studs up.
local function build(color: Color3, scale: number): Robot
	local folder = Instance.new("Folder")
	folder.Name = "Robot"
	local pieces: { Piece } = {}
	local function add(x: number, y: number, z: number, sx: number, sy: number, sz: number, tint: Color3, neon: boolean?)
		local part = Glow.hidden("Piece", folder)
		part.Transparency = 0
		part.Material = if neon then Enum.Material.Neon else Enum.Material.Metal
		part.Color = tint
		part.Size = Vector3.new(sx, sy, sz) * scale
		table.insert(pieces, { part = part, offset = CFrame.new(x * scale, (y + 3) * scale - 3, z * scale) })
	end
	add(0, 0, 0, 2.2, 2, 1.4, METAL)
	add(0, 0.2, -0.72, 1, 1, 0.1, color, true)
	add(0, 1.7, 0, 1.7, 1.3, 1.5, DARK)
	add(0, 1.8, -0.78, 1.3, 0.4, 0.1, color, true)
	add(0, 2.6, 0, 0.2, 0.6, 0.2, color, true)
	add(-0.6, -2, 0, 0.8, 2, 0.9, DARK)
	add(0.6, -2, 0, 0.8, 2, 0.9, DARK)
	add(-1.45, 0.1, -0.5, 0.6, 0.7, 1.9, METAL)
	add(1.45, 0.1, -0.5, 0.6, 0.7, 1.9, METAL)
	folder.Parent = Workspace
	return { folder = folder, pieces = pieces, scale = scale }
end

local function place(robot: Robot, position: Vector3, yaw: number)
	local time = os.clock() * 9
	local at = CFrame.new(position) * CFrame.Angles(0, yaw, 0)
	for i, piece in robot.pieces do
		-- Pieces 6 and 7 are the legs
		local swing = if i == 6 then math.sin(time) * 0.5 elseif i == 7 then -math.sin(time) * 0.5 else 0
		piece.part.CFrame = at * piece.offset * CFrame.Angles(swing, 0, 0)
	end
end

-- A health bar that floats over something
local function healthBar(name: string, color: Color3, parent: Instance): (BillboardGui, Frame)
	local gui = Instance.new("BillboardGui")
	gui.Name = "HealthBar"
	gui.Size = UDim2.fromScale(5, 1.4)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 110
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 0.55)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.TextColor3 = color
	text.TextStrokeTransparency = 0.3
	text.Text = name
	text.Parent = gui
	local back = Instance.new("Frame")
	back.Position = UDim2.fromScale(0, 0.62)
	back.Size = UDim2.fromScale(1, 0.3)
	back.BackgroundColor3 = DARK
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Parent = back
	gui.Parent = parent
	return gui, fill
end

local function share(target: Instance): number
	local health = target:GetAttribute("Health") :: number? or 0
	local most = target:GetAttribute("MaxHealth") :: number? or 1
	return math.clamp(health / math.max(1, most), 0, 1)
end

local function updateLap()
	local time = Workspace:GetServerTimeNow()
	for i = 1, Config.Track.robots do
		local x, z, dx, dz = Track.robot(i, time)
		place(lapRobots[i], Vector3.new(x, 3.3, z), math.atan2(-dx, -dz))
	end
end

local function updateBot(folder: Instance, elapsed: number)
	local position = folder:GetAttribute("Position") :: Vector3?
	if not position then
		return
	end
	local view = fighters[folder]
	if not view then
		local rival = folder:GetAttribute("Team") ~= Players.LocalPlayer:GetAttribute("Team")
		local color = if rival then ENEMY else ALLY
		local robot = build(color, if folder:GetAttribute("Big") then 1.6 else 1)
		local tag, fill = healthBar(folder:GetAttribute("Name") :: string? or "Bot", color, robot.pieces[3].part)
		view = { robot = robot, position = position, yaw = 0, fill = fill, tag = tag }
		fighters[folder] = view
	end
	-- The server sends ten positions a second. Easing between them looks smooth.
	view.position = view.position:Lerp(position, math.min(1, elapsed * 10))
	local facing = folder:GetAttribute("Facing") :: Vector3?
	if facing then
		view.yaw = math.atan2(view.position.X - facing.X, view.position.Z - facing.Z)
	end
	place(view.robot, view.position, view.yaw)
	view.fill.Size = UDim2.fromScale(share(folder), 1)
end

-- Other players' health while they fight
type Bar = { gui: BillboardGui, fill: Frame, team: any }
local playerBars: { [Player]: Bar } = {}
local function updatePlayers()
	local me = Players.LocalPlayer
	for _, player in Players:GetPlayers() do
		local arena = player:GetAttribute("Arena")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local bar = playerBars[player]
		local team = me:GetAttribute("Team")
		if bar and (not arena or not root or bar.gui.Adornee ~= root or bar.team ~= team) then
			bar.gui:Destroy()
			playerBars[player] = nil
			bar = nil
		end
		if player ~= me and arena and root and root:IsA("BasePart") then
			if not bar then
				local color = if player:GetAttribute("Team") == team then ALLY else ENEMY
				local gui, fill = healthBar("", color, me:WaitForChild("PlayerGui"))
				gui.StudsOffset = Vector3.new(0, -3.6, 0)
				gui.Adornee = root
				local fresh: Bar = { gui = gui, fill = fill, team = team }
				playerBars[player] = fresh
				bar = fresh
			end;
			(bar :: Bar).fill.Size = UDim2.fromScale(share(player), 1)
		end
	end
end

local Robots = {}

function Robots.start()
	for i = 1, Config.Track.robots do
		lapRobots[i] = build(LAP, 1)
	end
	local botFolder = Workspace:WaitForChild("Bots")
	RunService.PreSimulation:Connect(function(elapsed)
		updateLap()
		for _, folder in botFolder:GetChildren() do
			updateBot(folder, elapsed)
		end
		for folder, view in fighters do
			if folder.Parent ~= botFolder then
				Glow.ripple(view.position, ENEMY, 5, 0.4)
				view.robot.folder:Destroy()
				fighters[folder] = nil
			end
		end
		updatePlayers()
	end)
end

return Robots
