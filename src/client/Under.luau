--!strict
-- The Under, as you see it: the rift at the foot of the sword, the way it gets
-- dark and light on your feet down there, and the lanterns. Before your fifth
-- rebirth none of this exists on your screen.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local Chrome = require(script.Parent.Chrome)
local Deep = require(script.Parent.Deep)
local Descent = require(script.Parent.Descent)
local Sunset = require(script.Parent.Sunset)
local Glow = require(script.Parent.Glow)
local Guide = require(script.Parent.Guide)
local Kairo = require(script.Parent.Kairo)
local Speech = require(script.Parent.Speech)
local Panels = require(script.Parent.Panels)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)
local Waypoint = require(script.Parent.Waypoint)

local rgb = Color3.fromRGB
local TEAL, VIOLET, FLAME = rgb(126, 236, 214), rgb(160, 132, 230), rgb(255, 206, 140)
local REVEAL = {
	"So. Five times reborn. Sit down for a second.",
	"That big sword by my camp? It isn't a monument. It's a lid.",
	"There's another world under these islands. Everything that falls ends up there. So did I, once.",
	"I think you're ready. The way down is open now, at the foot of the sword.",
	"You'll feel lighter down there. Don't trust it. And don't drink the water.",
}

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("World") :: RemoteEvent
local map = Workspace:WaitForChild("Map")
local Under = {}
local button: TextButton
local home: TextButton
local near = "" -- "Enter" or "Leave", when you're beside a way through

local function rootOf(): BasePart?
	local character = player.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	return if part and part:IsA("BasePart") then part else nil
end

local function under(): boolean
	return player:GetAttribute("World") == "Under"
end

-- A dark pool that turns slowly, with light rising out of it
local function pool(at: Vector3)
	local folder = Instance.new("Folder")
	folder.Name = "Rift"
	folder.Parent = Workspace
	local middle = Glow.hidden("Middle", folder)
	middle.CFrame = CFrame.new(at)
	Glow.motes(middle, TEAL, 14)
	local rings: { { anchor: BasePart, turn: number } } = {}
	for i, radius in { 4.6, 3.4, 2.1 } do
		local ring = Glow.ring(radius, if i == 2 then VIOLET else TEAL, folder)
		table.insert(rings, { anchor = ring.anchor, turn = (if i % 2 == 0 then -1 else 1) * (0.3 + i * 0.25) })
	end
	local hole = Glow.solid("Hole", Vector3.new(0.12, 8.4, 8.4), rgb(14, 18, 40), folder, false)
	hole.Shape = Enum.PartType.Cylinder
	hole.Anchored, hole.CanCollide = true, false
	hole.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2)
	RunService.PreSimulation:Connect(function()
		local root = rootOf()
		if root and (root.Position - at).Magnitude < 160 then
			for i, ring in rings do
				ring.anchor.CFrame = CFrame.new(at + Vector3.new(0, i * 0.12, 0)) * CFrame.Angles(0, os.clock() * ring.turn, 0)
			end
		end
	end)
end

-- The light down there. Only this player's screen changes.
local NIGHT: { [string]: any } = {
	ClockTime = 0,
	Brightness = 1.2,
	ExposureCompensation = 0.3,
	Ambient = rgb(112, 84, 84),
	OutdoorAmbient = rgb(106, 78, 80),
	ColorShift_Top = rgb(90, 40, 26),
	ColorShift_Bottom = rgb(80, 26, 20),
}
local MIST: { [string]: any } = { Density = 0.42, Haze = 2.6, Glare = 0, Color = rgb(86, 34, 28), Decay = rgb(34, 12, 14), Offset = 0 }

local function weather(): (boolean) -> ()
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	local tint = Lighting:FindFirstChild("SunsetColor")
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	local clouds = terrain and terrain:FindFirstChildOfClass("Clouds")
	local day: { [Instance]: { [string]: any } } = {}
	local function remember(from: Instance?, look: { [string]: any })
		if from then
			day[from] = {}
			for key in look do
				day[from][key] = (from :: any)[key]
			end
		end
	end
	return function(dark: boolean)
		if dark then
			remember(Lighting, NIGHT)
			remember(air, MIST)
			Workspace.Gravity = Worlds.Under.gravity
		else
			Workspace.Gravity = Config.Gravity
		end
		for from, look in day do
			local new = if not dark then look elseif from == Lighting then NIGHT else MIST
			for key, value in new do
				(from :: any)[key] = value
			end
		end
		if tint and tint:IsA("ColorCorrectionEffect") then
			tint.Enabled = not dark
		end
		if clouds and clouds:IsA("Clouds") then
			clouds.Enabled = not dark
		end
		Sunset.under(dark, Deep.light())
	end
end

-- The lanterns burn, and the chests you've opened stay open
local function lanterns(): () -> ()
	local flames: { [number]: { part: BasePart, light: PointLight, cold: Color3 } } = {}
	local lids: { [number]: { part: BasePart, shut: CFrame } } = {}
	local before = ""
	local ring = Sounds.phonk("Win", player:WaitForChild("PlayerGui"))
	return function()
		local place = map:FindFirstChild("Under")
		if not place or not under() then
			return
		end
		local now = Workspace:GetAttribute("UnderLit") :: string? or ""
		local on = string.split(now, ",")
		for number, at in Worlds.Lanterns do
			local flame = flames[number]
			if not flame then
				local part = place:FindFirstChild("Lantern" .. number)
				if part and part:IsA("BasePart") then
					local light = Instance.new("PointLight")
					light.Color, light.Range, light.Brightness = FLAME, 46, 0
					light.Parent = part
					flame = { part = part, light = light, cold = part.Color }
					flames[number] = flame
				end
			end
			if flame then
				local burning = table.find(on, tostring(number)) ~= nil
				if burning ~= (flame.light.Brightness > 0) then
					flame.light.Brightness = if burning then 1.5 else 0
					flame.part.Color = if burning then FLAME else flame.cold
					flame.part.Material = if burning then Enum.Material.Neon else Enum.Material.SmoothPlastic
					if burning then
						Glow.ripple(at + Vector3.new(0, 7, 0), FLAME, 14, 1.2, nil, 0.4)
						Glow.sparks(at + Vector3.new(0, 7, 0), FLAME, 26, 16)
					end
				end
			end
		end
		if #now > #before then
			ring()
		end
		before = now
		for number in Worlds.Chests do
			local lid = lids[number]
			if not lid then
				local part = place:FindFirstChild("ChestLid" .. number)
				if part and part:IsA("BasePart") then
					lid = { part = part, shut = part.CFrame }
					lids[number] = lid
				end
			end
			if lid then
				local open = os.time() < Panels.count("UnderChests", tostring(number)) + Config.UnderChestSeconds
				lid.part.CFrame = if open then lid.shut * CFrame.new(0, 0.8, 1) * CFrame.Angles(1.1, 0, 0) else lid.shut
			end
		end
	end
end

-- What to do down there, at the top of the screen. nil anywhere else.
function Under.status(): string?
	if not under() then
		return nil
	end
	local now = Workspace:GetServerTimeNow()
	local awake = (Workspace:GetAttribute("HollowUntil") :: number? or 0) - now
	local rest = (Workspace:GetAttribute("UnderRestUntil") :: number? or 0) - now
	if awake > 0 then
		return string.format("%s IS AWAKE under the roots  %d:%02d", if Workspace:GetAttribute("LastFight") then "THE LAST ECHO" else "THE HOLLOW", awake // 60, awake % 60)
	elseif rest > 0 and Panels.stat("Deep") ~= 4 and Panels.stat("Deep") ~= 5 then
		return string.format("The lanterns can be lit again in %d:%02d", rest // 60, rest % 60)
	end
	local lit = Workspace:GetAttribute("UnderLit") :: string? or ""
	local count = if lit == "" then 0 else #string.split(lit, ",")
	return if count > 0 then `Light the four lanterns: {count}/{#Worlds.Lanterns}` else Deep.goal() or `Light the four lanterns: {count}/{#Worlds.Lanterns}`
end

-- Where the arrow should point: your goal down there, or the way down if you've
-- heard about it and never gone.
function Under.where(here: Vector3): Waypoint.Goal?
	if under() then
		local at = Deep.where(here)
		return if at then { at = at } else nil
	elseif Worlds.knows(Panels.stat("Top")) and Panels.stat("UnderSeen") == 0 then
		return { at = Worlds.Rift, way = "Rift" }
	end
	return nil
end

-- Runs a few times a second. True if its button is showing.
function Under.update(free: boolean): boolean
	local root = rootOf()
	near = ""
	if root and free and not Panels.isOpen() and Worlds.knows(Panels.stat("Top")) then
		if under() and (root.Position - Worlds.WayBack).Magnitude < 12 then
			near = "Leave"
		elseif not under() and (root.Position - Worlds.Rift).Magnitude < Worlds.RiftReach then
			near = "Enter"
		end
	end
	home.Visible = under() and near == "" and not Panels.isOpen()
	button.Visible = near ~= ""
	button.Text = if near == "Leave" then "BACK TO THE ISLANDS" else "GO UNDER"
	return near ~= ""
end

function Under.start(gui: Instance)
	button = Ui.button("GoUnder", UDim2.new(0.5, 0, 1, -112), UDim2.fromOffset(290, 48), Vector2.new(0.5, 1), Ui.Purple, gui)
	button.TextSize = 19
	button.Visible = false
	button.Activated:Connect(function()
		if near ~= "" then
			remote:FireServer(near)
		end
	end)

	-- The way out, from anywhere down there
	home = Ui.button("GoHome", UDim2.new(1, -14, 0.3, 0), UDim2.fromOffset(150, 40), Vector2.new(1, 0.5), Ui.Blue, gui)
	home.Text, home.TextSize, home.Visible = "MAIN WORLD", 17, false
	home.Activated:Connect(function()
		if under() then
			remote:FireServer("Home")
		end
	end)

	local shade = Ui.frame("UnderShade", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(3, 3), Vector2.new(0.5, 0.5), gui)
	shade.BackgroundColor3 = rgb(8, 10, 24)
	shade.BackgroundTransparency = 1
	shade.ZIndex = 30
	shade.Visible = false
	local title = Ui.frame("UnderTitle", UDim2.fromScale(0.5, 0.36), UDim2.fromOffset(760, 130), Vector2.new(0.5, 0.5), gui)
	title.BackgroundTransparency = 1
	title.Visible = false
	title.ZIndex = 31
	local setName = Chrome.line("Name", UDim2.fromOffset(0, 0), UDim2.fromOffset(760, 86), 68, title)
	setName(Worlds.Under.name)
	local about = Ui.label("About", UDim2.fromOffset(0, 92), UDim2.fromOffset(760, 28), 20, title)
	about.TextColor3 = TEAL
	about.TextStrokeTransparency = 0.2
	about.Text = "The half of the world that fell. You can't fly down here"

	Deep.start(gui)
	local change = weather()
	local gong = Sounds.phonk("Deep", player:WaitForChild("PlayerGui"))
	local dark = false
	player:GetAttributeChangedSignal("World"):Connect(function()
		if under() == dark then
			return
		end
		dark = under()
		gong()
		shade.Visible = true
		shade.BackgroundTransparency = 0
		change(dark)
		if dark and Panels.stat("UnderSeen") <= 1 then
			Descent.play(under)
			if not under() then
				return
			end
		end
		TweenService:Create(shade, TweenInfo.new(1.6), { BackgroundTransparency = 1 }):Play()
		title.Visible = dark
		task.delay(3.4, function()
			title.Visible = false
			shade.Visible = false
		end)
	end)

	local look = lanterns()
	task.spawn(function()
		while true do
			task.wait(0.4)
			look()
		end
	end)

	-- The reveal: once, on the fifth rebirth, and again next time if you still
	-- haven't been down there.
	local told = false
	local function check()
		if told or not player:GetAttribute("Loaded") or not Worlds.knows(Panels.stat("Top")) then
			return
		end
		told = true
		pool(Worlds.Rift)
		pool(Worlds.WayBack + Vector3.new(0, 0.1, 0))
		if Panels.stat("UnderSeen") > 0 then
			return
		end
		task.wait(6) -- the rebirth has its own moment first
		for _, line in REVEAL do
			while Guide.touring() or player:GetAttribute("Arena") ~= nil or player:GetAttribute("Station") ~= nil do
				task.wait(0.5)
			end
			if under() then
				return
			end
			Speech.wait(Kairo.say(line) + 0.4)
		end
	end
	for _, name in { "Loaded", "Top" } do
		player:GetAttributeChangedSignal(name):Connect(check)
	end
	task.spawn(check)
end

return Under
