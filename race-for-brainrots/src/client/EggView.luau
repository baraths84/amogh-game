--!strict
-- The mystery egg lands on the center of the carpet. Lucky blocks stay outside.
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
local Scene = require(script.Parent.Scene)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ask = Remotes:WaitForChild("Ask") :: RemoteEvent
local player = Players.LocalPlayer
local FALL, HIGH = 2.35, 130
local RAINBOW = Ui.Rainbow

local EggView = {}
EggView.where = nil :: Vector3? -- where the arrow points
EggView.busy = false -- while they look at what came out
EggView.changed = nil :: (() -> ())?
local egg: { rig: Rig.Rig, prompt: ProximityPrompt }? = nil

local openAll: TextButton? = nil
EggView.product = nil :: string?
function EggView.present(): boolean
	return egg ~= nil
end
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

function EggView.drop(plot: number, block: string?)
	local base = Plots.place(plot)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local side = if root and base:PointToObjectSpace(root.Position).X > 4 then -1 else 1
	local spot = base * (if block then CFrame.new(side * 6, 0.3, Plots.CollectZone.Z + 2) else CFrame.new(0, Plots.FloorTop + 0.16, 0))
	EggView.product = if block == "jingle" then "Jingle Egg" elseif block then "Lucky Block" else nil
	local look = if block == "jingle" then "jingleegg" elseif block then "block_" .. block else "firstegg"
	local rig = Rig.new(Looks.get(look), Workspace, if block then 1.3 else 1.45)
	rig.folder.Name = if block then "LuckyBlock" else "BigEgg"
	if not block then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 236, 130), 26, 1.4
		light.Parent = rig.spot
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Hatch"
	prompt.ActionText, prompt.ObjectText = if block then "Open" else "Hatch", EggView.product or "Mystery Egg"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = if block then 14 else 18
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
	local function request(all: boolean)
		if egg ~= mine or asked or not prompt.Enabled then return end
		local n = if State.now then #State.now.blocks else 0
		if all and n < 2 then return end
		asked = true
		Ask:FireServer(if block then "open" else "hatch",all,n)
		task.delay(3,function() asked = false end)
	end
	prompt.Triggered:Connect(function() request(false) end)
	if block then
		local button = Ui.button("OpenAll","OPEN ALL",UDim2.new(0.5,0,0.68,0),UDim2.fromOffset(244,54),Vector2.new(0.5,0.5),Ui.Orange,Hud.gui,24)
		button.Visible = false
		button.Activated:Connect(function() request(true) end)
		openAll = button
	end
	Sounds.play("Whoosh", 1, 0.6)
	local cracked = 0
	local time, landed = 0, false
	local duration = if block then 1.5 else FALL
	local lead = if block then 0 else 0.48
	local focus = spot.Position + Vector3.new(0, HIGH + rig.height * 0.43, 0)
	local loop: RBXScriptConnection
	loop = RunService.PreRender:Connect(function(dt)
		if egg ~= mine then
			loop:Disconnect()
			return
		end
		if block and openAll then
			local state = State.now
			local n = if state then #state.blocks else 0
			local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			openAll.Visible = not asked and n > 1 and prompt.Enabled and Hud.free() and body ~= nil and body:IsA("BasePart") and (body.Position - spot.Position).Magnitude < 15
			if openAll.Visible then Ui.say(openAll,`OPEN ALL ({n})`) end
		end
		time += dt
		local share = math.clamp((time - lead) / duration, 0, 1)
		local height = HIGH * (1 - share * share)
		if height <= 0 and not landed then
			landed = true
			Sounds.play("Land")
			prompt.Enabled = true
			EggView.where = spot.Position
			changed()
		end
		local since = time - lead - duration
		if landed and since < 0.7 then
			height = math.abs(math.sin(since / 0.7 * math.pi * 2)) * 3 * (1 - since / 0.7) -- two little hops
		end
		focus = spot.Position + Vector3.new(0, height + rig.height * 0.43, 0)
		local shake = if holding then math.sin(time * 42) * 0.13 elseif landed then math.max(0, math.sin(time * 2.2)) ^ 6 * math.sin(time * 26) * 0.12 else 0
		cracked = math.clamp(cracked + (if holding then dt / 0.7 else -dt * 2), 0, 1)
		local flap = if landed then math.sin(time * 3) * 0.16 + (if holding then math.sin(time * 30) * 0.2 else 0) else 0.7
		Rig.pose(rig, spot * CFrame.new(0, height, 0) * CFrame.Angles(if landed then 0 else time * 1.5, 0, shake), {
			armL = CFrame.Angles(0, 0, -flap), armR = CFrame.Angles(0, 0, flap),
			crack = CFrame.new(0, 0, (1 - cracked) * 0.9), -- pushed out while they hatch it
			comet = if landed then CFrame.new(0, -400, 0) else CFrame.new(0, math.sin(time * 30) * 0.4, 0),
		})
	end)
	do
		-- Use the very same position as the rig, including both little bounces.
		local camera = Workspace.CurrentCamera
		local previous = if camera then camera.CFrame else spot
		local view = if camera then camera.ViewportSize else Vector2.new(16, 9)
		local distance = math.clamp(0.75 * view.Y / math.max(1, view.X), 1, 1.8)
		Scene.play(function(elapsed)
			if egg ~= mine or player.Character ~= character then
				return nil
			end
			local progress = math.clamp((time - lead) / duration, 0, 1)
			local glide = progress * progress * (3 - 2 * progress)
			local offset = Vector3.new(12, -10, -33):Lerp(Vector3.new(6, 4, -19), glide)
			local eye = focus + base:VectorToWorldSpace(offset * distance)
			local target = CFrame.lookAt(eye, focus)
			local finish = (time - lead - duration - 0.75) / 0.55
			if finish >= 1 or elapsed > lead + duration + 2 then
				return nil
			end
			local t = math.max(0, finish)
			return target:Lerp(previous, t * t * (3 - 2 * t))
		end)
	end
end

function EggView.clear()
	if openAll then openAll:Destroy() openAll = nil end
	EggView.product = nil
	local old = egg
	if old then
		egg = nil
		EggView.where = nil
		Hud.offer(nil)
		Rig.remove(old.rig)
	end
end

-- The server says it has hatched
local function hatched(kindId: string, pays: number?)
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
	Hud.caption({
		{ words = if kind.limited then "LIMITED!" else string.upper(kind.rarity) .. "!", color = Ui.White, rainbow = true },
		{ words = kind.name, color = Ui.White }, { words = `${Economy.rate(pays or kind.income)}/s`, color = Ui.Money },
	})
	-- From the front, beside the player, so that they aren't in the way
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local base = Plots.place((State.now :: State.State).plot)
	local beside = if root and base:PointToObjectSpace(root.Position).X > base:PointToObjectSpace(at).X then -1 else 1
	local eye = at + base:VectorToWorldSpace(Vector3.new(beside * 9, 0, -15)) + Vector3.new(0, 6.5, 0)
	Scene.play(function(now)
		return if now > Config.Egg.Look - 0.1 then nil else CFrame.lookAt(eye, at + Vector3.new(0, 7.5, 0))
	end)
	local time = 0
	local loop: RBXScriptConnection
	loop = RunService.PreRender:Connect(function(dt)
		time += dt
		if time > Config.Egg.Look or player:GetAttribute("Racing") then
			loop:Disconnect()
			Rig.remove(rig)
			Hud.caption(nil)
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
	(Remotes:WaitForChild("Race") :: RemoteEvent).OnClientEvent:Connect(function(what: string, kind: any, pays: number?)
		if what == "hatched" then
			hatched(kind,pays)
		elseif what == "batchOpened" then
			if egg then burst(egg.rig.spot.Position+Vector3.new(0,3,0)) end
			EggView.clear()
			changed()
		end
	end)
end

return EggView
