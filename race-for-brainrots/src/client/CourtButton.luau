--!strict
-- What Barath drew for the basketball court: a round purple x2 button with a ring that runs out,
-- and HUSS! +1 that floats up at the hoop with every ball that goes in.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Hud = require(script.Parent.Hud)
local Round = require(script.Parent.Round)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent
local RULES = Config.Double
local GOLD = Color3.fromRGB(240, 196, 62)

local CourtButton = {}
local left, wait = 0, RULES.first -- seconds it still shows, and seconds until it comes
local double = 0 -- until when every huss counts twice

function CourtButton.doubled(): boolean
	return os.clock() < double
end

function CourtButton.start()
	local round = Round.new("Double", "x2", Hud.gui)
	local button, scale, ring = round.button, round.scale, round.ring
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromScale(0.66, 0.55)
	button.Activated:Connect(function()
		if left > 0 then
			left, wait = 0, RULES.every
			double = os.clock() + RULES.seconds
			button.Visible = false
			Ask:FireServer("double")
			Sounds.play("Win", 0.8, 1.2)
			Hud.toast(`x2 Huss for {RULES.seconds} seconds!`, "good")
		end
	end)
	local on = false
	RunService.Heartbeat:Connect(function(dt)
		local training = game:GetService("Players").LocalPlayer:GetAttribute("Trained") ~= nil and Hud.free()
		if not training then
			if on then
				on, left, wait = false, 0, RULES.first
				button.Visible = false
			end
			return
		end
		on = true
		if left > 0 then
			left -= dt
			ring(left / RULES.shows)
			scale.Scale = 1.02 + math.sin(os.clock() * 5) * 0.02
			if left <= 0 then
				button.Visible, wait = false, RULES.every
			end
		elseif not CourtButton.doubled() then
			wait -= dt
			if wait <= 0 then
				left = RULES.shows
				ring(1)
				button.Visible = true
				Sounds.play("Pop")
			end
		end
	end)
end

-- One ball went in: HUSS! and +1, up and away
function CourtButton.scored(at: Vector3)
	Sounds.huss()
	local spot = Instance.new("Attachment")
	spot.Position = at + Vector3.new(0, 0.6, 0)
	spot.Parent = Workspace.Terrain
	local board = Instance.new("BillboardGui")
	board.Name = "HussPop"
	board.Size = UDim2.fromScale(7, 4.4)
	board.StudsOffset = Vector3.new(2.4, 0, 0)
	board.LightInfluence, board.AlwaysOnTop, board.MaxDistance = 0, true, 90
	local group = Instance.new("CanvasGroup")
	group.Size = UDim2.fromScale(1, 1)
	group.BackgroundTransparency = 1
	local huss = Ui.text("Huss", "HUSS!", UDim2.fromScale(0.1, 0.02), UDim2.fromScale(0.88, 0.5), 60, group, GOLD)
	local plus = Ui.text("Plus", if CourtButton.doubled() then "+2" else "+1", UDim2.fromScale(0.42, 0.5), UDim2.fromScale(0.42, 0.46), 60, group, GOLD)
	huss.TextScaled, plus.TextScaled = true, true
	Round.ball(UDim2.fromScale(0.12, 0.5), UDim2.fromScale(0.29, 0.46), group)
	group.Parent = board
	board.Parent = spot
	local rise = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(spot, rise, { Position = at + Vector3.new(0, 4.4, 0) }):Play()
	TweenService:Create(group, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.8), { GroupTransparency = 1 }):Play()
	task.delay(1.6, function()
		spot:Destroy()
	end)
end

return CourtButton
