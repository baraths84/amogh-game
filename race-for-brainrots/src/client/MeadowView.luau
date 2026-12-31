--!strict
-- Shows the brainrots that wait on the first grass while you're not in a race. See Meadow.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Looks = require(Shared:WaitForChild("Looks"))
local Meadow = require(Shared:WaitForChild("Meadow"))
local Displays = require(script.Parent.Displays)
local Rig = require(script.Parent.Rig)
local Acts = require(script.Parent.Acts)
local State = require(script.Parent.State)

local MeadowView = {}
local SEEN = 170 -- studs from the way out. Farther back in the safe zone nobody looks at them.
local player = Players.LocalPlayer

function MeadowView.start()
	local folder = Instance.new("Folder")
	folder.Name = "Meadow"
	folder.Parent = Workspace
	local rigs: { { rig: Rig.Rig, kind: string, at: CFrame } } = {}
	local shown,used = -1,-1

	local function clear()
		for _, one in rigs do
			Rig.remove(one.rig)
		end
		table.clear(rigs)
		shown = -1
	end

	RunService.Heartbeat:Connect(function()
		local state = State.now
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not state or not root or player:GetAttribute("Racing") or root.Position.Z > SEEN then
			if shown >= 0 then
				clear()
			end
			return
		end
		if shown ~= state.races or used ~= state.instantUsed then
			used = state.instantUsed
			clear()
			shown = state.races
		end
		if #rigs < Meadow.Count then -- one a frame, so nothing stutters
			local spot = Meadow.list(player.UserId, state.races)[#rigs + 1]
			local kind = Brainrots.ById[spot.kind]
			local order = Brainrots.RarityById[kind.rarity].order
			local shell = Looks.eggKey(spot.kind)
			local rig = Rig.new(Looks.get(shell), folder, Looks.fit(shell, 6.6 + order * 0.9, 11))
			Rig.ground(rig, CFrame.new(spot.x, 0.12, -spot.d), rig.height * 0.8)
			Displays.trackTag(rig,kind.rarity,0)
			table.insert(rigs, { rig = rig, kind = spot.kind, at = CFrame.new(spot.x, 0, -spot.d) })
		end
		local time = os.clock()
		for i, one in rigs do
			if Rig.due(one.rig, one.at.Position) then
				Rig.pose(one.rig, one.at * CFrame.Angles(0, math.pi + math.sin(time + i) * 0.5, 0), Rig.idle(time + i * 1.7))
			end
		end
	end)
end

return MeadowView
