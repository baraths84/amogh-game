--!strict
-- Don Voltino, who sells aura sparks. He walks around the safe zone, on every screen in his own
-- time, and stops for whoever comes close. Talk to him for a free one.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Auras = require(Shared:WaitForChild("Auras"))
local Looks = require(Shared:WaitForChild("Looks"))
local Hud = require(script.Parent.Hud)
local Panels = require(script.Parent.Panels)
local Rig = require(script.Parent.Rig)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local PACE = 7 -- studs a second
local STOPS = 15 -- studs from someone
local WAY = { Vector3.new(-62, 0, 52), Vector3.new(-54, 0, 84), Vector3.new(-22, 0, 104), Vector3.new(22, 0, 104), Vector3.new(54, 0, 84), Vector3.new(62, 0, 52), Vector3.new(24, 0, 46), Vector3.new(-24, 0, 46) }

local VoltView = {}
local visiting, saying = false, nil :: string?
VoltView.where = nil :: Vector3?

-- Does this player still have the free one waiting?
function VoltView.owes(state: State.State): boolean
	return not state.auras[Auras.First]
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
		Ask:FireServer("aura") -- the free one, if they don't have it yet
		Panels.show("Auras")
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
		if (camera.CFrame.Position - at).Magnitude > 260 then
			Rig.pose(rig, CFrame.new(at), {})
			return
		end
		if ahead.Magnitude > 0.5 then
			local wanted = math.atan2(-ahead.X, -ahead.Z)
			facing += math.atan2(math.sin(wanted - facing), math.cos(wanted - facing)) * math.min(1, dt * 7)
		end
		local pose: Rig.Pose
		if busy then -- he waves
			pose = Rig.idle(os.clock())
			pose.armR = CFrame.Angles(0, 0, 2.5 + math.sin(os.clock() * 7) * 0.35)
		else
			pose = Rig.run(phase, 0.55)
		end
		Rig.pose(rig, CFrame.new(at) * CFrame.Angles(0, facing, 0), pose)
	end)
end

return VoltView
