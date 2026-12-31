--!strict
-- Cristallino Supremo himself, for sale in the safe zone, and how many are left.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Economy = require(Shared:WaitForChild("Economy"))
local Items = require(Shared:WaitForChild("Items"))
local Looks = require(Shared:WaitForChild("Looks"))
local Hud = require(script.Parent.Hud)
local Rig = require(script.Parent.Rig)
local Acts = require(script.Parent.Acts)
local Runner = require(script.Parent.Runner)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local ITEM = Items.Products.limited

local LimitedView = {}

function LimitedView.start()
	local stand = Workspace:WaitForChild("Map"):WaitForChild("Limited"):WaitForChild("Stand") :: BasePart
	local kind = Brainrots.ById[ITEM.kind]
	local above = (stand.Parent :: any):WaitForChild("Floating"):WaitForChild("Above")
	local left = above:WaitForChild("Sub1") :: TextLabel
	(above:WaitForChild("Sub2") :: TextLabel).Text = `\u{E002} {ITEM.robux}`
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Buy"
	prompt.ActionText, prompt.ObjectText = "Buy", `{kind.name}, ${Economy.short(kind.income)}/s`
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function()
		Ask:FireServer("buy", "limited")
	end)
	prompt.PromptShown:Connect(function()
		Hud.offer(prompt, "HOLD TO\nBUY")
	end)
	prompt.PromptHidden:Connect(function()
		Hud.offer(nil)
	end)
	prompt.Parent = stand
	local rig = Rig.new(Looks.get(kind.id), Workspace, Looks.fit(kind.id, 9, 10.5))
	rig.folder.Name = "Limited"
	local place = stand.CFrame * CFrame.new(0, 2.1, 0) * CFrame.Angles(0, math.pi, 0)
	Rig.pose(rig, place, {})
	RunService.Heartbeat:Connect(function()
		local root = Runner.body()
		if root and (root.Position - stand.Position).Magnitude < 150 and Rig.due(rig, stand.Position) then
			local time = os.clock()
			Rig.pose(rig, place * CFrame.Angles(0, math.sin(time * 0.8) * 0.3, 0), Acts.pose(rig, kind.id, time))
		end
	end)
	local function show()
		local number = Workspace:GetAttribute("LimitedLeft") :: number? or ITEM.stock
		left.Text = if number > 0 then `{number} of {ITEM.stock} left` else "Sold out"
		prompt.Enabled = number > 0
	end
	Workspace:GetAttributeChangedSignal("LimitedLeft"):Connect(show)
	show()
end

return LimitedView
