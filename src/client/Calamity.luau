--!strict
-- What a disaster looks like, for players who are in it: stars that fall, whirlwinds
-- that hunt you, and a dark that only the lights keep out. The server decides who's hit.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local List = require(Shared:WaitForChild("Calamities"))
local Chrome = require(script.Parent.Chrome)
local Glow = require(script.Parent.Glow)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local rgb = Color3.fromRGB
local ROCK, DUST = rgb(74, 60, 62), rgb(206, 196, 178)
local WIND_PIECES = 34

local player = Players.LocalPlayer
local Calamity = {}
local folder: Folder
local winds: { [number]: { parts: { BasePart }, at: Vector3 } } = {}
local dim: ColorCorrectionEffect

local function part(): boolean
	return player:GetAttribute("Hearts") ~= nil
end

local function marker(at: Vector3, radius: number, color: Color3, seconds: number): BasePart
	local disc = Glow.solid("Mark", Vector3.new(0.12, radius * 2, radius * 2), color, folder, false);
	(disc :: Part).Shape = Enum.PartType.Cylinder
	disc.Anchored, disc.CanCollide, disc.CastShadow = true, false, false
	disc.Material = Enum.Material.Neon
	disc.Transparency = 0.72
	disc.CFrame = CFrame.new(at + Vector3.new(0, 0.14, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	local core = disc:Clone() -- fills up as time runs out
	core.Size = Vector3.new(0.16, 0.2, 0.2)
	core.Transparency = 0.5
	core.Parent = folder
	TweenService:Create(core, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = Vector3.new(0.16, radius * 2, radius * 2) }):Play()
	task.delay(seconds, function()
		disc:Destroy()
		core:Destroy()
	end)
	return disc
end

local function star(at: Vector3, color: Color3, thud: () -> ())
	marker(at, List.StarRadius, rgb(255, 84, 70), List.StarSeconds)
	local from = at + Vector3.new(46, 120, -30)
	local rock = Glow.solid("Star", Vector3.new(3.4, 3, 3.6), ROCK, folder, true)
	rock.Material = Enum.Material.Basalt
	rock.Anchored, rock.CanCollide = true, false
	local flame = Glow.solid("StarFlame", Vector3.new(2.6, 2.6, 9), color, folder, true)
	flame.Material = Enum.Material.Neon
	flame.Transparency, flame.Anchored, flame.CanCollide = 0.35, true, false
	local began = os.clock()
	task.spawn(function()
		while rock.Parent do
			local along = (os.clock() - began) / List.StarSeconds
			if along >= 1 then
				break
			end
			local now = from:Lerp(at, along ^ 1.6)
			rock.CFrame = CFrame.new(now) * CFrame.Angles(along * 9, along * 6, 0)
			flame.CFrame = CFrame.lookAt(now, from) * CFrame.new(0, 0, -4)
			task.wait()
		end
		rock:Destroy()
		flame:Destroy()
		Glow.blast(at + Vector3.new(0, 1, 0), color, 1.1)
		Glow.ripple(at + Vector3.new(0, 0.3, 0), color, List.StarRadius * 1.3, 0.6, nil, 0.45)
		thud()
	end)
end

local function lightCircle(at: Vector3, color: Color3)
	marker(at, List.LightRadius, rgb(255, 232, 170), List.LightSeconds)
	local pillar = Glow.solid("Refuge", Vector3.new(60, List.LightRadius * 1.7, List.LightRadius * 1.7), rgb(255, 232, 170), folder, false);
	(pillar :: Part).Shape = Enum.PartType.Cylinder
	pillar.Material = Enum.Material.Neon
	pillar.Transparency, pillar.Anchored, pillar.CanCollide, pillar.CastShadow = 0.88, true, false, false
	pillar.CFrame = CFrame.new(at + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	-- The dark rolls in from every side and stops at the light
	for i = 1, 14 do
		local angle = i / 14 * math.pi * 2
		local cloud = Glow.solid("Dark", Vector3.new(15, 9 + i % 3 * 3, 13), rgb(26, 20, 40), folder, true)
		cloud.Anchored, cloud.CanCollide, cloud.CastShadow = true, false, false
		cloud.Transparency = 1
		local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
		cloud.CFrame = CFrame.new(at + way * 70 + Vector3.new(0, 3, 0)) * CFrame.Angles(0, -angle, 0)
		local close = TweenInfo.new(List.LightSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		TweenService:Create(cloud, close, { CFrame = CFrame.new(at + way * (List.LightRadius + 7) + Vector3.new(0, 3, 0)) * CFrame.Angles(0, -angle, 0), Transparency = 0.25 }):Play()
		task.delay(List.LightSeconds + 0.3, function()
			TweenService:Create(cloud, TweenInfo.new(1.2), { Transparency = 1 }):Play()
			task.wait(1.3)
			cloud:Destroy()
		end)
	end
	task.delay(List.LightSeconds, function()
		Glow.ripple(at + Vector3.new(0, 1, 0), color, 26, 0.9, nil, 0.5)
		pillar:Destroy()
	end)
end

-- A whirlwind is a stack of torn bands and whatever it picked up on the way.
local function wind(i: number, now: number, elapsed: number)
	local goal = Workspace:GetAttribute("Wind" .. i) :: Vector3?
	local mine: { parts: { BasePart }, at: Vector3 }? = winds[i]
	if not goal or not part() or goal.Y < -300 then
		if mine then
			for _, piece in mine.parts do
				piece:Destroy()
			end
			winds[i] = nil
		end
		return
	end
	if not mine or (mine.at - goal).Magnitude > 60 then
		if not mine then
			local new = { parts = {} :: { BasePart }, at = goal }
			for n = 1, WIND_PIECES do
				local loose = n % 4 == 0
				local piece = Glow.solid("Gust", if loose then Vector3.new(0.7, 0.5, 0.9) else Vector3.new(3.4 + n * 0.22, 0.9, 0.3), if loose then ROCK else DUST:Lerp(rgb(170, 230, 220), n % 3 * 0.25), folder, false)
				piece.Material = if loose then Enum.Material.Wood else Enum.Material.SmoothPlastic
				piece.Transparency = if loose then 0 else 0.62
				piece.Anchored, piece.CanCollide, piece.CastShadow = true, false, false
				new.parts[n] = piece
			end
			winds[i] = new
		end
		winds[i].at = goal
	end
	local it = winds[i]
	it.at = it.at:Lerp(goal, math.min(1, elapsed * 8))
	for n, piece in it.parts do
		local high = (n - 1) / WIND_PIECES
		local out = 1.2 + high * high * 9 + (if n % 4 == 0 then 2 else 0)
		local angle = now * (7 - high * 3.5) + n * 2.4
		local sway = Vector3.new(math.sin(now * 1.3 + high * 4), 0, math.cos(now * 1.1 + high * 4)) * high * 3
		piece.CFrame = CFrame.new(it.at + sway + Vector3.new(math.cos(angle) * out, high * 27 - 3, math.sin(angle) * out)) * CFrame.Angles(0, -angle + math.pi / 2, 0.2)
	end
end

function Calamity.start(gui: Instance)
	folder = Instance.new("Folder")
	folder.Name = "Calamity"
	folder.Parent = Workspace
	dim = Instance.new("ColorCorrectionEffect")
	dim.Name = "StormLight"
	dim.Parent = Lighting
	local thud, gong, chime = Sounds.phonk("Thud", gui, 0.9), Sounds.phonk("Deep", gui, 0.8), Sounds.phonk("Bell", gui, 1.1)
	local nextThud = 0
	local function soft() -- four land at once: one sound is plenty
		if os.clock() > nextThud then
			nextThud = os.clock() + 0.4
			thud()
		end
	end

	local banner = Ui.frame("Calamity", UDim2.new(0.5, 0, 0, 92), UDim2.fromOffset(520, 104), Vector2.new(0.5, 0), gui)
	banner.BackgroundTransparency, banner.Visible = 1, false
	local setName = Chrome.line("Name", UDim2.fromOffset(0, 0), UDim2.fromOffset(520, 44), 34, banner)
	local how = Ui.label("How", UDim2.fromOffset(0, 42), UDim2.fromOffset(520, 26), 20, banner)
	how.TextStrokeTransparency = 0.3
	local hearts: { Frame } = {}
	for i = 1, List.Hearts do
		local heart = Ui.frame("Heart" .. i, UDim2.fromOffset(260 + (i - 2) * 40, 76), UDim2.fromOffset(26, 26), Vector2.new(0.5, 0), banner)
		heart.BackgroundTransparency = 1
		for n, spot in { { 8, 9 }, { 18, 9 }, { 13, 14 } } do
			local bit = Ui.frame("Bit" .. n, UDim2.fromOffset(spot[1], spot[2]), UDim2.fromOffset(if n == 3 then 14 else 12, if n == 3 then 14 else 12), Vector2.new(0.5, 0.5), heart)
			bit.BackgroundColor3, bit.BackgroundTransparency = Ui.Red, 0
			if n == 3 then
				bit.Rotation = 45
			else
				Ui.round(bit, 6)
			end
		end
		hearts[i] = heart
	end

	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Calamity") :: RemoteEvent
	remote.OnClientEvent:Connect(function(what: string, places: { Vector3 }?)
		local kind = List.find(Workspace:GetAttribute("Calamity") :: string?)
		local color = if kind then kind.color else Ui.White
		if what == "Stars" and places then
			for _, at in places do
				star(at, color, soft)
			end
		elseif what == "Light" and places then
			lightCircle(places[1], color)
		elseif what == "Hit" then
			gong()
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				Glow.sparks(root.Position, rgb(255, 110, 100), 18, 14)
			end
		elseif what == "Survived" then
			chime()
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				Glow.sparks(root.Position, rgb(150, 240, 170), 40, 24)
				Glow.ripple(root.Position - Vector3.new(0, 2.6, 0), rgb(150, 240, 170), 18, 1.2, nil, 0.4)
			end
		end
	end)

	local function sky()
		local kind = if part() then List.find(Workspace:GetAttribute("Calamity") :: string?) else nil
		local slow = TweenInfo.new(4, Enum.EasingStyle.Sine)
		TweenService:Create(dim, slow, {
			Brightness = if kind then -0.05 else 0,
			Saturation = if kind then -0.18 else 0,
			TintColor = if kind then Color3.new(1, 1, 1):Lerp(kind.color, 0.22) else Color3.new(1, 1, 1),
		}):Play()
		if kind then
			setName(kind.name)
			gong()
		end
	end
	Workspace:GetAttributeChangedSignal("Calamity"):Connect(sky)

	RunService.PreSimulation:Connect(function(elapsed)
		for i = 1, 3 do
			wind(i, os.clock(), elapsed)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			local kind = List.find(Workspace:GetAttribute("Calamity") :: string?)
			local have = player:GetAttribute("Hearts") :: number?
			local inside = player:GetAttribute("Arena") ~= nil or player:GetAttribute("World") ~= nil or player:GetAttribute("Trial") ~= nil or player:GetAttribute("Station") ~= nil
			local on = kind ~= nil and have ~= nil and have > 0 and not inside
			banner.Visible = on
			if on and kind then
				local now = Workspace:GetServerTimeNow()
				local wait = (Workspace:GetAttribute("CalamityAt") :: number? or 0) - now
				local left = (Workspace:GetAttribute("CalamityUntil") :: number? or 0) - now
				how.Text = if wait > 0 then `{kind.how}  ({math.ceil(wait)})` else `{kind.how}  {math.max(0, math.ceil(left))}s`
				for i, heart in hearts do
					heart.Visible = i <= have :: number
				end
			end
		end
	end)
end

return Calamity
