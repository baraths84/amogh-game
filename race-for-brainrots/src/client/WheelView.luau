--!strict
-- Draws the wheel, turns it, and says what a spin costs. Every part of it is exactly as wide
-- as its chance, and the board next to it lists them all.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Days = require(Shared:WaitForChild("Days"))
local Items = require(Shared:WaitForChild("Items"))
local Looks = require(Shared:WaitForChild("Looks"))
local Spins = require(Shared:WaitForChild("Spins"))
local Themes = require(Shared:WaitForChild("Themes"))
local Hud = require(script.Parent.Hud)
local Rig = require(script.Parent.Rig)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ask = Remotes:WaitForChild("Ask") :: RemoteEvent
local RADIUS, SECONDS = 8.6, 4.2

local WheelView = {}

function WheelView.start()
	local map = Workspace:WaitForChild("Map"):WaitForChild("Wheel")
	local hub = map:WaitForChild("Hub") :: BasePart
	local center = CFrame.new(hub.Position)
	local folder = Instance.new("Folder")
	folder.Name = "Wheel"
	local pieces: { { part: BasePart, at: CFrame } } = {}
	local icons: { { rig: Rig.Rig, at: CFrame } } = {}
	-- share 0 is at the top, and it goes round like a clock
	local function around(share: number): CFrame
		return CFrame.Angles(0, 0, -share * math.pi * 2)
	end
	folder.Parent = Workspace
	-- The colors and the brainrot of the week
	local function draw(theme: Themes.Theme)
		for _, piece in pieces do
			piece.part:Destroy()
		end
		for _, icon in icons do
			Rig.remove(icon.rig)
		end
		table.clear(pieces)
		table.clear(icons)
		for i, prize in Spins.List do
			local wide, from = prize.chance / 100, Spins.from(i)
			local slices = math.max(1, math.ceil(prize.chance / 5))
			for k = 1, slices do -- a slice is two wedges with their tips in the middle
				local half = math.pi * wide / slices
				local tall, side = RADIUS * math.cos(half), RADIUS * math.sin(half)
				for _, s in { -1, 1 } do
					local wedge = Instance.new("WedgePart")
					wedge.Anchored, wedge.CanCollide, wedge.CanTouch, wedge.CanQuery, wedge.CastShadow = true, false, false, false, false
					wedge.Material = Enum.Material.SmoothPlastic
					wedge.Color = theme.colors[(i - 1) % #theme.colors + 1]
					wedge.Size = Vector3.new(0.8, tall, side)
					wedge.Parent = folder
					table.insert(pieces, { part = wedge, at = around(from + (k - 0.5) * wide / slices) * CFrame.new(s * side / 2, tall / 2, 0) * CFrame.Angles(math.pi, s * -math.pi / 2, 0) })
				end
			end
			local thin = prize.chance < 5 -- its picture doesn't fit, so it rides on the edge
			local size = if thin then 2.1 else 2.9
			local icon = if prize.kind then Themes.wheelKind(theme) else prize.icon
			local rig = Rig.new(Looks.get(icon), folder, Looks.fit(icon, size, size))
			table.insert(icons, { rig = rig, at = around(from + wide / 2) * CFrame.new(0, (if thin then RADIUS + 1.3 else RADIUS * 0.68) - size / 2, 1.1) * CFrame.Angles(0, math.pi, 0) })
		end
	end
	local turn = 0 -- how far it has turned, in whole rounds
	local function pose()
		local at = center * CFrame.Angles(0, 0, turn * math.pi * 2)
		for _, piece in pieces do
			piece.part.CFrame = at * piece.at
		end
		for _, icon in icons do
			Rig.pose(icon.rig, at * icon.at, {})
		end
	end
	-- The board with every prize and its chance
	local board = map:WaitForChild("Odds") :: BasePart
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Words"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 36
	gui.LightInfluence = 0
	local function line(name: string, words: string, x: number, wide: number, y: number, tall: number, color: Color3): TextLabel
		local label = Ui.text(name, words, UDim2.fromScale(x, y), UDim2.fromScale(wide, tall), 40, gui, color)
		label.TextScaled = true
		return label
	end
	line("Title", "WHAT YOU CAN WIN", 0.05, 0.9, 0.02, 0.1, Ui.Yellow)
	local names: { TextLabel } = {}
	for i, prize in Spins.List do
		local y = 0.13 + (i - 1) * 0.106
		names[i] = line("Name", prize.name, 0.05, 0.68, y, 0.092, Ui.White)
		names[i].TextXAlignment = Enum.TextXAlignment.Left
		line("Chance", `{prize.chance}%`, 0.75, 0.2, y, 0.092, Ui.White).TextXAlignment = Enum.TextXAlignment.Right
	end
	gui.Parent = board

	-- Over the wheel: is it free, or what does it cost?
	local above = Instance.new("BillboardGui")
	above.Name = "Above"
	above.Size = UDim2.fromScale(22, 6.4)
	above.StudsOffsetWorldSpace = Vector3.new(0, RADIUS + 7, 0)
	above.LightInfluence = 0
	above.MaxDistance = 300
	local title = Ui.text("Title", "", UDim2.new(), UDim2.fromScale(1, 0.42), 50, above)
	local cost = Ui.text("Cost", "", UDim2.fromScale(0, 0.42), UDim2.fromScale(1, 0.32), 40, above, Ui.Money)
	local time = Ui.text("Time", "", UDim2.fromScale(0, 0.75), UDim2.fromScale(1, 0.23), 30, above)
	title.TextScaled, cost.TextScaled, time.TextScaled = true, true, true
	above.Parent = hub
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Spin"
	prompt.ActionText, prompt.ObjectText = "Spin", ""
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 13
	prompt.RequiresLineOfSight = false
	prompt.Parent = map:WaitForChild("Pad")
	local spinning = false
	local price = Items.Products.spin.robux
	local function show()
		local state = State.now
		if not state then
			return
		end
		local free = Days.today(Workspace:GetServerTimeNow()) > state.wheelDay
		local words = if free then "1 FREE SPIN!" elseif state.spins > 0 then `{state.spins} SPIN{if state.spins == 1 then "" else "S"} LEFT` elseif state.maySpin then `\u{E002} {price} a spin` else "Free spin tomorrow!"
		if cost.Text ~= words then
			cost.Text = words
		end
		prompt.Enabled = not spinning and (free or state.spins > 0 or state.maySpin)
	end
	local shown = ""
	local function week()
		local now = Workspace:GetServerTimeNow()
		local theme = Themes.at(now)
		time.Text = `New theme in {Themes.countdown(now)}`
		if shown == theme.id or spinning then
			return
		end
		shown = theme.id
		title.Text = string.upper(theme.name)
		title.TextColor3 = theme.colors[2]:Lerp(Ui.White, 0.2)
		for i, prize in Spins.List do
			names[i].Text = if prize.kind then theme.wheel else prize.name
			names[i].TextColor3 = theme.colors[(i - 1) % #theme.colors + 1]:Lerp(Ui.White, 0.5)
		end
		draw(theme)
		pose()
	end
	week()
	State.watch(show)
	prompt.Triggered:Connect(function()
		Ask:FireServer("spin")
	end)
	prompt.PromptShown:Connect(function()
		Hud.offer(prompt, "HOLD TO\nSPIN")
	end)
	prompt.PromptHidden:Connect(function()
		Hud.offer(nil)
	end);
	(Remotes:WaitForChild("Race") :: RemoteEvent).OnClientEvent:Connect(function(what: string, share: any)
		if what ~= "wheel" or spinning then
			return
		end
		spinning = true
		show()
		local from = turn % 1
		local to = 5 + share -- turning it back by share brings that part to the top
		local began, tick = os.clock(), -1
		local loop: RBXScriptConnection
		loop = RunService.PreRender:Connect(function()
			local t = math.min(1, (os.clock() - began) / SECONDS)
			turn = from + (to - from) * (1 - (1 - t) ^ 3)
			pose()
			if turn * 12 // 1 ~= tick then
				tick = turn * 12 // 1
				Sounds.play("Tick", 0.25)
			end
			if t >= 1 then
				loop:Disconnect()
				spinning = false
				Sounds.play("Win")
				show()
			end
		end)
	end)
	task.spawn(function()
		while true do -- a new day brings a free one
			task.wait(1)
			week()
			show()
		end
	end)
	if Items.Products.spin.id ~= 0 then
		local ok, info = pcall(function()
			return game:GetService("MarketplaceService"):GetProductInfoAsync(Items.Products.spin.id, Enum.InfoType.Product)
		end)
		if ok and info and info.PriceInRobux then
			price = info.PriceInRobux -- Roblox knows the real price
			show()
		end
	end
end

return WheelView
