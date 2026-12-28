--!strict
-- After the very first race: a rainbow egg falls from the sky next to your base, you hatch
-- it, and out comes a brainrot that nobody can get any other way. Lucky blocks fall the same way.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Looks = require(Shared:WaitForChild("Looks"))
local Plots = require(Shared:WaitForChild("Plots"))
local Hud = require(script.Parent.Hud)
local Rig = require(script.Parent.Rig)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ask = Remotes:WaitForChild("Ask") :: RemoteEvent
local player = Players.LocalPlayer
local FALL = 1.5 -- seconds from the sky to the ground
local RAINBOW = { Color3.fromRGB(255, 84, 84), Color3.fromRGB(255, 160, 50), Color3.fromRGB(255, 224, 70), Color3.fromRGB(96, 214, 96), Color3.fromRGB(80, 170, 255), Color3.fromRGB(176, 100, 240) }

local EggView = {}
EggView.where = nil :: Vector3? -- where the arrow points
EggView.busy = false -- while they look at what came out
EggView.changed = nil :: (() -> ())?
local egg: { rig: Rig.Rig, prompt: ProximityPrompt }? = nil

local function changed()
	if EggView.changed then
		EggView.changed()
	end
end

-- Colored bits that fly out and fall down
local function burst(at: Vector3)
	local bits: { { part: Part, go: Vector3 } } = {}
	for i = 1, 30 do
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.Material = Enum.Material.SmoothPlastic
		part.Size = Vector3.new(0.8, 0.8, 0.8)
		part.Color = RAINBOW[i % #RAINBOW + 1]
		part.CFrame = CFrame.new(at)
		part.Parent = Workspace
		local turn = i * 2.4
		bits[i] = { part = part, go = Vector3.new(math.cos(turn) * (8 + i % 5 * 3), 22 + i % 7 * 4, math.sin(turn) * (8 + i % 5 * 3)) }
	end
	local time = 0
	local loop: RBXScriptConnection
	loop = RunService.PreRender:Connect(function(dt)
		time += dt
		for _, bit in bits do
			if time > 1.4 then
				bit.part:Destroy()
			else
				bit.part.CFrame = CFrame.new(at + bit.go * time - Vector3.new(0, 38 * time * time, 0)) * CFrame.Angles(time * 6, time * 5, 0)
			end
		end
		if time > 1.4 then
			loop:Disconnect()
		end
	end)
end

-- Lands in the front corner of the COLLECT ZONE, on the side where they aren't standing, so they see it
function EggView.drop(plot: number, block: string?)
	local base = Plots.place(plot)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local side = if root and base:PointToObjectSpace(root.Position).X > 4 then -1 else 1
	local spot = base * CFrame.new(side * 6, 0.3, Plots.CollectZone.Z + 2)
	local rig = Rig.new(Looks.get(if block then "block_" .. block else "rainbowegg"), Workspace, if block then 1.3 else 1.7)
	rig.folder.Name = if block then "LuckyBlock" else "RainbowEgg"
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Hatch"
	prompt.ActionText, prompt.ObjectText = if block then "Open" else "Hatch", if block then "Lucky Block" else "Rainbow Egg"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = rig.spot
	local mine = { rig = rig, prompt = prompt }
	egg = mine
	local holding, asked = false, false
	prompt.PromptShown:Connect(function()
		Hud.offer(prompt, if block then "HOLD TO\nOPEN" else "HOLD TO\nHATCH")
	end)
	prompt.PromptHidden:Connect(function()
		Hud.offer(nil)
	end)
	prompt.PromptButtonHoldBegan:Connect(function()
		holding = true
	end)
	prompt.PromptButtonHoldEnded:Connect(function()
		holding = false
	end)
	prompt.Triggered:Connect(function()
		if not asked then
			asked = true
			Ask:FireServer(if block then "open" else "hatch")
			task.delay(3, function()
				asked = false -- the message may have been lost
			end)
		end
	end)
	Sounds.play("Whoosh", 1, 0.6)
	local time, landed = 0, false
	local loop: RBXScriptConnection
	loop = RunService.PreRender:Connect(function(dt)
		if egg ~= mine then
			loop:Disconnect()
			return
		end
		time += dt
		local share = math.min(1, time / FALL)
		local height = 130 * (1 - share * share)
		if share == 1 and not landed then
			landed = true
			Sounds.play("Land")
			prompt.Enabled = true
			EggView.where = spot.Position
			changed()
		end
		local since = time - FALL
		if landed and since < 0.7 then
			height = math.abs(math.sin(since / 0.7 * math.pi * 2)) * 3 * (1 - since / 0.7) -- two little hops
		end
		local shake = if holding then math.sin(time * 42) * 0.13 elseif landed then math.max(0, math.sin(time * 2.2)) ^ 6 * math.sin(time * 26) * 0.12 else 0
		Rig.pose(rig, spot * CFrame.new(0, height, 0) * CFrame.Angles(if landed then 0 else time * 1.5, 0, shake), {})
	end)
end

function EggView.clear()
	local old = egg
	if old then
		egg = nil
		EggView.where = nil
		Hud.offer(nil)
		Rig.remove(old.rig)
	end
end

-- The server says it has hatched
local function hatched(kindId: string)
	local at = if egg then egg.rig.spot.Position else nil
	EggView.busy = true
	EggView.clear()
	changed()
	if not at then
		EggView.busy = false
		return
	end
	local kind = Brainrots.ById[kindId]
	burst(at + Vector3.new(0, 4, 0))
	Sounds.play("Win")
	Hud.quiet(true)
	local rig = Rig.new(Looks.get(kindId), Workspace, Looks.fit(kindId, 7, 9))
	rig.folder.Name = "Hatched"
	local gui = Instance.new("BillboardGui")
	gui.Name = "Words"
	gui.Size = UDim2.fromScale(17, 5.4)
	gui.StudsOffsetWorldSpace = Vector3.new(0, rig.height + 3.6, 0)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	local function line(name: string, words: string, y: number, tall: number, color: Color3): TextLabel
		local label = Ui.text(name, words, UDim2.fromScale(0, y), UDim2.fromScale(1, tall), 50, gui, color)
		label.TextScaled = true
		return label
	end
	local limited = line("Limited", if kind.limited then "LIMITED!" else string.upper(kind.rarity) .. "!", 0, 0.42, Ui.White)
	local colors = Instance.new("UIGradient")
	local keys = {}
	for i, color in RAINBOW do
		keys[i] = ColorSequenceKeypoint.new((i - 1) / (#RAINBOW - 1), color)
	end
	colors.Color = ColorSequence.new(keys)
	colors.Parent = limited
	line("Name", kind.name, 0.43, 0.29, Ui.White)
	line("Income", `${Economy.rate(kind.income)}/s`, 0.72, 0.28, Ui.Money)
	gui.Parent = rig.spot
	local time = 0
	local loop: RBXScriptConnection
	loop = RunService.PreRender:Connect(function(dt)
		time += dt
		if time > Config.Egg.Look or player:GetAttribute("Racing") then
			loop:Disconnect()
			Rig.remove(rig)
			Hud.quiet(false)
			EggView.busy = false
			changed()
			return
		end
		local camera = Workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else at - Vector3.zAxis
		local jump = math.abs(math.sin(time * 4)) * 1.2 * math.max(0, 1 - time / 3)
		local from = at + Vector3.new(0, jump, 0)
		Rig.pose(rig, CFrame.lookAt(from, Vector3.new(eye.X, from.Y, eye.Z)) * CFrame.Angles(0, math.sin(time * 2) * 0.3, 0), Rig.idle(time))
	end)
end

function EggView.start()
	(Remotes:WaitForChild("Race") :: RemoteEvent).OnClientEvent:Connect(function(what: string, kind: any)
		if what == "hatched" then
			hatched(kind)
		end
	end)
end

return EggView
