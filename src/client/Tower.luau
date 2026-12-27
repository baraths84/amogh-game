--!strict
-- What you see while you climb the Endless Tower: a slim bar at the top with your
-- floor, how close the next checkpoint is and a way out, a title as each floor
-- begins, the red circles bosses call down, and a sky that changes each time round.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Climb = require(Shared:WaitForChild("Climb"))
local Glow = require(script.Parent.Glow)
local Sounds = require(script.Parent.Sounds)
local Ui = require(script.Parent.Ui)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local towerRemote = remotes:WaitForChild("Tower") :: RemoteEvent
local strikeRemote = remotes:WaitForChild("TowerStrike") :: RemoteEvent

local DANGER = Color3.fromRGB(255, 66, 56)
local OFF = Color3.fromRGB(74, 58, 72)
local WIDE, TALL = 372, 46

local Tower = {}
Tower.Height = TALL + 10 -- how far messages have to move down to clear the bar

local function circle(at: Vector3, radius: number, faint: number): BasePart
	local new = Glow.hidden("Danger", Workspace)
	new.Shape = Enum.PartType.Cylinder
	new.Material = Enum.Material.Neon
	new.Color = DANGER
	new.Transparency = faint
	new.Size = Vector3.new(0.1, radius * 2, radius * 2)
	new.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2)
	return new
end

-- The inside of the circle fills up until the blow lands.
local function warn(at: Vector3, radius: number, seconds: number)
	local edge, fill = circle(at, radius, 0.74), circle(at + Vector3.new(0, 0.06, 0), 0.5, 0.45)
	TweenService:Create(fill, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = Vector3.new(0.1, radius * 2, radius * 2) }):Play()
	task.delay(seconds, function()
		edge:Destroy()
		fill:Destroy()
		Glow.ripple(at, DANGER, radius * 1.3, 0.5, nil, 0.4)
		Glow.blast(at + Vector3.new(0, 1, 0), DANGER, radius * 0.4)
	end)
end

function Tower.start(gui: Instance)
	local touch = game:GetService("UserInputService").TouchEnabled
	local bar = Ui.frame("TowerBar", UDim2.new(0.5, 0, 0, 6), UDim2.fromOffset(WIDE, TALL), Vector2.new(0.5, 0), gui)
	bar.Visible = false
	local stripe = Ui.frame("Stripe", UDim2.fromOffset(8, 8), UDim2.fromOffset(4, TALL - 16), Vector2.zero, bar)
	stripe.BackgroundTransparency = 0
	local title = Ui.label("Floor", UDim2.fromOffset(20, 5), UDim2.fromOffset(120, 20), 17, bar)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local best = Ui.label("Best", UDim2.fromOffset(20, 25), UDim2.fromOffset(120, 15), 12, bar)
	best.TextXAlignment = Enum.TextXAlignment.Left
	best.TextColor3 = Color3.fromRGB(226, 206, 196)

	-- Five lanterns: one for each floor up to the next boss
	local lamps = {}
	for i = 1, Climb.BossEvery do
		local boss = i == Climb.BossEvery
		local size = if boss then 20 else 13
		local lamp = Ui.frame("Lamp" .. i, UDim2.fromOffset(148 + i * 22 + (if boss then 4 else 0), TALL / 2), UDim2.fromOffset(size, size), Vector2.new(0.5, 0.5), bar)
		lamp.BackgroundTransparency = 0
		lamp.Rotation = if boss then 45 else 0
		Ui.round(lamp, if boss then 4 else 7)
		lamps[i] = lamp
	end
	local leave = Ui.button("Leave", UDim2.new(1, -8, 0.5, 0), UDim2.fromOffset(80, if touch then 38 else 30), Vector2.new(1, 0.5), Ui.Panel, bar)
	leave.Text = "LEAVE"
	leave.TextSize = 14
	leave.Activated:Connect(function()
		towerRemote:FireServer(false)
	end)

	local card = Ui.label("TowerTitle", UDim2.new(0.5, -300, 0.24, 0), UDim2.fromOffset(600, 40), 34, gui)
	local under = Ui.label("TowerUnder", UDim2.new(0.5, -300, 0.24, 40), UDim2.fromOffset(600, 24), 17, gui)
	for _, text in { card, under } do
		text.TextStrokeTransparency = 1
		text.TextTransparency = 1
	end
	local shown = 0
	local function announce(big: string, small: string, color: Color3)
		shown += 1
		local mine = shown
		card.Text, under.Text, card.TextColor3 = big, small, color
		for _, text in { card, under } do
			TweenService:Create(text, TweenInfo.new(0.3), { TextTransparency = 0, TextStrokeTransparency = 0.4 }):Play()
		end
		task.delay(2.2, function()
			if shown == mine then
				for _, text in { card, under } do
					TweenService:Create(text, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
				end
			end
		end)
	end

	local sky = Instance.new("ColorCorrectionEffect")
	sky.Name = "TowerSky"
	sky.Parent = Lighting
	local gong = Sounds.phonk("Deep", gui)
	local open = Sounds.phonk("Win", gui)

	local function show()
		local number = player:GetAttribute("TowerFloor") :: number?
		bar.Visible = number ~= nil
		local look = if number then Climb.sky(number) else Climb.Skies[1]
		TweenService:Create(sky, TweenInfo.new(1.5), { TintColor = look.tint, Brightness = -look.dark }):Play()
		if not number then
			return
		end
		local theme, hush = Climb.theme(number), player:GetAttribute("FacingHush") == true
		title.Text = `FLOOR {number}`
		best.Text = `BEST {player:GetAttribute("TowerBest") or 0}`
		stripe.BackgroundColor3 = theme.color
		local step = (number - 1) % Climb.BossEvery + 1
		for i, lamp in lamps do
			lamp.BackgroundColor3 = if i < step then Ui.Gold elseif i == step then theme.color else OFF
		end
		gong()
		if hush then
			announce("THE HUSH", "Keep moving, and don't give up", Color3.fromRGB(190, 170, 255))
		elseif Climb.isBoss(number) then
			local boss = Climb.boss(number)
			announce(boss.name, `FLOOR {number}  •  beat it to reach a checkpoint`, boss.color)
		else
			announce(`FLOOR {number}`, if look.name ~= "" then `{theme.name}  •  {look.name}` else theme.name, theme.color)
		end
	end
	player:GetAttributeChangedSignal("TowerFloor"):Connect(function()
		task.defer(show) -- after the server has said whether the Hush is here
	end)
	player:GetAttributeChangedSignal("TowerUp"):Connect(function()
		if player:GetAttribute("TowerUp") then
			open()
			announce("FLOOR CLEARED", "The way up is open. Climb the glowing stairs!", Ui.Gold)
		end
	end)
	strikeRemote.OnClientEvent:Connect(function(places: { Vector3 }, radius: number, seconds: number)
		for _, at in places do
			warn(at, radius, seconds)
		end
	end)
end

-- What the hint above your health says while you climb
function Tower.hint(): string
	if player:GetAttribute("TowerUp") then
		return "Climb the glowing stairs to the next floor"
	end
	return ""
end

return Tower
