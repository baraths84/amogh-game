--!strict
-- What Fun.luau on the server decides, on the screen: your bat, the power-ups on the track and
-- what they do, and the special races.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Looks = require(Shared:WaitForChild("Looks"))
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Hud = require(script.Parent.Hud)
local Rig = require(script.Parent.Rig)
local Runner = require(script.Parent.Runner)
local Sounds = require(script.Parent.Sounds)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Ask = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ask") :: RemoteEvent

type Power = { id: number, kind: string, d: number, x: number, rig: Rig.Rig? }

local FunView = {}
FunView.on = false -- has a bat in this race
local trapsRemaining = 3
local snares: { [number]: Model } = {}
local function equipped(name: string): boolean
	local character = Players.LocalPlayer.Character
	local tool = character and character:FindFirstChild(name)
	return tool ~= nil and tool:IsA("Tool") and tool:GetAttribute("RaceGear") == name
end

local SWING = 0.3 -- seconds one swing takes
local folder: Instance
local powers: { [number]: Power } = {}
local ends: { [string]: number } = {} -- until when each power-up works
local bat: Rig.Rig?, golden, giant = nil, false, false
local swungAt, readyAt = -10, 0
local bubble: BasePart?, ring: BasePart? = nil, nil
local oldGravity, oldJump: { human: Humanoid, height: number, power: number }? = nil, nil
local tint: ColorCorrectionEffect? = nil
local trailAt = 0

local function now(): number
	return os.clock()
end

local function glow(name: string, shape: Enum.PartType, size: Vector3, color: Color3, material: Enum.Material, clear: number): BasePart
	local new = Instance.new("Part")
	new.Name = name
	new.Shape = shape
	new.Anchored, new.CanCollide, new.CanTouch, new.CanQuery, new.CastShadow = true, false, false, false, false
	new.Material, new.Color, new.Size, new.Transparency = material, color, size, clear
	new.Parent = folder
	return new
end

local function goldNow(): boolean
	local state = State.now
	return state ~= nil and (state.boosts.bat or 0) - (now() - state.boostsAt) > 0
end

local function dropBat()
	if bat then
		Rig.remove(bat)
		bat = nil
	end
end

local function special(id: string?)
	local one = if id then Config.Special.ById[id] else nil
	if not one then
		return
	end
	local new = Instance.new("ColorCorrectionEffect")
	new.Name = "SpecialRace"
	new.Parent = Lighting
	TweenService:Create(new, TweenInfo.new(1), { TintColor = Color3.new(1, 1, 1):Lerp(one.color, 0.16) }):Play()
	tint = new
	if id == "moon" then
		oldGravity = Workspace.Gravity
		Workspace.Gravity = Config.Special.MoonGravity
		local _, human = Runner.body()
		if human then
			oldJump = { human = human, height = human.JumpHeight, power = human.JumpPower }
			human.JumpHeight, human.JumpPower = Config.Special.MoonJump, math.sqrt(2 * Config.Special.MoonGravity * Config.Special.MoonJump)
		end
	end
	Hud.alert(`{one.name}!`, one.color)
	Hud.toast(one.about, "big")
	Sounds.play("Win", 1, 1.1)
end

-- info is what the server sent when the race began
function FunView.begin(info: any, where: Instance)
	FunView.stop()
	folder = where
	FunView.on = info.bat == true
	trapsRemaining = 3
	for _, one in info.powers or {} do
		powers[one.id] = { id = one.id, kind = one.kind, d = one.d, x = one.x, rig = nil } :: any
	end
	readyAt, swungAt = 0, -10
	special(info.special)
end

function FunView.stop()
	FunView.on = false
	for _, one in powers do
		if one.rig then
			Rig.remove(one.rig)
		end
	end
	table.clear(powers)
	table.clear(ends)
	dropBat()
	for _, one in { bubble, ring } do
		(one :: BasePart):Destroy()
	end
	bubble, ring = nil, nil
	if tint then
		tint:Destroy()
		tint = nil
	end
	if oldGravity then
		Workspace.Gravity = oldGravity
		oldGravity = nil
	end
	if oldJump then
		oldJump.human.JumpHeight, oldJump.human.JumpPower = oldJump.height, oldJump.power
		oldJump = nil
	end
	for _, snare in snares do snare:Destroy() end
	table.clear(snares)
	Hud.powers({})
end

function FunView.add(new: { any })
	for _, one in new do
		powers[one.id] = { id = one.id, kind = one.kind, d = one.d, x = one.x, rig = nil } :: any
	end
end

-- Ran through one. Gives back where it was and what it is.
function FunView.take(id: number, kind: string): (Vector3?, any)
	local rules, one = Config.Powers.ById[kind], powers[id]
	ends[kind] = now() + rules.seconds
	if kind == "turbo" then
		Runner.turboUntil = ends[kind]
	end
	Sounds.play("Boost", 1, 1.1)
	Sounds.play("Pop", 1, 1.3)
	if not one then
		return nil, rules
	end
	powers[id] = nil
	if one.rig then
		Rig.remove(one.rig)
	end
	return Vector3.new(one.x, 4, -one.d), rules
end

function FunView.shieldGone()
	ends.shield = 0
end

function FunView.swing()
	if not equipped("Bat") or not FunView.on or not Runner.racing or Runner.held or Runner.flying or now() < readyAt then
		return
	end
	swungAt = now()
	readyAt = now() + (if goldNow() then Config.Bat.GoldWait else Config.Bat.Wait)
	Sounds.play("Whoosh", 0.7, if (ends.giant or 0) > now() then 0.8 else 1.35)
	Ask:FireServer("bat")
end

-- Whether there's a power-up in front of them
function FunView.ahead(d: number, far: number): boolean
	for _, one in powers do
		if one.d > d + 15 and one.d < d + far then
			return true
		end
	end
	return false
end

-- 0 to 1: how far the bat is ready again
function FunView.ready(): number
	local wait = if goldNow() then Config.Bat.GoldWait else Config.Bat.Wait
	return math.clamp(1 - (readyAt - now()) / wait, 0, 1)
end

-- A bat drawn along Y with its handle at the bottom, at 0
function FunView.makeBat(gold: boolean, size: number): Rig.Rig
	return Rig.new(Looks.get(if gold then "goldenbat" else "woodbat"), if FunView.on then folder else Workspace, size)
end

-- Where a bat is while it is swung: from behind the right shoulder all the way round to the left.
-- share goes from 0 to 1.
function FunView.sweep(body: CFrame, share: number, out: number): CFrame
	local ease = 1 - (1 - share) ^ 3
	return body * CFrame.Angles(0, math.rad(-120 + ease * 250), 0) * CFrame.new(0, 0.2, -out) * CFrame.Angles(math.rad(-86), 0, 0)
end

local function drawBat(root: BasePart)
	local gold, big = goldNow(), (ends.giant or 0) > now()
	if bat and (golden ~= gold or giant ~= big) then
		dropBat()
	end
	if not bat then
		golden, giant = gold, big
		bat = FunView.makeBat(gold, if big then 2.7 else 1)
	end
	local since = (now() - swungAt) / SWING
	local at: CFrame
	if since < 1 then
		at = FunView.sweep(root.CFrame, since, 1.6)
	else -- on the back, handle over the right shoulder
		at = root.CFrame * CFrame.new(0.9, 1.5, 0.95) * CFrame.Angles(0, 0, math.rad(148))
	end
	Rig.pose(bat :: Rig.Rig, at, {})
end

local function drawPowers(d: number, time: number)
	for _, one in powers do
		local gap = one.d - d
		if gap < 230 and gap > -30 then
			local rig = one.rig
			if not rig then
				local new = Rig.new(Looks.get("pow_" .. one.kind), folder, 1.35)
				local rules = Config.Powers.ById[one.kind]
				local tag = Instance.new("BillboardGui")
				tag.Name = "Tag"
				tag.Size, tag.StudsOffsetWorldSpace = UDim2.fromScale(9, 1.7), Vector3.new(0, 9.2, 0)
				tag.LightInfluence, tag.MaxDistance = 0, 170
				local label = Ui.text("Words", rules.name, UDim2.new(), UDim2.fromScale(1, 1), 30, tag, rules.color)
				label.TextScaled = true
				tag.Parent = new.spot
				rig, one.rig = new, new
			end
			Rig.pose(rig :: Rig.Rig, CFrame.new(one.x, 1.1 + math.sin(time * 2.4 + one.id) * 0.5, -one.d) * CFrame.Angles(0, time * 1.8 + one.id, 0), {})
		elseif one.rig then
			Rig.remove(one.rig)
			one.rig = nil
		end
	end
end

-- Every frame of a race
function FunView.draw(root: BasePart, time: number)
	if not FunView.on then
		return
	end
	if equipped("Bat") then drawBat(root) else dropBat() end
	drawPowers(-root.Position.Z, time)
	local clock = now()
	local list: { { name: string, color: Color3, left: number } } = {}
	for _, one in Config.Powers.List do
		local left = (ends[one.id] or 0) - clock
		if left > 0 then
			table.insert(list, { name = one.name, color = one.color, left = left })
		end
	end
	Hud.powers(list)
	local shield, magnet = (ends.shield or 0) > clock, (ends.magnet or 0) > clock
	if shield and not bubble then
		bubble = glow("Shield", Enum.PartType.Ball, Vector3.new(9, 9, 9), Config.Powers.ById.shield.color, Enum.Material.ForceField, 0)
	elseif not shield and bubble then
		bubble:Destroy()
		bubble = nil
	end
	if bubble then
		bubble.CFrame = root.CFrame
	end
	if magnet and not ring then
		ring = glow("Magnet", Enum.PartType.Cylinder, Vector3.new(0.12, 1, 1), Config.Powers.ById.magnet.color, Enum.Material.Neon, 0.7)
	elseif not magnet and ring then
		ring:Destroy()
		ring = nil
	end
	if ring then -- closes in on them, over and over
		local wide = Config.Powers.Pull * 2 * (1 - clock * 1.3 % 1)
		ring.Size = Vector3.new(0.12, wide, wide)
		ring.CFrame = CFrame.new(root.Position.X, 0.3, root.Position.Z) * CFrame.Angles(0, 0, math.pi / 2)
	end
	if clock < Runner.turboUntil and clock > trailAt and Runner.speed > 0 then -- little flames behind them
		trailAt = clock + 0.06
		local puff = glow("Flame", Enum.PartType.Ball, Vector3.new(1.7, 1.7, 1.7), if math.random() < 0.5 then Color3.fromRGB(255, 146, 44) else Color3.fromRGB(255, 220, 66), Enum.Material.Neon, 0.1)
		puff.Position = root.Position - Vector3.new(math.random() - 0.5, 2.2, 0) - root.CFrame.LookVector * 1.4
		TweenService:Create(puff, TweenInfo.new(0.4), { Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 }):Play()
		task.delay(0.42, function()
			puff:Destroy()
		end)
	end
end

function FunView.snare(id: number, x: number, d: number, left: number)
	if not FunView.on then return end
	trapsRemaining = left
	local model = Instance.new("Model")
	model.Name = "Snare"
	local center = CFrame.new(x, 0.24, -d)
	for k = 0, 11 do
		local segment = glow("Arc", Enum.PartType.Block, Vector3.new(3.02, 0.24, 0.54), if k % 2 == 0 then Ui.Yellow else Ui.Red, Enum.Material.Neon, 0)
		segment.CFrame = center * CFrame.Angles(0, k * math.pi / 6, 0) * CFrame.new(0, 0, 5.62)
		segment.Parent = model
	end
	for _, turn in { -0.78, 0.78 } do
		local mark = glow("Mark", Enum.PartType.Block, Vector3.new(5, 0.2, 0.68), Ui.Red, Enum.Material.Neon, 0.1)
		mark.CFrame = center * CFrame.Angles(0, turn, 0)
		mark.Parent = model
	end
	model.Parent = folder
	snares[id] = model
	Hud.toast(`Trap set! {left} left`, "info")
end

function FunView.snareEnd(id: number, hit: boolean)
	local model = snares[id]
	if model then
		model:Destroy()
		snares[id] = nil
		if hit then
			Sounds.play("Pop")
			Hud.toast("Caught a racer!", "good")
		end
	end
end

local EGG_SLOTS = 6
local EGG_KEYS = { Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight }
-- Tool slots use the same bat models that are held during the race.
local function hotbar(player: Player)
	local bar = Ui.group("RaceInventory", UDim2.new(0.5,0,1,-8), UDim2.fromOffset(238,68), Vector2.new(0.5,1), Hud.gui)
	local scale = Instance.new("UIScale")
	scale.Parent = bar
	local function choose(name: string)
		local index = tonumber(string.match(name, "^Egg(%d)$") or "")
		if index then
			if Runner.racing then
				Hud.toggleCarry()
			elseif Hud.free() and not Hud.quieted() then
				local state = State.now
				if state and state.holding[index] then -- in the hand, and away again
					Hud.gui:SetAttribute("HeldEgg", if Hud.gui:GetAttribute("HeldEgg") == index then 0 else index)
				end
			end
			return
		end
		local character = player.Character
		local bag = player:FindFirstChildOfClass("Backpack")
		local human = character and character:FindFirstChildOfClass("Humanoid")
		if not human or not bag then return end
		Hud.gui:SetAttribute("HeldEgg",0)
		if equipped(name) then
			human:UnequipTools()
			return
		end
		local tool = bag:FindFirstChild(name)
		if tool and tool:IsA("Tool") and tool:GetAttribute("RaceGear") == name then
			human:EquipTool(tool)
		end
	end
	local borders: {[string]: UIStroke} = {}
	local function slot(name: string, n: number): TextButton
		local button = Instance.new("TextButton")
		button.Name = name
		button.Position = UDim2.fromOffset((n-1)*82,0)
		button.Size = UDim2.fromOffset(74,68)
		button.BackgroundColor3 = Color3.fromRGB(32,36,55)
		button.Text = ""
		button.Parent = bar
		Ui.round(button,12)
		local stroke = Ui.edge(button,3)
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		borders[name] = stroke
		Ui.text("Key", tostring(n), UDim2.fromOffset(3,2), UDim2.fromOffset(14,16), 14, button, Ui.White).ZIndex = 3
		button.Activated:Connect(function() choose(name) end)
		return button
	end
	local batSlot, trapSlot = slot("Bat",1), slot("Trap",2)
	-- Every egg you have is in a slot of its own. Tap one to hold it.
	type EggSlot = { button: TextButton, stroke: UIStroke, words: TextLabel, more: TextLabel, picture: Instance?, kind: string? }
	local eggSlots: { EggSlot } = {}
	for i = 1, EGG_SLOTS do
		local name = `Egg{i}`
		local button = slot(name, i + 2)
		button.Visible = false
		local stroke = borders[name]
		borders[name] = nil
		local words = Ui.fit(Ui.text("Rarity", "", UDim2.fromOffset(2, 48), UDim2.fromOffset(70, 18), 14, button), 14)
		words.ZIndex = 3
		local more = Ui.text("More", "", UDim2.fromOffset(38, 1), UDim2.fromOffset(34, 20), 17, button, Ui.Yellow)
		more.ZIndex = 4
		eggSlots[i] = { button = button, stroke = stroke, words = words, more = more }
	end
	local function eggs(list: { string }, held: number)
		local most = if Hud.touch() then 3 else EGG_SLOTS -- a phone has less room
		local shown = math.min(#list, most)
		bar.Size = UDim2.fromOffset((shown + 2) * 82 - 8, 68)
		for i, one in eggSlots do
			local kind = if i <= shown then list[i] else nil
			one.button.Visible = kind ~= nil
			if kind ~= one.kind then
				one.kind = kind
				if one.picture then
					one.picture:Destroy()
					one.picture = nil
				end
				if kind then
					local rarity = Brainrots.RarityById[Brainrots.ById[kind].rarity]
					one.picture = Ui.model(Looks.eggKey(kind), UDim2.fromOffset(12, 0), UDim2.fromOffset(50, 50), one.button)
					one.words.Text, one.words.TextColor3 = rarity.id, rarity.color
					Ui.bounce(one.button)
				end
			end
			one.more.Text = if i == most and #list > most then `+{#list - most}` else ""
			one.stroke.Color = if held == i then Ui.Yellow else Color3.fromRGB(103, 118, 155)
		end
	end
	local wood = Ui.model("woodbat", UDim2.fromOffset(11,0), UDim2.fromOffset(52,52), batSlot)
	local gold = Ui.model("goldenbat", UDim2.fromOffset(11,0), UDim2.fromOffset(52,52), batSlot)
	wood.Rotation, gold.Rotation = 38,38
	local batName = Ui.text("Gear", "Bat", UDim2.fromOffset(1,48), UDim2.fromOffset(72,18), 14, batSlot, Ui.White)
	local count = Ui.text("Gear", "Trap ×3", UDim2.fromOffset(1,48), UDim2.fromOffset(72,18), 14, trapSlot, Ui.White)
	for i = 0,11 do
		local a = i * math.pi/6
		local arc = Ui.box("Ring", UDim2.fromOffset(37+19*math.cos(a),26+17*math.sin(a)), UDim2.fromOffset(5,9), Vector2.new(0.5,0.5), if i%2==0 then Ui.Red else Ui.Yellow, trapSlot, 2)
		arc.Rotation = i*30
	end
	for _, turn in {-45,45} do
		Ui.box("Mark", UDim2.fromOffset(37,26), UDim2.fromOffset(22,5), Vector2.new(0.5,0.5), Ui.Red, trapSlot, 2).Rotation = turn
	end
	local function refresh()
		bar.Visible = Hud.free() and not Hud.quieted()
		local parentScale = Hud.gui:FindFirstChildOfClass("UIScale")
		local factor = if parentScale then parentScale.Scale else 1
		scale.Scale = math.clamp(factor,0.76,1) / factor
		bar.Position = UDim2.new(0.5,0,1,-6/factor)
		local state = State.now
		if Runner.racing then
			local carried = Hud.gui:GetAttribute("RaceEggs") or ""
			eggs(if carried == "" then {} else string.split(carried, ","), 0)
		else
			eggs(if state then state.holding else {}, Hud.gui:GetAttribute("HeldEgg") or 0)
		end
		local boosted = goldNow()
		wood.Visible, gold.Visible = not boosted, boosted
		batName.Text = if boosted then "Gold Bat" else "Bat"
		batName.TextColor3 = if boosted then Ui.Yellow else Ui.White
		count.Text = if FunView.on then `Trap ×{trapsRemaining}` else "Trap ×3"
		for name, border in borders do
			border.Color = if equipped(name) then Ui.Yellow else Color3.fromRGB(103,118,155)
		end
	end
	refresh()
	task.spawn(function()
		while bar.Parent do
			task.wait(0.12)
			refresh()
		end
	end)
	UserInputService.InputBegan:Connect(function(input, used)
		if used or not bar.Visible then return end
		for i, key in EGG_KEYS do
			if input.KeyCode == key then choose(`Egg{i}`) end
		end
		if input.KeyCode == Enum.KeyCode.One or input.KeyCode == Enum.KeyCode.ButtonL1 then choose("Bat") end
		if input.KeyCode == Enum.KeyCode.Two or input.KeyCode == Enum.KeyCode.ButtonR1 then choose("Trap") end
	end)
end

function FunView.start()
	local player = Players.LocalPlayer
	hotbar(player)
	game:GetService("RunService").PreRender:Connect(function()
		if FunView.on then return end
		local root = Runner.body()
		if root and equipped("Bat") then drawBat(root) else dropBat() end
	end)
	local warned = -10
	local wired: {[Tool]: boolean} = setmetatable({}, {__mode = "k"}) :: any
	local function use()
		if not equipped("Bat") and not equipped("Trap") then return end
		if not FunView.on or not Runner.racing then
			if os.clock()-warned>1.5 then
				warned = os.clock()
				Hud.toast("You cannot use gears in the Safe Zone","bad")
			end
			return
		end
		if Runner.held or Runner.flying then return end
		if equipped("Bat") then
			FunView.swing()
		else
			Ask:FireServer("trap")
		end
	end
	local function hook(item: Instance)
		if item:IsA("Tool") and not wired[item] then
			wired[item] = true
			item.Activated:Connect(function()
				if item.Parent == player.Character and item:GetAttribute("RaceGear") then use() end
			end)
		end
	end
	local function bind(character: Model)
		oldJump = nil
		character.ChildAdded:Connect(hook)
		for _, item in character:GetChildren() do hook(item) end
	end
	player.CharacterAdded:Connect(bind)
	if player.Character then bind(player.Character) end
	UserInputService.InputBegan:Connect(function(input, used)
		if not used and (input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonX) then use() end
	end)
end

return FunView
