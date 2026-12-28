--!strict
-- The moment after a rebirth: the spirit tree bursts into bloom, and your new
-- multiplier counts up in the middle of the screen.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local Chrome = require(script.Parent.Chrome)
local Glow = require(script.Parent.Glow)
local Lanterns = require(script.Parent.Lanterns)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local COUNT_SECONDS, SHOW_SECONDS = 1.2, 4
local PINK = Color3.fromRGB(255, 170, 205)

local player = Players.LocalPlayer
local Reborn = {}

function Reborn.words(multiplier: number): string
	return if multiplier < 1000 then `{string.gsub(string.format("%.2f", multiplier), "%.?0+$", "")}x` else `{Stats.format(multiplier)}x`
end

function Reborn.start(gui: Instance)
	local frame = Ui.frame("Reborn", UDim2.fromScale(0.5, 0.4), UDim2.fromOffset(460, 330), Vector2.new(0.5, 0.5), gui)
	frame.BackgroundTransparency = 1
	frame.Visible = false
	frame.ZIndex = 20
	local size = Instance.new("UIScale")
	size.Parent = frame
	local spot = Ui.frame("Tree", UDim2.new(0.5, 0, 0, 0), UDim2.fromOffset(180, 180), Vector2.new(0.5, 0), frame)
	spot.BackgroundTransparency = 1
	local grow = Lanterns.Pictures.Rebirth(spot)
	local setTitle = Chrome.line("Title", UDim2.fromOffset(0, 168), UDim2.fromOffset(460, 48), 36, frame)
	local setTimes = Chrome.line("Times", UDim2.fromOffset(0, 212), UDim2.fromOffset(460, 74), 64, frame)
	local about = Ui.label("About", UDim2.fromOffset(0, 288), UDim2.fromOffset(460, 28), 20, frame)
	about.TextStrokeTransparency = 0.2
	about.TextColor3 = PINK
	about.Text = "ALL TRAINING, FOREVER"
	local deep = Sounds.phonk("Deep", player:WaitForChild("PlayerGui"))

	local before: number?, ultimatesBefore = nil :: number?, 0
	local shows = 0
	local function celebrate(rebirths: number, ultimates: number, ultimate: boolean)
		shows += 1
		local show = shows
		deep()
		setTitle(if ultimate then `ULTIMATE REBIRTH {ultimates}!` else `REBIRTH {rebirths}!`)
		frame.Visible = true
		size.Scale = 0.6
		TweenService:Create(size, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			Glow.blast(root.Position, PINK, 8)
			Glow.sparks(root.Position, PINK, 40, 26)
			for i = 0, 4 do
				task.delay(i * 0.12, function()
					Glow.ripple(root.Position + Vector3.new(0, i * 1.6 - 2.6, 0), PINK, 12 - i * 1.6, 1, nil, 0.45)
				end)
			end
		end
		local from = if ultimate then 1 else Stats.multiplier(rebirths - 1, ultimates)
		local to = if ultimate then Stats.multiplier(0, ultimates) else Stats.multiplier(rebirths, ultimates)
		local started = os.clock()
		while shows == show do
			local along = math.min(1, (os.clock() - started) / COUNT_SECONDS)
			grow(if ultimate then Config.UltimateAt + along else rebirths - 1 + along)
			setTimes(Reborn.words(from + (to - from) * along))
			if os.clock() - started > SHOW_SECONDS then
				frame.Visible = false
				return
			end
			task.wait(0.03)
		end
	end
	local function check()
		if not player:GetAttribute("Loaded") then
			return
		end
		local now = player:GetAttribute("Rebirths") :: number? or 0
		local ultimates = player:GetAttribute("Ultimates") :: number? or 0
		if before and (now > before or ultimates > ultimatesBefore) then
			task.spawn(celebrate, now, ultimates, ultimates > ultimatesBefore)
		end
		before, ultimatesBefore = now, ultimates
	end
	player:GetAttributeChangedSignal("Loaded"):Connect(check)
	player:GetAttributeChangedSignal("Rebirths"):Connect(check)
	player:GetAttributeChangedSignal("Ultimates"):Connect(check)
	check()
end

return Reborn
