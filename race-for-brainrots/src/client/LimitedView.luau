--!strict
-- The limited brainrot on its pedestal in a corner of the safe zone, and how many are left.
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
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local ITEM = Items.Products.limited

local LimitedView = {}

function LimitedView.start()
	local stand = Workspace:WaitForChild("Map"):WaitForChild("Limited"):WaitForChild("Stand") :: BasePart
	local kind = Brainrots.ById[ITEM.kind]
	local rig = Rig.new(Looks.get(kind.id), Workspace, Looks.fit(kind.id, 7.5, 9.5))
	local at = CFrame.new(stand.Position + Vector3.new(0, stand.Size.Y / 2, 0)) * CFrame.Angles(0, -math.pi / 4, 0) -- looks out of its corner
	local gui = Instance.new("BillboardGui")
	gui.Name = "Limited"
	gui.Size = UDim2.fromScale(12, 5.2)
	gui.StudsOffsetWorldSpace = Vector3.new(0, rig.height + 3.4, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 60
	local function line(name: string, words: string, y: number, tall: number, color: Color3): TextLabel
		local label = Ui.text(name, words, UDim2.fromScale(0, y), UDim2.fromScale(1, tall), 40, gui, color)
		label.TextScaled = true
		return label
	end
	local left = line("Left", "", 0, 0.34, Color3.fromRGB(150, 240, 70))
	line("Name", kind.name, 0.36, 0.24, Color3.fromRGB(255, 150, 250))
	line("Income", `${Economy.short(kind.income)}/s`, 0.61, 0.2, Ui.Money)
	line("Price", `\u{E002} {ITEM.robux}`, 0.81, 0.19, Ui.White)
	gui.Parent = rig.spot
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Buy"
	prompt.ActionText, prompt.ObjectText = "Buy", kind.name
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
	local function show()
		local number = Workspace:GetAttribute("LimitedLeft") :: number? or ITEM.stock
		left.Text = if number > 0 then `{number} OF {ITEM.stock} LEFT` else "SOLD OUT"
		prompt.Enabled = number > 0
	end
	Workspace:GetAttributeChangedSignal("LimitedLeft"):Connect(show)
	show()
	Rig.pose(rig, at, {}) -- also while nobody is near, or it would wait in the middle of the map
	RunService.PreRender:Connect(function()
		local camera = Workspace.CurrentCamera
		if camera and (camera.CFrame.Position - stand.Position).Magnitude < 200 then
			local time = os.clock()
			Rig.pose(rig, at * CFrame.new(0, 0.7 + math.sin(time * 1.4) * 0.5, 0) * CFrame.Angles(0, math.sin(time * 0.5) * 0.7, 0), Rig.idle(time))
		end
	end)
end

return LimitedView
