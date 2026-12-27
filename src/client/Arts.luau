--!strict
-- Teleport, slam and clone: their buttons, and how they look for everyone nearby.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Chrome = require(script.Parent.Chrome)
local Glow = require(script.Parent.Glow)
local Sounds = require(script.Parent.Sounds)

local VIEW_DISTANCE = 160
local DIVE_SPEED = 150
local SLOW_DOWN = 14 -- brake this close to the ground, so you don't go through it

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local slamRemote = remotes:WaitForChild("Slam") :: RemoteEvent
local cloneRemote = remotes:WaitForChild("Clone") :: RemoteEvent

local mapOnly = RaycastParams.new()
mapOnly.FilterType = Enum.RaycastFilterType.Include
mapOnly.FilterDescendantsInstances = { Workspace:WaitForChild("Map") }

local Arts = {}
local tell: (string) -> ()
local openMap: () -> ()
local deep: () -> ()
local thud: () -> ()

local function stat(name: string): number
	return player:GetAttribute(name) :: number? or 0
end

local function left(name: string): number
	return math.max(0, stat(name) - Workspace:GetServerTimeNow())
end

local function rootOf(who: Player): BasePart?
	local root = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function colorOf(who: Player): Color3
	return Stats.auraColor(who:GetAttribute("Aura") :: number? or 0, who:GetAttribute("Style") :: string? or "")
end

local function inView(at: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - at).Magnitude < VIEW_DISTANCE
end

local function state(word: string, readyAt: string, cooldown: number): Chrome.PowerState
	local wait = left(readyAt)
	if wait > 0 then
		return { word = word, seconds = wait, share = math.min(1, wait / cooldown) }
	end
	return { word = word }
end

function Arts.warpButton(): Chrome.PowerState
	return state("WARP", "WarpReadyAt", Config.WarpCooldown)
end

function Arts.slamButton(): Chrome.PowerState
	return { word = "SLAM" }
end

function Arts.cloneButton(): Chrome.PowerState
	local active = left("CloneUntil")
	if active > 0 then
		return { word = "CLONE", seconds = active, share = active / Config.CloneSeconds, active = true }
	end
	return state("CLONE", "CloneReadyAt", Config.CloneCooldown)
end

-- Why you can't use a power right now, or nil if you can
local function problem(aura: number, what: string, readyAt: string?): string?
	if stat("Aura") < aura then
		return `You need {Stats.format(aura)} aura {what}. You have {Stats.format(stat("Aura"))}`
	elseif player:GetAttribute("Station") then
		return "Finish your workout first"
	elseif readyAt and left(readyAt) > 0 then
		return `Still recharging. {math.ceil(left(readyAt))}s to go`
	end
	return nil
end

function Arts.warp()
	local why = problem(Config.WarpAura, "to teleport", "WarpReadyAt")
	if not why and player:GetAttribute("Arena") then
		why = "You can't teleport out of a fight"
	end
	if why then
		tell(why)
	else
		openMap()
	end
end

function Arts.slam()
	local why = problem(Config.SlamAura, "for the aura slam")
	local root = rootOf(player)
	if not root then
		return
	end
	if not why then
		local below = Workspace:Raycast(root.Position, Vector3.new(0, -200, 0), mapOnly)
		if not below then
			why = "Get over solid ground to slam"
		elseif root.Position.Y - below.Position.Y < Config.SlamHeight then
			why = "Get higher first. Double jump or fly, then slam"
		end
	end
	if why then
		tell(why)
	else
		slamRemote:FireServer()
	end
end

function Arts.clone()
	local why = problem(Config.CloneAura, "to make a clone", "CloneReadyAt")
	if not why and player:GetAttribute("Flying") then
		why = "Land first, then make a clone"
	end
	if why then
		tell(why)
	else
		cloneRemote:FireServer()
	end
end

-- A column of light, with rings running up it
local function column(at: Vector3, color: Color3)
	local floor = at - Vector3.new(0, 2.8, 0)
	for i = 0, 4 do
		task.delay(i * 0.07, function()
			Glow.ripple(floor + Vector3.new(0, i * 1.5, 0), color, 5.5 - i * 0.7, 0.6, nil, 0.45)
		end)
	end
	Glow.swell(at, color, 9, 0.55, 0.62)
	Glow.sparks(at, color, 26, 22)
	Glow.blast(at, color, 5)
end

local function onWarp(who: Player, from: Vector3, to: Vector3)
	local color = colorOf(who)
	for _, at in { from, to } do
		if inView(at) then
			column(at, color)
		end
	end
	if who == player then
		deep()
	end
end

-- A short, soft knock of the camera
local function shake(power: number)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	task.spawn(function()
		for i = 1, 8 do
			humanoid.CameraOffset = Vector3.new(0, (if i % 2 == 0 then 0.35 else -0.5) * power * (1 - i / 8), 0)
			task.wait(0.03)
		end
		humanoid.CameraOffset = Vector3.zero
	end)
end

-- Rocks thrown up by a slam. They arc, fall and shrink away.
local function rubble(at: Vector3, color: Color3, power: number)
	local rocks = {}
	local count = math.ceil(14 * power)
	for i = 1, count do
		local size = (0.5 + i % 4 * 0.28) * (0.5 + power / 2)
		local rock = Glow.solid("Rubble", Vector3.new(size, size * 0.8, size), Color3.fromRGB(84, 78, 96), Workspace, false)
		rock.Material = Enum.Material.Slate
		if i % 4 == 0 then
			rock.Material = Enum.Material.Neon
			rock.Color = color
		end
		local angle = i * math.pi * 2 / count + math.random() * 0.4
		table.insert(rocks, { part = rock, way = Vector3.new(math.cos(angle), 0, math.sin(angle)) * (9 + math.random() * 9) * power, up = (16 + math.random() * 14) * (0.4 + power * 0.6) })
	end
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.PreSimulation:Connect(function()
		local age = os.clock() - started
		for i, rock in rocks do
			if age > 1.1 then
				rock.part:Destroy()
			else
				local up = math.max(0, rock.up * age - 38 * age * age)
				rock.part.CFrame = CFrame.new(at + rock.way * math.min(age, 0.8) + Vector3.new(0, up, 0)) * CFrame.Angles(age * 7 + i, age * 5, i)
				rock.part.Transparency = math.clamp((age - 0.7) / 0.4, 0, 1)
			end
		end
		if age > 1.1 then
			connection:Disconnect()
		end
	end)
end

-- power is from 0 to 1. A longer fall makes a bigger one.
local function onSlam(who: Player, at: Vector3, power: number)
	if not inView(at) then
		return
	end
	local color = colorOf(who)
	local floor = at + Vector3.new(0, 0.2, 0)
	local wide = Config.SlamRadius * power
	Glow.ripple(floor, color, wide, 0.6, nil, 0.3)
	Glow.ripple(floor + Vector3.new(0, 0.15, 0), Color3.fromRGB(255, 236, 200), wide * 0.6, 0.45, nil, 0.4)
	Glow.swell(at, color, 16 * power, 0.5, 0.6)
	Glow.blast(at + Vector3.new(0, 1, 0), color, 9 * power)
	Glow.sparks(at + Vector3.new(0, 1, 0), color, math.ceil(40 * power), 44 * power)
	rubble(floor, color, power)
	-- Glowing cracks that cool down
	local cracks = Glow.hidden("Cracks", Workspace)
	cracks.CFrame = CFrame.new(floor)
	for i = 1, 9 do
		local angle, length = i * math.pi * 2 / 9 + math.random() * 0.3, wide * (0.45 + math.random() * 0.35)
		local bend = angle + (math.random() - 0.5) * 0.5
		local middle = Glow.attach(cracks, CFrame.new(math.cos(angle) * length * 0.5, 0, math.sin(angle) * length * 0.5))
		Glow.beam(Glow.attach(cracks, CFrame.new(0, 0, 0)), middle, color, 0.5, 0, cracks)
		Glow.beam(middle, Glow.attach(cracks, CFrame.new(math.cos(bend) * length, 0, math.sin(bend) * length)), color, 0.32, 0, cracks).Width1 = 0.02
	end
	task.spawn(function()
		task.wait(0.8)
		for faint = 0.2, 1, 0.1 do
			for _, item in cracks:GetChildren() do
				if item:IsA("Beam") then
					item.Transparency = NumberSequence.new(faint)
				end
			end
			task.wait(0.07)
		end
		cracks:Destroy()
	end)
	if who == player then
		thud()
		shake(power)
	end
end

-- A copy of someone, standing where they were
local function leaveClone(who: Player)
	local character, root = who.Character, rootOf(who)
	if not character or not root or not inView(root.Position) then
		return
	end
	local color = colorOf(who)
	column(root.Position, color)
	character.Archivable = true
	local copy = character:Clone()
	copy.Name = "AuraClone"
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
		elseif item:IsA("LuaSourceContainer") or item:IsA("Sound") then
			item:Destroy()
		elseif item:IsA("Humanoid") then
			item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			item.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			item.EvaluateStateMachine = false
		end
	end
	local shine = Instance.new("Highlight")
	shine.FillColor = color
	shine.FillTransparency = 0.6
	shine.OutlineColor = color:Lerp(Color3.new(1, 1, 1), 0.5)
	shine.DepthMode = Enum.HighlightDepthMode.Occluded
	shine.Parent = copy
	copy.Parent = Workspace
	local at = root.Position
	local base = Glow.hidden("CloneGlow", copy)
	base.Size = Vector3.new(3, 0.5, 3)
	base.CFrame = CFrame.new(at - Vector3.new(0, 2.6, 0))
	Glow.blaze(base, color, 0.35)
	task.delay(Config.CloneSeconds, function()
		copy:Destroy()
		if inView(at) then
			Glow.sparks(at, color, 30, 16)
			Glow.swell(at, color, 7, 0.4, 0.65)
		end
	end)
end

-- Diving: head first, with fire streaming behind
local flames: { [Player]: BasePart } = {}
local function updateDives()
	for _, who in Players:GetPlayers() do
		local root = rootOf(who)
		if not who:GetAttribute("Slamming") or not root or not inView(root.Position) then
			if flames[who] then
				flames[who]:Destroy()
				flames[who] = nil
			end
			continue
		end
		local flame = flames[who]
		if not flame then
			flame = Glow.hidden("DiveFlame", Workspace)
			flame.Size = Vector3.new(3.5, 1, 3.5)
			local color = colorOf(who)
			Glow.blaze(flame, color, 1)
			Glow.swell(root.Position, color, 8, 0.35, 0.6)
			Glow.shell(color, 6.5, 0.78, flame).Name = "Comet"
			flames[who] = flame
		end
		flame.CFrame = CFrame.new(root.Position)
		local comet = flame:FindFirstChild("Comet")
		if comet and comet:IsA("BasePart") then
			comet.CFrame = flame.CFrame
		end
		if who == player then
			local close = Workspace:Raycast(root.Position, Vector3.new(0, -SLOW_DOWN, 0), mapOnly)
			local going = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(going.X * 0.8, if close then -DIVE_SPEED * 0.45 else -DIVE_SPEED, going.Z * 0.8)
		end
	end
end

local function watch(who: Player)
	who:GetAttributeChangedSignal("CloneUntil"):Connect(function()
		leaveClone(who)
		if who == player then
			deep()
		end
	end)
end

-- notify shows a message at the top of the screen. map opens the island map.
function Arts.start(notify: (string) -> (), map: () -> ())
	tell, openMap = notify, map
	local gui = player:WaitForChild("PlayerGui")
	deep, thud = Sounds.phonk("Deep", gui), Sounds.phonk("Thud", gui);
	(remotes:WaitForChild("WarpFx") :: RemoteEvent).OnClientEvent:Connect(onWarp);
	(remotes:WaitForChild("SlamFx") :: RemoteEvent).OnClientEvent:Connect(onSlam)
	RunService.PreSimulation:Connect(updateDives)
	Players.PlayerAdded:Connect(watch)
	for _, who in Players:GetPlayers() do
		watch(who)
	end
	Players.PlayerRemoving:Connect(function(who)
		if flames[who] then
			flames[who]:Destroy()
			flames[who] = nil
		end
	end)
end

return Arts
