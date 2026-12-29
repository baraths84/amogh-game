--!strict
-- Draws the wheel, turns it, and says what a spin costs. The eight parts are equally wide, so
-- every prize is easy to see. Its chance is written on it, and on the board next to the wheel.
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
local RADIUS, SECONDS = 11, 6
local GOLD, DARK = Color3.fromRGB(255, 200, 52), Color3.fromRGB(24, 26, 34)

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
		local function add(class: string, color: Color3, size: Vector3, at: CFrame): BasePart
			local one = Instance.new(class :: any) :: BasePart
			one.Anchored, one.CanCollide, one.CanTouch, one.CanQuery, one.CastShadow = true, false, false, false, false
			one.Material, one.Color, one.Size = Enum.Material.SmoothPlastic, color, size
			one.Parent = folder
			table.insert(pieces, { part = one, at = at })
			return one
		end
		local count = #Spins.List
		for i, prize in Spins.List do
			local middle = around((i - 0.5) / count)
			for k = 1, 2 do -- a slice is a few wedges with their tips in the middle
				local half = math.pi / count / 2
				local tall, side = RADIUS * math.cos(half), RADIUS * math.sin(half)
				for _, s in { -1, 1 } do
					add("WedgePart", theme.colors[(i - 1) % #theme.colors + 1], Vector3.new(0.8, tall, side + 0.02), around((i - 1 + (k - 0.5) / 2) / count) * CFrame.new(s * side / 2, tall / 2, 0) * CFrame.Angles(math.pi, s * -math.pi / 2, 0))
				end
			end
			-- A dark line between two slices, and lamps on the golden edge
			add("Part", DARK, Vector3.new(0.22, RADIUS, 0.3), around((i - 1) / count) * CFrame.new(0, RADIUS / 2, 0.32))
			for k = 0, 2 do
				local lamp = add("Part", if k == 0 then GOLD else Color3.new(1, 1, 1), Vector3.new(0.75, 0.75, 0.75), around((i - 1 + k / 3) / count) * CFrame.new(0, RADIUS + 0.55, 0.45));
				(lamp :: Part).Shape = Enum.PartType.Ball
			end
			-- What's on it: the picture at the edge, then its name and its chance
			local face = add("Part", DARK, Vector3.new(7, 8, 0.1), middle * CFrame.new(0, RADIUS - 4.5, 0.5))
			face.Transparency = 1
			local gui = Instance.new("SurfaceGui")
			gui.Name = "Words"
			gui.Face = Enum.NormalId.Back
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 40
			gui.LightInfluence = 0
			if prize.kind then
				local icon = Themes.wheelKind(theme)
				local rig = Rig.new(Looks.get(icon), folder, Looks.fit(icon, 4, 4))
				table.insert(icons, { rig = rig, at = middle * CFrame.new(0, RADIUS - 4.5, 1.6) * CFrame.Angles(0, math.pi, 0) })
			else
				Ui.icon(prize.icon, UDim2.fromScale(0.2, 0.05), UDim2.fromScale(0.6, 0.525), gui)
			end
			Ui.fit(Ui.text("Name", string.upper(prize.name), UDim2.fromScale(0.25, 0.58), UDim2.fromScale(0.5, 0.2), 34, gui), 34)
			Ui.fit(Ui.text("Chance", `{prize.chance}%`, UDim2.fromScale(0.33, 0.78), UDim2.fromScale(0.34, 0.14), 40, gui, Ui.Yellow), 40)
			gui.Parent = face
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
	above.StudsOffsetWorldSpace = Vector3.new(0, RADIUS + 6.2, 0)
	above.LightInfluence = 0
	above.MaxDistance = 110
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
		-- The same place inside its slice, but never right on a line
		local won = Spins.at(share)
		local inside = math.clamp((share - Spins.from(won)) / (Spins.List[won].chance / 100), 0.15, 0.85)
		local to = 7 + (won - 1 + inside) / #Spins.List -- turning it by this much brings that part to the top
		local began, tick = os.clock(), -1
		local loop: RBXScriptConnection
		loop = RunService.PreRender:Connect(function()
			local t = math.min(1, (os.clock() - began) / SECONDS)
			turn = from + (to - from) * (1 - (1 - t) ^ 4)
			pose()
			if turn * #Spins.List // 1 ~= tick then
				tick = turn * #Spins.List // 1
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
