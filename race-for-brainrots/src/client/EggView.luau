--!strict
-- On the very first visit: a big glowing egg falls from the sky, right through the roof of your base.
-- You hatch it, and out comes a brainrot that nobody can get any other way. Lucky blocks fall the same way.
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
local RoofView = require(script.Parent.RoofView)
local Runner = require(script.Parent.Runner)
local Scene = require(script.Parent.Scene)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ask = Remotes:WaitForChild("Ask") :: RemoteEvent
local player = Players.LocalPlayer
local FALL, HIGH, ROOF = 1.5, 130, 14 -- seconds from the sky to the ground, how high that is, and the height of a roof
-- That egg takes longer: first the sky, then a tiny egg far up that gets bigger and bigger
local LONG, FAR, BEHIND, SKY = 3.2, 420, 190, 0.7
local RAINBOW = Ui.Rainbow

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

-- Only the scene on the screen, and nobody walks off. It always ends, whatever happens.
local movie = 0
local function watch(on: boolean)
	movie += 1
	Hud.movie(on)
	Runner.still = on
	if on then
		local mine = movie
		task.delay(LONG + 5, function()
			if movie == mine then
				watch(false)
			end
		end)
	end
end

-- The big egg comes through the roof and lands on the carpet. A lucky block lands in the front
-- corner of the COLLECT ZONE, on the side where they aren't standing, so they see it.
function EggView.drop(plot: number, block: string?)
	local base = Plots.place(plot)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local inside = not block and RoofView.has(plot)
	local side = if root and base:PointToObjectSpace(root.Position).X > 4 then -1 else 1
	local spot = base * (if inside then CFrame.new(RoofView.Hole + Vector3.new(0, Plots.FloorTop + 0.16, 0)) else CFrame.new(side * 6, 0.3, Plots.CollectZone.Z + 2))
	local rig = Rig.new(Looks.get(if block then "block_" .. block else "firstegg"), Workspace, if block then 1.3 else 1.45)
	rig.folder.Name = if block then "LuckyBlock" else "BigEgg"
	if not block then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 236, 130), 26, 1.4
		light.Parent = rig.spot
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Hatch"
	prompt.ActionText, prompt.ObjectText = if block then "Open" else "Hatch", if block then "Lucky Block" else "Mystery Egg"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = if inside then 18 else 14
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
	local fall, high = if inside then LONG else FALL, if inside then FAR else HIGH
	local wait = if inside then SKY else 0 -- seconds of just looking up
	-- How high it is, and how far behind the base: it comes in from far away
	local function where(time: number): (number, number)
		local share = math.clamp((time - wait) / fall, 0, 1)
		local up = high * (1 - share * share)
		return up, if inside then BEHIND * (up / high) ^ 1.3 else 0
	end
	if not inside then
		Sounds.play("Whoosh", 1, 0.6)
	end
	local cracked = 0
	local time, landed, crashed, whistled = 0, false, false, false
	if inside then -- from outside: up at the sky, down with the egg, and after the crash into the base
		watch(true)
		local out, eye = Vector3.new(-18 * select(2, Plots.court(plot)), 27, -66), Vector3.new(0, 6.5, -25)
		local hole, floor = RoofView.Hole + Vector3.new(0, 13.5, 0), RoofView.Hole + Vector3.new(0, 4.5, 0)
		local crash = wait + fall * math.sqrt(1 - ROOF / high)
		Scene.play(function(now)
			if egg ~= mine or now > crash + 2.6 then
				if egg == mine then
					watch(false)
				end
				return nil
			end
			local since = now - crash
			if since < 0 then
				local up, back = where(now)
				return base * CFrame.lookAt(out, RoofView.Hole + Vector3.new(0, math.max(up, 13.5), back))
			end
			local shake = math.max(0, 1 - since / 0.6) * 0.3 -- a soft one
			local share = math.clamp((since - 0.7) / 0.8, 0, 1)
			share = share * share * (3 - 2 * share)
			return base * CFrame.lookAt(out:Lerp(eye, share) + Vector3.new(math.sin(now * 47) * shake, math.sin(now * 39) * shake, 0), hole:Lerp(floor, share))
		end)
	end
	local loop: RBXScriptConnection
	loop = RunService.PreRender:Connect(function(dt)
		if egg ~= mine then
			loop:Disconnect()
			return
		end
		time += dt
		if inside and Runner.still and player:GetAttribute("Racing") then
			watch(false)
		end
		local height, back = where(time)
		if inside and not whistled and time > wait + fall * 0.45 then
			whistled = true
			Sounds.play("Whoosh", 1, 0.6)
		end
		if inside and not crashed and height < ROOF then
			crashed = true
			RoofView.smash(plot)
			Sounds.play("Bonk", 1, 0.6)
		end
		if height <= 0 and not landed then
			landed = true
			Sounds.play("Land")
			prompt.Enabled = true
			EggView.where = spot.Position
			changed()
		end
		local since = time - wait - fall
		if landed and since < 0.7 then
			height = math.abs(math.sin(since / 0.7 * math.pi * 2)) * 3 * (1 - since / 0.7) -- two little hops
		end
		local shake = if holding then math.sin(time * 42) * 0.13 elseif landed then math.max(0, math.sin(time * 2.2)) ^ 6 * math.sin(time * 26) * 0.12 else 0
		cracked = math.clamp(cracked + (if holding then dt / 0.7 else -dt * 2), 0, 1)
		local flap = if landed then math.sin(time * 3) * 0.16 + (if holding then math.sin(time * 30) * 0.2 else 0) else 0.7
		Rig.pose(rig, spot * CFrame.new(0, height, back) * CFrame.Angles(if landed then 0 else time * 1.5, 0, shake), {
			armL = CFrame.Angles(0, 0, -flap), armR = CFrame.Angles(0, 0, flap),
			crack = CFrame.new(0, 0, (1 - cracked) * 0.9), -- pushed out while they hatch it
			comet = if landed then CFrame.new(0, -400, 0) else CFrame.new(0, math.sin(time * 30) * 0.4, back * 0.004),
		})
	end)
end

function EggView.clear()
	local old = egg
	if old then
		egg = nil
		watch(false)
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
	Hud.caption({
		{ words = if kind.limited then "LIMITED!" else string.upper(kind.rarity) .. "!", color = Ui.White, rainbow = true },
		{ words = kind.name, color = Ui.White }, { words = `${Economy.rate(kind.income)}/s`, color = Ui.Money },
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
	(Remotes:WaitForChild("Race") :: RemoteEvent).OnClientEvent:Connect(function(what: string, kind: any)
		if what == "hatched" then
			hatched(kind)
		end
	end)
end

return EggView
