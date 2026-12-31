--!strict
-- Don Voltino, who sells aura sparks. He walks around the safe zone, on every screen in his own
-- time, and stops for whoever comes close. Talk to him for a free one.
-- He always has a spark in his hand, as a glowing ball. When you get a new one he throws it to you:
-- it flies over, circles around you and goes into you, and only then your aura comes on.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Auras = require(Shared:WaitForChild("Auras"))
local Looks = require(Shared:WaitForChild("Looks"))
local AuraBall = require(script.Parent.AuraBall)
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local Rig = require(script.Parent.Rig)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local PACE = 7 -- studs a second
local STOPS = 15 -- studs from someone
local WINDUP, CIRCLES, INTO = 0.5, 0.75, 0.2 -- seconds: before he throws, around you, and into you
local ARM = 2.2 -- from his shoulder to his hand
local FARTHEST = 70 -- studs a ball flies. From farther away it starts closer
local WAY = { Vector3.new(-62, 0, 40), Vector3.new(-52, 0, 56), Vector3.new(-20, 0, 54), Vector3.new(20, 0, 54), Vector3.new(52, 0, 56), Vector3.new(62, 0, 40), Vector3.new(24, 0, 34), Vector3.new(-24, 0, 34) }

type Throw = { ball: AuraBall.Ball, time: number, flies: number, from: Vector3?, landed: () -> (), gone: boolean }

local VoltView = {}
local throw: Throw? = nil
local visiting, saying = false, nil :: string?
VoltView.where = nil :: Vector3?

-- Does this player still have the free one waiting?
function VoltView.owes(state: State.State): boolean
	return not state.auras[Auras.First]
end

-- The next one this player doesn't have yet
function VoltView.offers(state: State.State): Auras.Aura?
	for _, aura in Auras.List do
		if not state.auras[aura.id] then
			return aura
		end
	end
	return nil
end

local function land(one: Throw)
	if throw == one then
		throw = nil
	end
	AuraBall.remove(one.ball)
	one.landed()
end

-- He throws this one to the player. landed runs once, when it's in them, whatever happens.
function VoltView.toss(aura: Auras.Aura, landed: () -> ())
	if throw then
		land(throw)
	end
	throw = { ball = AuraBall.new(aura), time = 0, flies = 1, from = nil, landed = landed, gone = false }
end
function VoltView.tossing(): boolean
	return throw ~= nil
end

-- Comes running to the player, wherever he is. Done when he's there, or after a few seconds.
function VoltView.visit(on: boolean, words: string?)
	visiting, saying = on, words
	if VoltView.changed then
		VoltView.changed()
	end
end
VoltView.changed = nil :: (() -> ())?
VoltView.near = false

function VoltView.start()
	local rig = Rig.new(Looks.get("voltino"), Workspace, Looks.fit("voltino", 6.4, 8))
	rig.folder.Name = "Voltino"
	local gui = Instance.new("BillboardGui")
	gui.Name = "Voltino"
	gui.Size = UDim2.fromScale(11, 2.9)
	gui.StudsOffsetWorldSpace = Vector3.new(0, rig.height + 2.2, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 170
	local offer = Ui.text("Offer", "", UDim2.new(), UDim2.fromScale(1, 0.58), 40, gui, Ui.Yellow)
	local name = Ui.text("Name", "Don Voltino", UDim2.fromScale(0, 0.6), UDim2.fromScale(1, 0.4), 40, gui)
	offer.TextScaled, name.TextScaled = true, true
	gui.Parent = rig.spot
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Talk"
	prompt.ActionText, prompt.ObjectText = "Talk", "Don Voltino"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 13
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function()
		local state = State.now
		Ask:FireServer("aura") -- the free one, if they don't have it yet
		if not state or not VoltView.owes(state) then
			Panels.show("Auras")
		end
	end)
	prompt.PromptShown:Connect(function()
		Hud.offer(prompt, "HOLD TO\nTALK")
	end)
	prompt.PromptHidden:Connect(function()
		Hud.offer(nil)
	end)
	prompt.Parent = rig.spot
	local function sign()
		local state = State.now
		offer.Text = saying or (if state and VoltView.owes(state) then "FREE AURA!" else "AURA SPARKS")
	end
	VoltView.changed = sign
	State.watch(sign)

	local held: AuraBall.Ball? = nil -- the one in his hand
	local holds = ""
	local handAt = Vector3.zero
	local function hold(aura: Auras.Aura?)
		local id = if aura then aura.id else ""
		if id ~= holds then
			holds = id
			local old = held
			if old then
				AuraBall.remove(old)
				held = nil
			end
			if aura then
				local new = AuraBall.new(aura)
				new.sparks.Rate, new.light.Range = 4, 7
				held = new
			end
		end
	end

	-- Where a thrown ball is now
	local function fly(one: Throw, root: BasePart?, dt: number)
		one.time += dt
		if not root or Players.LocalPlayer:GetAttribute("Racing") then
			land(one)
			return
		end
		local chest = root.Position + Vector3.new(0, 0.4, 0)
		local time = one.time - WINDUP
		if time < 0 then -- it grows in his hand
			local far = handAt - chest
			local from = if far.Magnitude > FARTHEST then chest + far.Unit * FARTHEST else handAt
			AuraBall.put(one.ball, from, 0.75 + 0.75 * one.time / WINDUP, os.clock())
			return
		end
		if not one.from then
			one.from = one.ball.at
			one.flies = math.clamp((one.ball.at - chest).Magnitude / 32, 0.75, 1.5)
			one.ball.trail.Enabled = true
			Sounds.play("Whoosh", 1, 1.2)
		end
		local from = one.from :: Vector3
		local flat = from - chest
		local angle = if math.abs(flat.X) + math.abs(flat.Z) > 0.1 then math.atan2(flat.Z, flat.X) else 0
		local function around(share: number): Vector3 -- once and a half around them, closer and closer
			local turn = angle + share * math.pi * 3
			local wide = 3.6 - share * 1.4
			return chest + Vector3.new(math.cos(turn) * wide, math.sin(share * math.pi) * 1.6, math.sin(turn) * wide)
		end
		if time < one.flies then
			local share = time / one.flies
			local eased = share * share * (3 - 2 * share)
			AuraBall.put(one.ball, from:Lerp(around(0), eased) + Vector3.new(0, math.sin(share * math.pi) * (3 + one.flies * 3), 0), 1.5, os.clock())
		elseif time < one.flies + CIRCLES then
			local share = (time - one.flies) / CIRCLES
			AuraBall.put(one.ball, around(share), 1.5 - share * 0.4, os.clock())
		elseif time < one.flies + CIRCLES + INTO then
			local share = (time - one.flies - CIRCLES) / INTO
			AuraBall.put(one.ball, around(1):Lerp(chest, share), 1.1 - share * 0.8, os.clock())
		else
			land(one)
		end
	end

	local at, next, phase, facing = WAY[3], 4, 0, 0
	RunService.PreRender:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local gap = if root then Vector3.new(root.Position.X - at.X, 0, root.Position.Z - at.Z) else Vector3.new(999, 0, 0)
		if visiting and gap.Magnitude > 60 then -- not from the other side of the map
			at += gap.Unit * (gap.Magnitude - 60)
			gap = gap.Unit * 60
		end
		local busy = gap.Magnitude < (if visiting then 9 else STOPS)
		VoltView.near = busy
		prompt.Enabled = not visiting
		local ahead = if busy or visiting then gap else WAY[next] - at
		if not busy then
			local step = (if visiting then 30 else PACE) * math.min(dt, 0.1)
			if not visiting and ahead.Magnitude <= step + 0.5 then
				next = next % #WAY + 1
			else
				at += ahead.Unit * step
			end
			phase += dt * (if visiting then 14 else 6.5)
		end
		VoltView.where = at
		local state = State.now
		if (camera.CFrame.Position - at).Magnitude > 260 then
			Rig.pose(rig, CFrame.new(at), {})
			hold(nil)
			handAt = at + Vector3.new(0, rig.height, 0)
			if throw then
				fly(throw, root, math.min(dt, 0.1))
			end
			return
		end
		if ahead.Magnitude > 0.5 then
			local wanted = math.atan2(-ahead.X, -ahead.Z)
			facing += math.atan2(math.sin(wanted - facing), math.cos(wanted - facing)) * math.min(1, dt * 7)
		end
		local pose: Rig.Pose
		if busy then -- he waves
			pose = Rig.idle(os.clock())
			pose.armL = CFrame.Angles(0, 0, -2.5 - math.sin(os.clock() * 7) * 0.35)
		else
			pose = Rig.run(phase, 0.55)
		end
		-- The other hand is for the ball: held out to the side, up before he throws, and then forward
		local lift, wide = 0.7, 1.15
		local thrown = if throw then throw.time else -1
		if thrown >= 0 and thrown < WINDUP then
			local share = thrown / WINDUP
			lift, wide = 0.7 + 2.3 * share, 1.15 * (1 - share)
		elseif thrown >= WINDUP then
			lift, wide = math.max(1.2, 3 - (thrown - WINDUP) * 14), 0
		end
		local arm = CFrame.Angles(lift, 0, 0) * CFrame.Angles(0, 0, wide)
		pose.armR = arm
		local stand = CFrame.new(at) * CFrame.Angles(0, facing, 0)
		if throw or visiting or Rig.due(rig, at) then
			Rig.pose(rig, stand, pose)
		end
		handAt = (stand * CFrame.new(rig.joints.armR) * arm * CFrame.new(0, -ARM, 0)).Position + Vector3.new(0, 1.1, 0)
		-- None in it for a moment after a throw
		hold(if throw or not state then nil else VoltView.offers(state))
		if held then
			AuraBall.put(held, handAt, 0.75, os.clock())
		end
		if throw then
			fly(throw, root, math.min(dt, 0.1))
		end
	end)
end

return VoltView
