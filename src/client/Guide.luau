--!strict
-- The tutorial. It shows one goal at a time, with a glowing line leading there,
-- and works out what you've done from your stats, so nothing extra is saved.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Glow = require(script.Parent.Glow)

type Step = { text: string, stat: string, need: number, zone: string? }

local STEPS: { Step } = {
	{ text = "Follow the line to the gym. Tap when the gold outline meets the button!", stat = "Strength", need = 40, zone = "Strength" },
	{ text = "Now run a lap and dodge the robots to build a combo", stat = "Stamina", need = 40, zone = "Stamina" },
	{ text = "Stand still to meditate and earn aura. The plaza gives 2x", stat = "Aura", need = 30, zone = "Aura" },
	{ text = "Go to Bot Battle and blast a robot with your aura", stat = "Knockouts", need = 1, zone = "Brawl" },
	{ text = "Press BATTLE and win a match for cash", stat = "Matches", need = 1, zone = nil },
}

local player = Players.LocalPlayer
local Guide = {}
local line: { folder: Folder, from: Attachment, to: Attachment }? = nil
local finished = false

local function hideLine()
	if line then
		line.folder:Destroy()
		line = nil
	end
end

local function nearest(zoneName: string, here: Vector3): Vector3?
	local best: Vector3? = nil
	for _, zone in Workspace:WaitForChild("Map"):WaitForChild("Zones"):GetChildren() do
		if zone.Name == zoneName and zone:IsA("BasePart") then
			local at = Vector3.new(zone.Position.X, 1, zone.Position.Z)
			if not best or (at - here).Magnitude < (best - here).Magnitude then
				best = at
			end
		end
	end
	return best
end

-- Returns the text to show, or nil once the tutorial is over.
function Guide.update(): string?
	if finished or not player:GetAttribute("Loaded") then
		return nil
	end
	local step: Step? = nil
	local number = 0
	if (player:GetAttribute("Rebirths") :: number? or 0) == 0 then
		for i, item in STEPS do
			if (player:GetAttribute(item.stat) :: number? or 0) < item.need then
				step, number = item, i
				break
			end
		end
	end
	if not step then
		finished = true
		hideLine()
		return nil
	end

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local target = if step.zone and root and root:IsA("BasePart") then nearest(step.zone, root.Position) else nil
	if target and root and root:IsA("BasePart") and (target - root.Position).Magnitude > 20 then
		local current = line
		if not current then
			local folder = Instance.new("Folder")
			folder.Name = "GuideLine"
			local anchor = Glow.hidden("Anchor", folder)
			local from, to = Glow.attach(anchor, CFrame.new()), Glow.attach(anchor, CFrame.new())
			Glow.beam(from, to, Color3.fromRGB(255, 215, 70), 0.8, 0, folder)
			folder.Parent = Workspace
			current = { folder = folder, from = from, to = to }
			line = current
		end
		if current then
			current.from.WorldPosition = root.Position - Vector3.new(0, 2, 0)
			current.to.WorldPosition = target
		end
	else
		hideLine()
	end
	return `{number}/{#STEPS}  {step.text}`
end

return Guide
