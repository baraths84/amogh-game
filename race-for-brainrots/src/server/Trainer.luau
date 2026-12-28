--!strict
-- The huss trainer: a basketball court in front of every base. It's locked until its owner
-- buys it with game money. Standing on your own court trains your huss, also while you do
-- nothing, so it lasts longer and you get more of them per race.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Plots = require(Shared:WaitForChild("Plots"))
local Sessions = require(script.Parent.Sessions)

local Trainer = {}
local folder: Folder
local courts: { [Player]: { model: Model, level: number } } = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local WHITE, BLACK, STEEL = rgb(255, 255, 255), rgb(26, 28, 36), rgb(138, 146, 166)
-- The floor inside the lines, for a locked court and then for every level
local COLORS = {
	rgb(150, 158, 176), rgb(88, 200, 110), rgb(64, 150, 246), rgb(154, 88, 240), rgb(236, 84, 180), rgb(240, 72, 72),
	rgb(255, 146, 44), rgb(255, 205, 56), rgb(60, 226, 226), rgb(255, 120, 220), rgb(90, 255, 150),
}

-- The sign is at the end by the race and faces the base, and the hoop is on the outside
local function build(session: Sessions.Session): Model
	local level = session.data.trainer
	local frame, side = Plots.court(session.plot)
	local model = Instance.new("Model")
	model.Name = `Court{session.plot}`
	model:SetAttribute("Owner", session.player.UserId)
	model:SetAttribute("Level", level)
	local function part(name: string, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, solid: boolean?, glow: boolean?): Part
		local new = Instance.new("Part")
		new.Name = name
		new.Anchored, new.CanCollide, new.CanTouch, new.CastShadow = true, solid == true, false, false
		new.Size = Vector3.new(w, h, d)
		new.CFrame = frame * CFrame.new(x * side, y, z)
		new.Color = color
		new.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		new.TopSurface, new.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		new.Parent = model
		return new
	end
	local color = COLORS[level + 1]
	for i = 0, 2 do -- the grey tiles
		for k = 0, 2 do
			part("Tile", i * 6 - 6, 0.2, k * 6 - 6, 6, 0.4, 6, if (i + k) % 2 == 0 then rgb(206, 209, 218) else rgb(188, 192, 204), true)
		end
	end
	part("Paint", 4, 0.42, 0, 9, 0.1, 9, color)
	for _, s in { -1, 1 } do
		part("Line", 4, 0.45, s * 4.5, 9, 0.12, 0.4, WHITE)
		part("Line", 0, 0.41, s * 8.6, 17.6, 0.12, 0.4, WHITE)
		part("Line", s * 8.6, 0.41, 0, 0.4, 0.12, 17.6, WHITE)
	end
	part("Line", -0.5, 0.45, 0, 0.4, 0.12, 9, WHITE)
	-- The hoop: grey board, red lines
	local bright = level >= 4 -- from level 4 on it glows
	local red = if level >= 1 then color:Lerp(rgb(240, 60, 50), 0.35) else rgb(236, 74, 60)
	part("Pole", 10, 7, 0, 0.9, 14, 0.9, STEEL, true)
	part("Arm", 9, 12.4, 0, 2.6, 0.7, 0.7, STEEL)
	part("Backboard", 7.7, 13.4, 0, 0.5, 6, 8.6, rgb(222, 228, 238))
	for _, s in { -1, 1 } do
		part("Red", 7.4, 13.4, s * 4.1, 0.3, 6, 0.5, red, false, bright)
		part("Red", 7.4, 13.4 + s * 2.8, 0, 0.3, 0.5, 8.6, red, false, bright)
		part("Red", 7.4, 12.9, s * 1.4, 0.3, 2.4, 0.35, red, false, bright)
		part("Red", 7.4, 12.9 + s * 1.1, 0, 0.3, 0.35, 3, red, false, bright)
	end
	for i = 0, 9 do -- the ring and its net
		local a = i * math.pi / 5
		local x, z = Plots.Hoop.X + math.cos(a) * 1.35, math.sin(a) * 1.35
		local ring = part("Ring", x, Plots.Hoop.Y, z, 0.3, 0.3, 0.95, rgb(255, 110, 40), false, bright)
		ring.CFrame *= CFrame.Angles(0, -a * side, 0)
		local net = part("Net", Plots.Hoop.X + math.cos(a) * 1.05, Plots.Hoop.Y - 1.1, math.sin(a) * 1.05, 0.12, 2, 0.12, WHITE)
		net.Transparency = 0.2
	end
	-- The screen to buy it at, on a stand in a ring
	local z = -13
	local round = part("SignRing", 0, 0.1, z, 9, 0.16, 9, rgb(196, 200, 212))
	round.Shape, round.Size = Enum.PartType.Cylinder, Vector3.new(0.16, 9, 9)
	round.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	part("Stand", 0, 1.4, z, 2.4, 2.8, 1, BLACK, true)
	part("Rim", 0, 6, z - 0.2, 13, 7.4, 0.8, rgb(14, 16, 22), true)
	for i = 0, 4 do -- black checks
		for k = 0, 2 do
			part("Check", i * 2.5 - 5, 3.75 + k * 2.25, z + 0.25, 2.5, 2.25, 0.3, if (i + k) % 2 == 0 then rgb(35, 38, 47) else BLACK)
		end
	end
	local screen = part("Screen", 0, 6, z + 0.45, 12.5, 6.8, 0.1, BLACK)
	screen.Transparency = 0.99
	if level == 0 then
		part("Lock", 0, 4.2, 2, 4, 3.4, 1.2, rgb(255, 201, 48))
		part("Lock", 0, 4.3, 2.65, 0.8, 1.2, 0.2, BLACK)
		for _, s in { -1, 1 } do
			part("Lock", s * 1.2, 6.8, 2, 0.7, 2.4, 0.7, STEEL)
		end
		part("Lock", 0, 8.1, 2, 3.1, 0.7, 0.7, STEEL)
		for _, one in { { 0.8, 0, BLACK }, { 0, 0.3, WHITE }, { 0, -0.3, WHITE } } :: { any } do -- a white arrow over the screen, with a black edge
			local grow, front, paint = one[1], one[2], one[3]
			part("Arrow", 0, 17.4 + grow * 0.3, z + front, 3.2 + grow * 2, 4 + grow, 1, paint)
			local wide, tall = 3.8 + grow * 1.7, 4.2 + grow * 1.6
			for _, s in { -1, 1 } do
				local wedge = Instance.new("WedgePart")
				wedge.Name = "Arrow"
				wedge.Anchored, wedge.CanCollide, wedge.CanTouch, wedge.CastShadow = true, false, false, false
				wedge.Size = Vector3.new(1, tall, wide)
				wedge.Color, wedge.Material = paint, Enum.Material.SmoothPlastic
				wedge.CFrame = frame * CFrame.new(s * wide / 2, 15.5 - tall / 2 + grow * 0.5, z + front) * CFrame.Angles(math.pi, s * -math.pi / 2, 0)
				wedge.Parent = model
			end
		end
	end
	local zone = part("Zone", 0, 5, 0, 18, 10, 18, WHITE)
	zone.Transparency = 1
	zone.CanQuery = false
	model.Parent = folder
	return model
end

local function show(session: Sessions.Session)
	local old = courts[session.player]
	if old and old.level == session.data.trainer then
		return
	end
	if old then
		old.model:Destroy()
	end
	courts[session.player] = { model = build(session), level = session.data.trainer }
end

function Trainer.buy(session: Sessions.Session)
	local data = session.data
	local price = Economy.trainerPrice(data.trainer)
	if session.race or not price then
		return
	end
	if not Sessions.pay(session, price) then
		Sessions.note(session.player, `You need ${Economy.short(price - data.money)} more`, "bad")
		return
	end
	data.trainer += 1
	session.dirty = true
	show(session)
	Sessions.note(session.player, if data.trainer == 1 then "The court is yours! Stand on it to train your huss." else `Court level {data.trainer}! It trains faster.`, "good")
end

-- One moment on the court
function Trainer.train(session: Sessions.Session, seconds: number)
	local data = session.data
	local needs = Economy.training(data.huss)
	if data.trainer < 1 or not needs then
		return
	end
	data.hussTrained += seconds * Config.Trainer.faster ^ (data.trainer - 1)
	if data.hussTrained >= needs then
		local _, before = Economy.huss(data.huss)
		data.hussTrained = 0
		data.huss += 1
		session.dirty = true
		local long, many = Economy.huss(data.huss)
		Sessions.note(session.player, if many > before then `Your huss is level {data.huss}: now {many} husses per race!` else `Your huss is level {data.huss}: it lasts {string.format("%.1f", long)} seconds!`, "good")
	end
end

function Trainer.start()
	folder = Instance.new("Folder")
	folder.Name = "Courts"
	folder.Parent = Workspace
	task.spawn(function()
		while true do
			local gone = task.wait(0.25)
			for player, court in courts do
				if not Sessions.all[player] then -- they left
					court.model:Destroy()
					courts[player] = nil
				end
			end
			for player, session in Sessions.all do
				show(session)
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local on = false
				if root and not session.race and session.data.trainer > 0 then
					local gap = (Plots.court(session.plot)):PointToObjectSpace(root.Position)
					on = math.abs(gap.X) < 9 and math.abs(gap.Z) < 9 and gap.Y > 0 and gap.Y < 14
				end
				if on then
					Trainer.train(session, math.min(gone, 1))
				end
				-- The screens draw the bar and the ball from this
				player:SetAttribute("Trained", if on then session.data.hussTrained else nil)
			end
		end
	end)
end

return Trainer
