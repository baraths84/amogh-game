--!strict
-- The pop-up screens: battle, shop and rebirth. Only one is open at a time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local SocialService = game:GetService("SocialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bosses = require(Shared:WaitForChild("Bosses"))
local Config = require(Shared:WaitForChild("Config"))
local Elements = require(Shared:WaitForChild("Elements"))
local Items = require(Shared:WaitForChild("Items"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local Missions = require(Shared:WaitForChild("Missions"))
local Skills = require(Shared:WaitForChild("Skills"))
local Stats = require(Shared:WaitForChild("Stats"))
local Trials = require(Shared:WaitForChild("Trials"))
local Story = require(Shared:WaitForChild("Story"))
local Lettering = require(Shared:WaitForChild("Lettering"))
local Crates = require(script.Parent.Crates)
local Duels = require(script.Parent.Duels)
local Icons = require(script.Parent.Icons)
local Index = require(script.Parent.Index)
local Chrome = require(script.Parent.Chrome)
local Lanterns = require(script.Parent.Lanterns)
local Reborn = require(script.Parent.Reborn)
local Panels = require(script.Parent.Panels)
local Sale = require(script.Parent.Sale)
local Trades = require(script.Parent.Trades)
local Sounds = require(script.Parent.Sounds)
local Season = require(script.Parent.Season)
local Ranks = require(script.Parent.Ranks)
local Nature = require(script.Parent.Nature)
local Effects = require(script.Parent.Effects)
local Treats = require(script.Parent.Treats)
local Ui = require(script.Parent.Ui)

local CARD_COLOR, RIM, SOFT, ROBUX = Panels.Card, Panels.Rim, Panels.Soft, Panels.Robux
local stat, setTag, heading = Panels.stat, Panels.setTag, Panels.heading

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local queueRemote = remotes:WaitForChild("Queue") :: RemoteEvent
local itemRemote = remotes:WaitForChild("Item") :: RemoteEvent
local buyRemote = remotes:WaitForChild("Buy") :: RemoteEvent
local giftRemote = remotes:WaitForChild("Gift") :: RemoteEvent
local codeRemote = remotes:WaitForChild("Code") :: RemoteEvent
local elementRemote = remotes:WaitForChild("Element") :: RemoteEvent
local visitRemote = remotes:WaitForChild("VisitGuardian") :: RemoteEvent
local testRemote = remotes:WaitForChild("Test") :: RemoteEvent
local warpRemote = remotes:WaitForChild("Warp") :: RemoteEvent
local towerRemote = remotes:WaitForChild("Tower") :: RemoteEvent
local hushRemote = remotes:WaitForChild("Hush") :: RemoteEvent
local rebirthRemote = remotes:WaitForChild("Rebirth") :: RemoteEvent

local Menus = {}
local joined = os.clock()
local showPage: (string) -> () = function() end

local function panel(name: string, title: string, height: number, gui: Instance): Frame
	return Panels.new(name, title, 620, height, gui)
end

-- Is there a playtime gift waiting?
function Menus.giftReady(): boolean
	local gift = Config.Gifts[(player:GetAttribute("Gifts") :: number? or 0) + 1]
	return gift ~= nil and os.clock() - joined >= gift.minutes * 60
end

-- Opens Roblox's own invite screen. Returns false if this player can't invite.
function Menus.invite(): boolean
	local ok, allowed = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	return ok and allowed and pcall(function()
		SocialService:PromptGameInvite(player)
	end)
end

-- The shop always opens on its first page.
function Menus.toggle(name: string)
	Panels.toggle(name)
	if name == "Shop" then
		showPage("Free")
	end
end

local function buildBattle(gui: Instance)
	local frame = panel("Battle", "AURA BATTLES", 444, gui)
	local about = Ui.label("About", UDim2.fromOffset(20, 50), UDim2.new(1, -40, 0, 44), 16, frame)
	about.TextWrapped = true
	about.Text = "Beat the other team with your aura powers and win Ryo."
	local duel = Ui.button("DuelList", UDim2.new(1, -60, 0, 11), UDim2.fromOffset(106, 38), Vector2.new(1, 0), Ui.Purple, frame)
	duel.Text = "     DUEL"
	duel.TextSize = 16
	Icons.draw("Slam", UDim2.new(0, 23, 0.5, 0), 26, duel)
	duel.Activated:Connect(function()
		Panels.open("Duel")
	end)
	local buttons: { [string]: TextButton } = {}
	for i, mode in { "1v1", "2v2", "3v3" } do
		local button =
			Ui.button(mode, UDim2.fromOffset(20 + (i - 1) * 197, 106), UDim2.fromOffset(186, 90), Vector2.zero, Ui.Orange, frame)
		button.TextSize = 32
		button.Activated:Connect(function()
			queueRemote:FireServer(if player:GetAttribute("Queue") == mode then "" else mode)
			frame.Visible = false
		end)
		buttons[mode] = button
	end
	local prize = Ui.label("Prize", UDim2.fromOffset(20, 212), UDim2.new(1, -40, 0, 40), 16, frame)
	prize.TextColor3 = Ui.Gold
	prize.Text = `Win: +{Config.WinCash} Ryo.  Lose: still +{Config.LoseCash} Ryo.  Each knockout: +{Config.KnockoutCash} Ryo.\nMatches with no other players pay less.`
	Panels.onRefresh(function()
		for mode, button in buttons do
			button.Text = if player:GetAttribute("Queue") == mode then "LEAVE" else mode
		end
	end)

	local about2 = Ui.label("Element", UDim2.fromOffset(20, 258), UDim2.new(1, -40, 0, 24), 16, frame)
	for i, element in Elements.List do
		local button = Ui.button(element.id, UDim2.fromOffset(20 + (i - 1) * 147, 286), UDim2.fromOffset(139, 66), Vector2.zero, Ui.Panel, frame)
		button.TextSize = 16
		button.Text = ""
		Ui.label("Word", UDim2.new(0, 0, 1, -24), UDim2.new(1, 0, 0, 18), 14, button).Text = element.name
		Icons.draw(element.icon, UDim2.new(0.5, 0, 0, 24), 32, button)
		button.Activated:Connect(function()
			elementRemote:FireServer(element.id)
		end)
		Panels.onRefresh(function()
			local chosen = player:GetAttribute("Element") == element.id
			button.BackgroundColor3 = if chosen then element.color:Lerp(Ui.Panel, 0.3) else Ui.Panel
			Ui.outline(button, element.color).Thickness = if chosen then 4 else 2
		end)
	end
	Panels.onRefresh(function()
		local element = Elements.find(player:GetAttribute("Element") :: string? or "")
		about2.Text = if element then `{element.name}: {element.about}` else "Pick an element for your aura blasts"
	end)

	local tower = Ui.button("Tower", UDim2.fromOffset(20, 368), UDim2.fromOffset(286, 60), Vector2.zero, Ui.Purple, frame)
	tower.TextSize = 16
	tower.Activated:Connect(function()
		towerRemote:FireServer(true)
		frame.Visible = false
	end)
	local guardian = Ui.button("Guardian", UDim2.fromOffset(314, 368), UDim2.fromOffset(286, 60), Vector2.zero, Ui.Orange, frame)
	guardian.TextSize = 16
	guardian.Activated:Connect(function()
		if Workspace:GetAttribute("GuardianUntil") then
			visitRemote:FireServer()
			frame.Visible = false
		end
	end)
	Panels.onRefresh(function()
		local best = stat("TowerBest")
		tower.Text = if stat("Chapter") == Story.Last - 1 then "FACE THE HUSH\nTop of the tower" elseif best == 0 then "ENDLESS TOWER\nHow high can you go?" else `ENDLESS TOWER\nBest floor: {best}`
		local boss = Bosses.find(Workspace:GetAttribute("Boss") :: string?)
		local awake = Workspace:GetAttribute("GuardianUntil") ~= nil
		local wait = math.max(0, math.ceil((Workspace:GetAttribute("GuardianAt") :: number? or 0) - Workspace:GetServerTimeNow()))
		guardian.Text = if awake
			then `FIGHT {boss.name}\nwith everyone!`
			else `{boss.name} wakes in\n{wait // 60}:{string.format("%02d", wait % 60)}`
		Panels.dim(guardian, not awake, Ui.Orange)
	end)
end

-- Five fit in a row.
local function card(name: string, column: number, y: number, accent: Color3, parent: Instance): Panels.Card
	return Panels.card(name, UDim2.fromOffset(20 + (column - 1) * 117.5, y), Vector2.new(110, 146), accent, parent)
end

-- Little shapes round the ball on a card, so each special aura looks like itself
local LOOKS: { [string]: { count: number, wide: number, tall: number, corner: number, out: number } } = {
	Petals = { count = 7, wide = 13, tall = 8, corner = 8, out = 30 },
	Crown = { count = 5, wide = 8, tall = 20, corner = 6, out = 27 },
	Koi = { count = 2, wide = 30, tall = 11, corner = 8, out = 27 },
	Lanterns = { count = 4, wide = 14, tall = 17, corner = 5, out = 28 },
	Stars = { count = 9, wide = 7, tall = 7, corner = 1, out = 29 },
	Moon = { count = 1, wide = 18, tall = 18, corner = 10, out = 26 },
	Drums = { count = 6, wide = 13, tall = 13, corner = 7, out = 28 },
	Sun = { count = 12, wide = 14, tall = 5, corner = 2, out = 30 },
	Tree = { count = 6, wide = 15, tall = 13, corner = 7, out = 26 },
	Wisps = { count = 5, wide = 11, tall = 15, corner = 7, out = 28 },
	Roots = { count = 7, wide = 24, tall = 6, corner = 3, out = 27 },
	Ink = { count = 10, wide = 16, tall = 7, corner = 4, out = 28 },
	Fireflies = { count = 11, wide = 5, tall = 5, corner = 3, out = 29 },
	Masks = { count = 3, wide = 16, tall = 21, corner = 8, out = 27 },
	Kites = { count = 3, wide = 17, tall = 17, corner = 1, out = 28 },
	Snowfall = { count = 8, wide = 10, tall = 3, corner = 1, out = 27 },
	Doorway = { count = 4, wide = 30, tall = 5, corner = 1, out = 26 },
	Guidelight = { count = 9, wide = 10, tall = 5, corner = 3, out = 28 },
	Cranes = { count = 6, wide = 18, tall = 6, corner = 1, out = 28 },
	Dragonbone = { count = 14, wide = 9, tall = 9, corner = 5, out = 28 },
	Calligraphy = { count = 4, wide = 7, tall = 26, corner = 4, out = 27 },
	Pages = { count = 6, wide = 12, tall = 15, corner = 1, out = 28 },
	Clockwork = { count = 12, wide = 8, tall = 8, corner = 1, out = 27 },
	Throne = { count = 5, wide = 22, tall = 8, corner = 1, out = 27 },
	Blades = { count = 10, wide = 22, tall = 4, corner = 2, out = 28 },
	Mountain = { count = 3, wide = 24, tall = 24, corner = 2, out = 20 },
	Phoenix = { count = 14, wide = 22, tall = 7, corner = 4, out = 28 },
	Colossus = { count = 4, wide = 22, tall = 22, corner = 6, out = 26 },
	Singularity = { count = 16, wide = 5, tall = 14, corner = 3, out = 28 },
	Shattered = { count = 9, wide = 20, tall = 10, corner = 1, out = 27 },
	Serpent = { count = 16, wide = 12, tall = 12, corner = 6, out = 28 },
	Bamboo = { count = 6, wide = 6, tall = 26, corner = 3, out = 27 },
	Starfall = { count = 8, wide = 18, tall = 6, corner = 3, out = 28 },
	Cyclone = { count = 9, wide = 20, tall = 5, corner = 2, out = 26 },
	Rainbow = { count = 12, wide = 14, tall = 7, corner = 3, out = 28 },
	Seven = { count = 7, wide = 12, tall = 15, corner = 5, out = 28 },
	Choir = { count = 5, wide = 14, tall = 20, corner = 7, out = 27 },
	Unwritten = { count = 6, wide = 22, tall = 9, corner = 1, out = 28 },
	Hushbreaker = { count = 10, wide = 24, tall = 5, corner = 2, out = 28 },
	Creation = { count = 5, wide = 14, tall = 14, corner = 7, out = 30 },
}

-- Five of the endless auras at a time, starting where you are
local function buildEndless(shelf: Frame)
	local BITS = 10
	local from: number? = nil -- nil follows the newest
	local function first(): number
		return from or math.max(1, Items.reached(stat("Aura")) - 2)
	end
	for i, turn in { { "Back", "<", -5 }, { "Newest", "NEWEST", 0 }, { "Next", ">", 5 } } :: { { any } } do
		local button = Ui.button(turn[1], UDim2.new(1, ({ -190, -150, -46 })[i], 0, 0), UDim2.fromOffset(if i == 2 then 100 else 36, 22), Vector2.zero, Ui.Blue, shelf)
		button.Text, button.TextSize = turn[2], 14
		button.Activated:Connect(function()
			from = if i == 2 then nil else math.max(1, first() + turn[3])
			Panels.refresh()
		end)
	end
	for place = 1, 5 do
		local new = card("Endless" .. place, place, 22, Ui.White, shelf)
		new.line.Text = "Everyone sees it"
		local ball = Ui.frame("Ball", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(34, 34), Vector2.new(0.5, 0.5), new.picture)
		ball.BackgroundTransparency = 0
		Ui.round(ball, 40)
		local bits = {}
		for n = 1, BITS do
			local bit = Ui.frame("Look", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(8, 8), Vector2.new(0.5, 0.5), new.picture)
			bit.BackgroundTransparency, bit.ZIndex = 0, 3
			Ui.round(bit, 3)
			Ui.outline(bit, Ui.Panel)
			bits[n] = bit
		end
		new.button.Activated:Connect(function()
			itemRemote:FireServer(`endless_{first() + place - 1}`)
		end)
		Panels.onRefresh(function()
			local number = first() + place - 1
			local item = Items.endless(number)
			new.name.Text = item.name
			new.picture.BackgroundColor3 = item.color:Lerp(Ui.Panel, 0.6)
			ball.BackgroundColor3 = item.color:Lerp(Ui.White, 0.3)
			local count = 4 + number % 7
			for n, bit in bits do
				local angle = n / count * math.pi * 2
				local out = 27 + (n % 2) * (number % 3) * 3
				bit.Visible = n <= count
				bit.Position = UDim2.new(0.5, math.cos(angle) * out, 0.5, math.sin(angle) * out)
				bit.Size = UDim2.fromOffset(6 + number % 4 * 4, 5 + number % 5 * 3)
				bit.Rotation = math.deg(angle) + number % 2 * 90
				bit.BackgroundColor3 = if n % 2 == 0 then item.color:Lerp(Ui.White, 0.6) else item.color
			end
			local wearing = player:GetAttribute("Style") == item.id
			if wearing then
				setTag(new.tag, "WEARING", Ui.Green)
			elseif stat("Aura") < (item.aura :: number) then
				setTag(new.tag, `{Stats.format(item.aura :: number)} AURA`, Ui.Panel)
			else
				setTag(new.tag, "WEAR", Ui.Blue)
			end
			Ui.outline(new.button, if wearing then Ui.Green else RIM)
		end)
	end
end

local function buildItems(whole: Frame)
	local page = Instance.new("ScrollingFrame")
	page.Name = "List"
	page.Size = UDim2.new(1, 0, 1, -8)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 6
	page.Parent = whole
	-- Each shelf holds as many rows of five as it needs. The ones you haven't heard of
	-- yet stay away.
	local SHELVES = {
		{ id = "Color", title = "AURA COLORS" },
		{ id = "Special", title = "SPECIAL AURAS" },
		{ id = "Endless", title = "ENDLESS AURAS: ONE MORE EVERY 10K AURA" },
		{ id = "Rebirth", title = "REBIRTH AURAS: EARNED, NEVER SOLD" },
		{ id = "Ultimate", title = "ULTIMATE AURAS: FROM ULTIMATE REBIRTHS" },
		{ id = "Under", title = "AURAS FROM THE UNDER" },
		{ id = "Title", title = "NAME TAGS" },
	}
	local shelves: { [string]: Frame } = {}
	local places: { [string]: number } = {}
	for _, shelf in SHELVES do
		local new = Ui.frame(shelf.id, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 178), Vector2.zero, page)
		new.BackgroundTransparency = 1
		heading(shelf.title, 0, Ui.Orange, new)
		shelves[shelf.id], places[shelf.id] = new, 0
	end
	Panels.onRefresh(function()
		local y = 0
		for _, shelf in SHELVES do
			local one = shelves[shelf.id]
			one.Visible = shelf.id ~= "Under" or Worlds.knows(stat("Top"))
			if one.Visible then
				one.Position = UDim2.fromOffset(0, y)
				y += 28 + math.ceil(places[shelf.id] / 5) * 152
			end
		end
		page.CanvasSize = UDim2.fromOffset(0, y)
	end)
	places.Endless = 5
	buildEndless(shelves.Endless)
	for i, item in Items.Cash do
		local row = if item.kind == "Title" then "Title" elseif item.under then "Under" elseif item.ultimates then "Ultimate" elseif item.rebirths then "Rebirth" elseif item.look then "Special" else "Color"
		places[row] += 1
		local place = places[row] - 1
		local new = card("Card" .. i, place % 5 + 1, 22 + place // 5 * 152, item.color, shelves[row])
		if item.kind == "Style" then
			new.name.Text = string.gsub(item.name, " Aura", "")
			for ring = 3, 1, -1 do -- a soft glowing ball
				local ball = Ui.frame("Ball", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(16 * ring + 8, 16 * ring + 8), Vector2.new(0.5, 0.5), new.picture)
				ball.BackgroundColor3 = item.color:Lerp(Ui.White, if ring == 1 then 0.6 else 0)
				ball.BackgroundTransparency = if ring == 3 then 0.65 elseif ring == 2 then 0.2 else 0
				Ui.round(ball, 40)
			end
			local look = if item.look then LOOKS[item.look] else nil
			for n = 1, if look then look.count else 0 do
				local one = look :: { count: number, wide: number, tall: number, corner: number, out: number }
				local angle = if item.look == "Crown" then -math.pi / 2 + (n - 3) * 0.42 else n / one.count * math.pi * 2 - 0.6
				local bit = Ui.frame("Look", UDim2.new(0.5, math.cos(angle) * one.out, 0.5, math.sin(angle) * one.out), UDim2.fromOffset(one.wide, one.tall), Vector2.new(0.5, 0.5), new.picture)
				bit.BackgroundColor3 = item.color:Lerp(Ui.White, if n % 2 == 0 then 0.55 else 0.15)
				bit.BackgroundTransparency = 0
				bit.Rotation = if item.look == "Crown" then (n - 3) * 14 elseif item.look == "Lanterns" then 0 elseif item.look == "Koi" then 90 + math.deg(angle) else math.deg(angle)
				bit.ZIndex = 3
				Ui.round(bit, one.corner)
				Ui.outline(bit, Ui.Panel)
			end
		else
			new.name.Visible = false
			new.line.Visible = false
			new.picture.Size = UDim2.new(1, -12, 0, 104)
			local title = Ui.label("Title", UDim2.fromOffset(4, 0), UDim2.new(1, -8, 1, 0), 18, new.picture)
			title.TextWrapped = true
			title.Text = item.name
			title.TextColor3 = item.color:Lerp(Ui.White, 0.25)
		end
		new.line.Text = if item.look then "Everyone sees it" else "Aura color"
		new.button.Activated:Connect(function()
			itemRemote:FireServer(item.id)
		end)
		Panels.onRefresh(function()
			local wearing = player:GetAttribute(item.kind) == item.id
			if wearing then
				setTag(new.tag, "WEARING", Ui.Green)
			elseif item.rebirths and stat("Top") < item.rebirths then
				setTag(new.tag, `REBIRTH {item.rebirths}`, Ui.Panel)
			elseif item.ultimates and stat("Ultimates") < item.ultimates then
				setTag(new.tag, `ULTIMATE {item.ultimates}`, Ui.Panel)
			elseif item.won and not Panels.has("Owned", item.id) then
				setTag(new.tag, item.won, Ui.Panel)
			elseif item.rebirths or item.ultimates or Panels.has("Owned", item.id) then
				setTag(new.tag, "WEAR", Ui.Blue)
			else
				setTag(new.tag, Stats.format(item.price) .. " Ryo", Ui.Gold)
			end
			Ui.outline(new.button, if wearing then Ui.Green else RIM)
		end)
	end
end

-- Robux items stay hidden until their ids are set, except in Studio.
type RobuxItem = { key: string, name: string, about: string, pass: boolean, robux: number, line: Items.Line?, gives: { string }? }
local ICONS = { StarterBundle = "Bundle", HeroBundle = "Chest", Vip = "Crown", DoubleStrength = "Dumbbell", DoubleStamina = "Shoe", DoubleAura = "Spark", DoubleRyo = "Coins", DoubleKeys = "Key", AutoTrain = "Auto", PetNova = "Star", BigJar = "Jar", Boost = "Rocket", CashSmall = "Coin", CashBig = "Pile" }

-- The cheapest come first.
local function robuxItems(): { RobuxItem }
	local list: { RobuxItem } = {}
	for _, pass in Items.Passes do
		if (pass.id ~= 0 or RunService:IsStudio()) and (not pass.line or pass.times == 2) then -- one card for all the steps
			table.insert(list, { key = pass.key, name = pass.name, about = pass.about, pass = true, robux = pass.robux, line = pass.line, gives = pass.gives })
		end
	end
	for _, product in Items.Products do
		if not product.crate and not product.spins and (product.id ~= 0 or RunService:IsStudio()) then -- crates and spins have their own pages
			table.insert(list, { key = product.key, name = product.name, about = product.about, pass = false, robux = product.robux, line = nil })
		end
	end
	table.sort(list, function(a: RobuxItem, b: RobuxItem): boolean
		return a.robux < b.robux
	end)
	return list
end

local function buildRobux(whole: Frame, robux: { RobuxItem })
	local page = Instance.new("ScrollingFrame")
	page.Name = "List"
	page.Size = UDim2.new(1, 0, 1, -8)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 6
	page.CanvasSize = UDim2.fromOffset(0, math.ceil(#robux / 3) * 122 + 48)
	page.Parent = whole
	local thanks = Ui.label("Thanks", UDim2.fromOffset(20, math.ceil(#robux / 3) * 122 + 8), UDim2.fromOffset(580, 30), 15, page)
	thanks.TextColor3 = Ui.Gold
	thanks.Text = "Your first purchase each week also brings that week's thank-you spirit"
	for i, item in robux do
		local column, row = (i - 1) % 3, (i - 1) // 3
		local button = Ui.button("Card" .. i, UDim2.fromOffset(20 + column * 196, 4 + row * 122), UDim2.fromOffset(188, 114), Vector2.zero, CARD_COLOR, page)
		button.Text = ""
		Ui.outline(button, RIM)
		Icons.draw(ICONS[item.key] or "Gift", UDim2.fromOffset(27, 26), 34, button)
		local name = Ui.label("Name", UDim2.fromOffset(48, 8), UDim2.new(1, -54, 0, 34), 17, button)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Text = item.name
		local about = Ui.label("About", UDim2.fromOffset(12, 44), UDim2.new(1, -24, 0, 32), 13, button)
		about.TextXAlignment = Enum.TextXAlignment.Left
		about.TextWrapped = true
		about.TextColor3 = SOFT
		about.Text = item.about
		local tag = Ui.label("Tag", UDim2.fromOffset(10, 82), UDim2.new(1, -20, 0, 24), 15, button)
		tag.BackgroundTransparency = 0
		Ui.round(tag, 12)
		button.Activated:Connect(function()
			local step = if item.line then Items.next(item.line, Panels.pass) else nil
			local key = if step then step.key else item.key
			if Sale.open(key) then
				buyRemote:FireServer(key)
			end
		end)
		Panels.onRefresh(function()
			local step = if item.line then Items.next(item.line, Panels.pass) else nil
			if item.line == "Keys" and player:GetAttribute("MayBuyRandom") ~= true then
				setTag(tag, "NOT IN YOUR REGION", Ui.Panel)
			elseif step then
				name.Text, about.Text = step.name, step.about
				setTag(tag, Sale.tag(step.key, step.robux), if Sale.open(step.key) then ROBUX else Ui.Panel)
			elseif item.gives and not Items.bundleOpen(item.gives :: { string }, Panels.pass) and player:GetAttribute(item.key) ~= true then
				setTag(tag, "YOU HAVE PART OF IT", Ui.Panel)
			elseif item.line or (item.pass and player:GetAttribute(item.key) == true) then
				setTag(tag, "OWNED ✓", Ui.Green)
			else
				setTag(tag, Sale.tag(item.key, item.robux), if Sale.open(item.key) then ROBUX else Ui.Panel)
			end
		end)
	end
end

local function buildFree(page: Frame)
	heading("TIME PRIZES", 0, Ui.Orange, page)
	for i, gift in Config.Gifts do
		local button = Ui.button("Gift" .. i, UDim2.fromOffset(20 + (i - 1) * 147, 24), UDim2.fromOffset(139, 124), Vector2.zero, CARD_COLOR, page)
		button.Text = ""
		Icons.draw("Gift", UDim2.new(0.5, 0, 0, 32), 46, button)
		Ui.label("Prize", UDim2.fromOffset(0, 56), UDim2.new(1, 0, 0, 24), 18, button).Text = `{gift.cash} Ryo`
		local tag = Ui.label("Tag", UDim2.fromOffset(10, 90), UDim2.new(1, -20, 0, 26), 15, button)
		tag.BackgroundTransparency = 0
		Ui.round(tag, 13)
		button.Activated:Connect(function()
			giftRemote:FireServer()
		end)
		Panels.onRefresh(function()
			local opened = stat("Gifts")
			local left = math.max(0, gift.minutes * 60 - (os.clock() - joined))
			local ready = i == opened + 1 and left == 0
			if i <= opened then
				setTag(tag, "OPENED ✓", CARD_COLOR)
			elseif left == 0 then
				setTag(tag, "OPEN", Ui.Red)
			else
				setTag(tag, string.format("%d:%02d", left // 60, left % 60), Ui.Panel)
			end
			Ui.outline(button, if ready then Ui.Red else RIM)
		end)
	end

	heading("CODES", 162, Ui.Orange, page)
	local box = Instance.new("TextBox")
	box.Name = "Code"
	box.Position = UDim2.fromOffset(20, 186)
	box.Size = UDim2.fromOffset(400, 52)
	box.BackgroundColor3 = Panels.Card
	box.TextColor3 = Ui.White
	box.FontFace = Ui.Font
	box.TextSize = 22
	box.Text = ""
	box.Parent = page
	Ui.round(box, 10)
	Panels.onRefresh(function()
		box.PlaceholderText = if stat("TourCode") == 0 then "Type your free code: TRAINEE" else "Got another code?"
	end)
	local redeem = Ui.button("Redeem", UDim2.fromOffset(432, 186), UDim2.fromOffset(168, 52), Vector2.zero, Ui.Green, page)
	redeem.Text = "REDEEM"
	redeem.Activated:Connect(function()
		if box.Text ~= "" then
			codeRemote:FireServer(box.Text)
			box.Text = ""
		end
	end)

	heading("MORE", 252, Ui.Orange, page)
	local more = Ui.button("More", UDim2.fromOffset(20, 276), UDim2.fromOffset(400, 52), Vector2.zero, Ui.Orange, page)
	more.Text = "LANTERNS, EGG AND FREE SPIN"
	more.TextSize = 18
	more.Activated:Connect(function()
		Panels.open("Rewards")
	end)
	local invite = Ui.button("Invite", UDim2.fromOffset(432, 276), UDim2.fromOffset(168, 52), Vector2.zero, Ui.Blue, page)
	invite.Text = "INVITE"
	invite.Activated:Connect(function()
		Menus.invite()
	end)
end

local function buildShop(gui: Instance)
	local frame = panel("Shop", "SHOP", 500, gui)
	local robux = robuxItems()
	local pages: { [string]: Frame } = {}
	local tabs: { [string]: TextButton } = {}
	local names = if #robux > 0 then { "Free", "Crates", "Items", "Robux" } else { "Free", "Crates", "Items" }
	local width = (588 - 8 * #names) / #names
	for i, name in names do
		local page = Ui.frame(name, UDim2.fromOffset(0, 114), UDim2.new(1, 0, 1, -114), Vector2.zero, frame)
		page.BackgroundTransparency = 1
		pages[name] = page
		local tab =
			Ui.button(name .. "Tab", UDim2.fromOffset(20 + (i - 1) * (width + 8), 60), UDim2.fromOffset(width, 40), Vector2.zero, Ui.Orange, frame)
		tab.TextSize = 18
		tab.Activated:Connect(function()
			showPage(name)
		end)
		tabs[name] = tab
	end
	tabs.Items.Text = "ITEMS"
	tabs.Crates.Text = "CRATES"
	Crates.page(pages.Crates)
	tabs.Free.Text = "FREE PRIZES"
	if tabs.Robux then
		tabs.Robux.Text = "ROBUX"
		buildRobux(pages.Robux, robux)
	end
	buildItems(pages.Items)
	buildFree(pages.Free)
	showPage = function(chosen: string)
		for name, page in pages do
			page.Visible = name == chosen
			-- Free prizes are always red, so nobody misses them.
			tabs[name].BackgroundColor3 = if name == "Free" then Ui.Red elseif name == chosen then Ui.Orange else CARD_COLOR
			Ui.outline(tabs[name], if name == chosen then Ui.White else RIM).Thickness = if name == chosen then 3 else 2
		end
		Panels.refresh()
	end
	showPage("Free")
end

-- Everything about rebirth: what it takes, what you lose, and what you get
local function buildRebirth(gui: Instance)
	local frame = panel("Rebirth", "REBIRTH", 536, gui)

	-- Left: your spirit tree, growing with both stats
	local left = Ui.frame("Left", UDim2.fromOffset(18, 58), UDim2.fromOffset(232, 306), Vector2.zero, frame)
	left.BackgroundTransparency = 0
	left.BackgroundColor3 = Ui.White
	Ui.round(left, 16)
	Lettering.shade(left, {
		{ at = 0, color = Color3.fromRGB(64, 48, 118) },
		{ at = 0.62, color = Color3.fromRGB(212, 106, 124) },
		{ at = 1, color = Color3.fromRGB(255, 184, 110) },
	})
	Ui.outline(left, Ui.Rim)
	local spot = Ui.frame("Tree", UDim2.new(0.5, 0, 0, 10), UDim2.fromOffset(200, 200), Vector2.new(0.5, 0), left)
	spot.BackgroundTransparency = 1
	local grow = Lanterns.Pictures.Rebirth(spot)
	local strengthFill, strengthText = Chrome.bar("NeedStrength", UDim2.fromOffset(12, 222), UDim2.fromOffset(208, 32), Ui.Red, Color3.fromRGB(170, 30, 36), left)
	local staminaFill, staminaText = Chrome.bar("NeedStamina", UDim2.fromOffset(12, 262), UDim2.fromOffset(208, 32), Ui.Blue, Color3.fromRGB(20, 84, 190), left)

	-- Right: the multiplier you're on, the one you'd get, and what else comes with it
	local now = Ui.label("NowTitle", UDim2.fromOffset(266, 58), UDim2.fromOffset(150, 22), 15, frame)
	now.Text = "YOU'RE ON"
	local next = Ui.label("NextTitle", UDim2.fromOffset(456, 58), UDim2.fromOffset(150, 22), 15, frame)
	next.Text = "NEXT"
	next.TextColor3 = Ui.Gold
	local setNow = Chrome.line("Now", UDim2.fromOffset(262, 80), UDim2.fromOffset(158, 62), 46, frame)
	local setNext = Chrome.line("Next", UDim2.fromOffset(452, 80), UDim2.fromOffset(158, 62), 46, frame)
	local arrow = Ui.label("Arrow", UDim2.fromOffset(416, 86), UDim2.fromOffset(40, 50), 34, frame)
	arrow.Text = "➜"
	arrow.TextColor3 = Ui.Gold
	local about = Ui.label("About", UDim2.fromOffset(262, 142), UDim2.fromOffset(348, 22), 15, frame)
	about.Text = "strength, stamina and aura, forever"
	about.TextColor3 = SOFT
	local rows: { { frame: Frame, name: TextLabel, about: TextLabel } } = {}
	for i = 1, 2 do
		local row = Ui.frame("Prize" .. i, UDim2.fromOffset(266, 172 + (i - 1) * 68), UDim2.fromOffset(340, 60), Vector2.zero, frame)
		row.BackgroundTransparency = 0
		row.BackgroundColor3 = CARD_COLOR
		Ui.round(row, 12)
		Ui.outline(row, RIM)
		Icons.draw(if i == 1 then "Spark" else "Warp", UDim2.fromOffset(32, 30), 40, row)
		local name = Ui.label("Name", UDim2.fromOffset(64, 7), UDim2.new(1, -72, 0, 24), 18, row)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local words = Ui.label("About", UDim2.fromOffset(64, 31), UDim2.new(1, -72, 0, 20), 14, row)
		words.TextXAlignment = Enum.TextXAlignment.Left
		words.TextColor3 = SOFT
		rows[i] = { frame = row, name = name, about = words }
	end
	local cost = Ui.label("Cost", UDim2.fromOffset(266, 310), UDim2.fromOffset(340, 52), 14, frame)
	cost.TextWrapped = true
	cost.Text = "Strength and stamina start again from 0. You keep your aura, Ryo, spirits, items and powers."
	cost.TextColor3 = SOFT

	local go = Ui.button("Button", UDim2.new(0.5, 0, 0, 376), UDim2.fromOffset(588, 56), Vector2.new(0.5, 0), Ui.Orange, frame)
	go.TextSize = 24
	go.Activated:Connect(function()
		if Stats.canRebirth(stat("Strength"), stat("Stamina"), stat("Rebirths"), stat("Ultimates")) then
			rebirthRemote:FireServer()
			frame.Visible = false
		end
	end)

	-- The bigger step, in its own strip, so nobody mixes the two up
	local strip = Ui.frame("Ultimate", UDim2.new(0.5, 0, 0, 444), UDim2.fromOffset(588, 76), Vector2.new(0.5, 0), frame)
	strip.BackgroundTransparency, strip.BackgroundColor3 = 0, Ui.White
	Ui.round(strip, 14)
	Lettering.shade(strip, { { at = 0, color = Color3.fromRGB(96, 26, 52) }, { at = 1, color = Color3.fromRGB(40, 22, 66) } })
	Ui.outline(strip, Ui.Gold)
	local grand = Ui.label("Title", UDim2.fromOffset(16, 8), UDim2.fromOffset(360, 24), 19, strip)
	grand.TextXAlignment, grand.TextColor3 = Enum.TextXAlignment.Left, Ui.Gold
	local grandAbout = Ui.label("About", UDim2.fromOffset(16, 32), UDim2.fromOffset(366, 38), 14, strip)
	grandAbout.TextXAlignment, grandAbout.TextWrapped = Enum.TextXAlignment.Left, true
	local leap = Ui.button("Leap", UDim2.new(1, -12, 0.5, 0), UDim2.fromOffset(184, 54), Vector2.new(1, 0.5), Ui.Red, strip)
	leap.TextSize = 18
	local sure = 0
	leap.Activated:Connect(function()
		if stat("Rebirths") < Stats.ultimateNeed(stat("Ultimates")) then
			return
		elseif os.clock() > sure then
			sure = os.clock() + 5
			Panels.refresh()
		else
			sure = 0
			rebirthRemote:FireServer(true)
			frame.Visible = false
		end
	end)
	Panels.onRefresh(function()
		local done = stat("Ultimates")
		local need = Stats.ultimateNeed(done)
		local ready = stat("Rebirths") >= need
		local prize = nil
		for _, one in Config.Ultimates do
			if one.rebirths == done + 1 then
				prize = one.name
			end
		end
		grand.Text = `ULTIMATE REBIRTH {done + 1}:  {Config.UltimateMultiplier}x all training`
		grandAbout.Text = if ready and os.clock() < sure
			then "Rebirths, strength and stamina go back to 0. Aura, Ryo, spirits, auras, powers, islands and everything you bought stay yours."
			elseif prize then `Brings {prize}. Rebirths start again from 0. Everything you unlocked stays.`
			else "Rebirths start again from 0. Everything you unlocked stays."
		leap.Text = if not ready then `REBIRTHS {stat("Rebirths")}/{need}` elseif os.clock() < sure then "TAP AGAIN" else "GO ULTIMATE"
		Panels.dim(leap, not ready, Ui.Red)
	end)
	Panels.onRefresh(function()
		local strength, stamina, rebirths = stat("Strength"), stat("Stamina"), stat("Rebirths")
		local ultimates = stat("Ultimates")
		local need = Stats.rebirthNeed(rebirths, ultimates)
		local function progress(name: string, value: number, fill: Frame, text: TextLabel)
			fill.Size = UDim2.fromScale(math.clamp(value / need, 0, 1), 1)
			text.Text = `{name} {Stats.format(math.min(value, need))} / {Stats.format(need)}{if value >= need then "  ✓" else ""}`
		end
		progress("Strength", strength, strengthFill, strengthText)
		progress("Stamina", stamina, staminaFill, staminaText)
		local grown = (math.min(strength, need) + math.min(stamina, need)) / (need * 2)
		grow(rebirths + math.min(grown, 0.99))
		setNow(Reborn.words(Stats.multiplier(rebirths, ultimates)))
		setNext(Reborn.words(Stats.multiplier(rebirths + 1, ultimates)))

		local prizes = {}
		for _, perk in Config.Perks do
			if perk.rebirths == rebirths + 1 and stat("Top") <= rebirths then
				table.insert(prizes, { perk.name, perk.how })
			end
		end
		for _, arena in Config.Arenas do
			if arena.rebirths == rebirths + 1 and stat("Top") <= rebirths then
				local trial = Trials.at(arena.zone)
				table.insert(prizes, { `{arena.name} gets built`, `{if trial then `Play {trial.name}, and ` else ""}{arena.bonus}x aura there` })
			end
		end
		if stat("Top") > rebirths then
			table.insert(prizes, { `{Config.RebirthMultiplier}x more training`, `Your best is rebirth {stat("Top")}. Everything it opened is still open` })
		elseif rebirths + 1 >= 5 then
			table.insert(prizes, { "New aura colors", "A color mix nobody has before this rebirth" })
		end
		for i, row in rows do
			local prize = prizes[i]
			row.frame.Visible = prize ~= nil
			if prize then
				row.name.Text, row.about.Text = prize[1], prize[2]
			end
		end
		local ready = Stats.canRebirth(strength, stamina, rebirths, ultimates)
		go.Text = if ready then "REBIRTH NOW" else `KEEP TRAINING   {math.floor(grown * 100)}%`
		Panels.dim(go, not ready, Ui.Red)
	end)
end

-- Kairo's three missions for today
local function buildMissions(gui: Instance, tour: () -> ())
	local frame = panel("Missions", "MISSIONS", 516, gui)
	local story = Ui.frame("Story", UDim2.fromOffset(20, 60), UDim2.fromOffset(580, 62), Vector2.zero, frame)
	story.BackgroundTransparency = 0
	story.BackgroundColor3 = Color3.fromRGB(78, 46, 104)
	Ui.round(story, 12)
	Ui.outline(story, Ui.Rim)
	local chapterName = Ui.label("Title", UDim2.fromOffset(16, 7), UDim2.fromOffset(548, 24), 17, story)
	chapterName.TextXAlignment = Enum.TextXAlignment.Left
	chapterName.TextColor3 = Ui.Gold
	local chapterGoal = Ui.label("Goal", UDim2.fromOffset(16, 31), UDim2.fromOffset(548, 24), 17, story)
	chapterGoal.TextXAlignment = Enum.TextXAlignment.Left
	Panels.onRefresh(function()
		local number = stat("Chapter") + 1
		local chapter = Story.Chapters[number]
		chapterName.Text = if chapter then `STORY {number}/{Story.Last}: {chapter.title}` else "STORY: THE TREE IN BLOOM"
		chapterGoal.Text = if chapter then `{chapter.goal}   +{chapter.cash} Ryo, 1 key` else "You beat the Hush. How high does the echo go?"
	end)
	for i = 1, Missions.Count do
		local y = 132 + (i - 1) * 76
		local row = Ui.frame("Mission" .. i, UDim2.fromOffset(20, y), UDim2.fromOffset(580, 66), Vector2.zero, frame)
		row.BackgroundColor3 = Panels.Card
		local text = Ui.label("Text", UDim2.fromOffset(16, 8), UDim2.fromOffset(420, 26), 18, row)
		text.TextXAlignment = Enum.TextXAlignment.Left
		local back = Ui.frame("Back", UDim2.fromOffset(16, 42), UDim2.fromOffset(420, 12), Vector2.zero, row)
		local fill = Ui.frame("Fill", UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), Vector2.zero, back)
		fill.BackgroundColor3 = Ui.Green
		fill.BackgroundTransparency = 0
		local prize = Ui.label("Prize", UDim2.fromOffset(446, 0), UDim2.new(1, -456, 1, 0), 17, row)
		Panels.onRefresh(function()
			local mission = Missions.today(stat("MissionDay"))[i]
			local count = stat("Mission" .. i)
			local done = count >= mission.need
			text.Text = mission.text
			fill.Size = UDim2.fromScale(math.clamp(count / mission.need, 0, 1), 1)
			prize.Text = if done
				then "DONE ✓"
				elseif mission.stat == "timePlayed" then `{count // 60}/{mission.need // 60} min\n+{Missions.Reward} Ryo, 1 key`
				else `{Stats.format(count)}/{mission.need}\n+{Missions.Reward} Ryo, 1 key`
			prize.TextColor3 = if done then Ui.Green else Ui.Gold
		end)
	end
	local all = Ui.label("All", UDim2.fromOffset(20, 362), UDim2.new(1, -40, 0, 82), 16, frame)
	all.TextColor3 = Ui.Gold
	all.TextWrapped = true
	Panels.onRefresh(function()
		if stat("MissionsDone") < Missions.Count then
			all.Text = `Finish all {Missions.Count} for +{Missions.AllReward} Ryo and {Missions.AllBoostMinutes} minutes of 2x. Then Kairo keeps finding more!`
			return
		end
		local done = stat("ExtraDone")
		local extra = Missions.extra(stat("MissionDay"), done)
		local count = stat("ExtraCount")
		local progress = if extra.stat == "timePlayed" then `{count // 60}/{extra.need // 60} min` else `{count}/{extra.need}`
		all.Text = `EXTRA MISSION {done + 1}\n{extra.text}: {progress}\n+{Missions.ExtraReward} Ryo, and a key every {Missions.ExtraKeyEvery}`
	end)
	local again = Ui.button("Tour", UDim2.new(0.5, 0, 1, -18), UDim2.fromOffset(300, 50), Vector2.new(0.5, 1), Ui.Blue, frame)
	again.Text = "TAKE THE TOUR"
	again.TextSize = 18
	again.Activated:Connect(function()
		frame.Visible = false
		tour()
	end)
end

-- A little map of the islands. Tap one to appear there.
local function buildWarp(gui: Instance)
	local frame = panel("Warp", "TELEPORT", 474, gui)
	local sea = Ui.frame("Map", UDim2.fromOffset(16, 56), UDim2.fromOffset(588, 402), Vector2.zero, frame)
	sea.BackgroundTransparency = 0
	sea.BackgroundColor3 = Ui.White
	Lettering.shade(sea, {
		{ at = 0, color = Color3.fromRGB(74, 58, 122) },
		{ at = 0.6, color = Color3.fromRGB(190, 96, 104) },
		{ at = 1, color = Color3.fromRGB(240, 156, 92) },
	})
	Ui.outline(sea, Ui.Rim)
	-- The outer islands are drawn closer in, so the middle has room.
	local function spot(x: number, z: number): Vector2
		return Vector2.new(294 + math.sign(x) * 248 * (math.abs(x) / 306) ^ 0.75, 64 + (z + 100) * 0.87)
	end
	for _, place in Skills.Places do -- bridges
		if place.rebirths == 0 and place.name ~= "Start" then
			local from = Skills.Places[1]
			for _, other in Skills.Places do
				if other.name == place.from then
					from = other
				end
			end
			local a, b = spot(from.x, from.z), if place.drawn then place.drawn else spot(place.x, place.z)
			local gap = b - a
			local bridge = Ui.frame("Bridge", UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2), UDim2.fromOffset(gap.Magnitude, 5), Vector2.new(0.5, 0.5), sea)
			bridge.BackgroundColor3 = Color3.fromRGB(255, 226, 180)
			bridge.BackgroundTransparency = 0.55
			bridge.Rotation = math.deg(math.atan2(gap.Y, gap.X))
		end
	end
	for number, place in Skills.Places do
		local at = if place.drawn then place.drawn else spot(place.x, place.z)
		local button = Ui.button("Place" .. number, UDim2.fromOffset(at.X, at.Y), UDim2.fromOffset(74, 42), Vector2.new(0.5, 0.5), Ui.Panel, sea)
		button.TextSize = 12
		button.TextWrapped = true
		button.Activated:Connect(function()
			if stat("Top") >= place.rebirths then
				warpRemote:FireServer(number)
				frame.Visible = false
			end
		end)
		Panels.onRefresh(function()
			local open = stat("Top") >= place.rebirths
			button.Text = if open then place.name else `{place.name}\nRebirth {place.rebirths}`
			Panels.dim(button, not open, Ui.Blue)
			Ui.outline(button, if open then Ui.Orange else Ui.Rim)
		end)
	end
end

-- Everything there is to look up later: your powers, and how the game works
local TIPS = {
	{ "Strength", "Iron Gym. Pop bubbles fast for up to 3x. Your blasts hit harder." },
	{ "Stamina", "Stamina Track. Dodge runners for up to 3x. You sprint longer and take more hits." },
	{ "Aura", "Stand still to meditate. The Aura Plaza and rebirth islands pay more." },
	{ "Fights", "The Brawl Yard trains all three stats. BATTLE has aura battles, the tower and the boss." },
	{ "Duels", "Stand near a player and press DUEL, or pick one from the BATTLE menu." },
	{ "Rebirth", "Resets strength and stamina for faster training. There's always another one." },
	{ "Bosses", "Five of them take turns waking up. The element bosses drop their own spirits." },
	{ "Spirits", "Find, win, hatch or fuse them. Wild ones live in the Whisper Grove and wander the islands." },
	{ "Level up", "Spirits you have out level up by themselves while you train and win fights." },
	{ "Rewards", "A lantern, an egg and a free spin every day. Missions, bosses and the tower give keys." },
	{ "AFK Island", "Stand there to keep earning. Away from the game, your spirit jar fills at half speed." },
	{ "Aura Storm", "Every 10 minutes, everyone earns double aura for a minute." },
	{ "Disasters", "After your first rebirth, one hits every 10 minutes. Survive it for a training bonus." },
	{ "Every day", "Each day of the week has its own bonus. Sunday is Boss Day." },
	{ "Every week", "Finish in the top 50 of a weekly board for a spirit that never comes back." },
	{ "Endless", "Past 50,000 aura there's a new aura to wear every 10,000. It never ends." },
}
local function buildGuide(gui: Instance)
	local frame = panel("Guide", "GUIDE", 500, gui)
	local pages: { [string]: Frame } = {}
	local tabs: { [string]: TextButton } = {}
	local function show(name: string)
		for other, page in pages do
			page.Visible = other == name
			tabs[other].BackgroundColor3 = if other == name then Ui.Orange else Ui.Panel
		end
	end
	for i, name in { "Powers", "How to play" } do
		local page = Ui.frame(name, UDim2.fromOffset(0, 104), UDim2.new(1, 0, 1, -104), Vector2.zero, frame)
		page.BackgroundTransparency = 1
		local tab = Ui.button("Tab" .. i, UDim2.fromOffset(20 + (i - 1) * 296, 56), UDim2.fromOffset(284, 38), Vector2.zero, Ui.Panel, frame)
		tab.Text = string.upper(name)
		tab.TextSize = 17
		tab.Activated:Connect(function()
			show(name)
		end)
		pages[name], tabs[name] = page, tab
	end
	for i, skill in Skills.List do
		local column, row = (i - 1) % 2, (i - 1) // 2
		local card = Ui.frame(skill.id, UDim2.fromOffset(20 + column * 296, 6 + row * 94), UDim2.fromOffset(284, 86), Vector2.zero, pages.Powers)
		card.BackgroundColor3 = Panels.Card
		local icon = Icons.draw(skill.icon, UDim2.new(0, 33, 0.5, 0), 44, card)
		local title = Ui.label("Title", UDim2.fromOffset(62, 8), UDim2.new(1, -70, 0, 20), 17, card)
		title.Text = skill.name
		local how = Ui.label("How", UDim2.fromOffset(62, 28), UDim2.new(1, -70, 0, 18), 14, card)
		local about = Ui.label("About", UDim2.fromOffset(62, 46), UDim2.new(1, -70, 0, 34), 13, card)
		about.Text = skill.about
		about.TextWrapped = true
		for _, line in { title, how, about } do
			line.TextXAlignment = Enum.TextXAlignment.Left
		end
		local faded = false
		Panels.onRefresh(function()
			local has = Skills.has(skill, stat("Aura"), stat("Top"))
			local coming = Skills.next(stat("Aura")) == skill
			how.Text = if has
				then (if UserInputService.TouchEnabled then skill.touch else skill.key)
				else `{if coming then "NEXT" else "Unlocks"}: {Skills.need(skill)}`
			how.TextColor3 = if has then Ui.Green else Ui.Gold
			if faded ~= not has then
				faded = not has
				Icons.fade(icon, if has then 0 else 0.4)
			end
			Ui.outline(card, if coming then Ui.Gold elseif has then Ui.Green else Ui.Rim).Transparency = 0
		end)
	end
	local tips = Instance.new("ScrollingFrame")
	tips.Name = "Tips"
	tips.Size = UDim2.new(1, 0, 1, -10)
	tips.BackgroundTransparency = 1
	tips.BorderSizePixel = 0
	tips.ScrollBarThickness = 6
	tips.CanvasSize = UDim2.fromOffset(0, #TIPS * 38 + 6)
	tips.Parent = pages["How to play"]
	for i, tip in TIPS do
		local y = 2 + (i - 1) * 38
		local name = Ui.label("Name" .. i, UDim2.fromOffset(20, y), UDim2.fromOffset(110, 36), 16, tips)
		name.Text = tip[1]
		name.TextColor3 = Ui.Orange
		local line = Ui.label("Tip" .. i, UDim2.fromOffset(134, y), UDim2.fromOffset(456, 36), 14, tips)
		line.Text = tip[2]
		line.TextWrapped = true
		name.TextXAlignment, line.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Left
	end
	show("Powers")
end

-- Only opens in Roblox Studio. The server ignores these in the published game.
local TESTS = {
	{ "Aura", "+1,000 AURA" },
	{ "Ryo", "+5,000 RYO" },
	{ "Gym", "+1,000 STRENGTH & STAMINA" },
	{ "PetLevel", "PET: 5 LEVELS UP" },
	{ "Powers", "UNLOCK ALL POWERS" },
	{ "Pets", "UNLOCK ALL PETS" },
	{ "Rebirth", "GET READY TO REBIRTH" },
	{ "Ultimate", "GET READY TO GO ULTIMATE" },
	{ "Boss", "WAKE THE NEXT BOSS" },
	{ "Wild", "CALL A WILD SPIRIT" },
	{ "Keys", "+10 KEYS" },
	{ "Under", "5 REBIRTHS" },
	{ "NextDay", "SKIP TO TOMORROW" },
	{ "Jar", "4 HOURS AWAY" },
	{ "Spins", "+5 WHEEL SPINS" },
	{ "Disaster", "START A DISASTER" },
	{ "Unwriter", "UNDER: CALL THE UNWRITER" },
	{ "LastFight", "UNDER: THE LAST FIGHT" },
	{ "NoPasses", "OWN NO PASSES: ON / OFF" },
	{ "Replay", "REPLAY THE OPENING" },
	{ "Reset", "BE A NEW PLAYER" },
}
local function buildTest(gui: Instance)
	local frame = panel("Tests", "TEST MENU", 112 + math.ceil(#TESTS / 2) * 43, gui)
	for i, test in TESTS do
		local column, row = (i - 1) % 2, (i - 1) // 2
		local button = Ui.button(test[1], UDim2.fromOffset(20 + column * 296, 56 + row * 43), UDim2.fromOffset(284, 38), Vector2.zero, Ui.Panel, frame)
		button.Text = test[2]
		button.TextSize = 17
		button.Activated:Connect(function()
			testRemote:FireServer(test[1])
			if test[1] == "Replay" or test[1] == "Reset" then
				frame.Visible = false
			end
		end)
	end
	local note = Ui.label("Note", UDim2.fromOffset(20, 62 + math.ceil(#TESTS / 2) * 43), UDim2.new(1, -40, 0, 40), 14, frame)
	note.Text = "Only in Roblox Studio. Players never see this. Nothing here is saved: press Play again to get your real progress back."
	note.TextWrapped = true
end

-- Things you set once and forget. toggles turn sound on and off, and say which it is now.
-- Opens Roblox's own feedback form. Whoever made the game reads what's sent on
-- the Creator Dashboard, and Roblox checks it for bad words.
-- Returns false if it can't open right now.
function Menus.feedback(): boolean
	return (pcall(function()
		SocialService:PromptFeedbackSubmissionAsync()
	end))
end

local function buildSettings(gui: Instance, music: () -> boolean, voice: () -> boolean)
	local frame = panel("Settings", "SETTINGS", 512, gui)
	local function row(name: string, i: number, press: () -> ()): TextButton
		local button = Ui.button(name, UDim2.fromOffset(20 + (i - 1) % 2 * 296, 60 + (i - 1) // 2 * 55), UDim2.fromOffset(284, 47), Vector2.zero, Ui.Panel, frame)
		button.TextSize = 17
		button.Activated:Connect(function()
			press()
		end)
		return button
	end
	local function show(button: TextButton, text: string, on: boolean)
		button.Text = `{text}: {if on then "ON" else "OFF"}`
		button.BackgroundColor3 = if on then Ui.Green:Lerp(Ui.Panel, 0.35) else Ui.Panel
	end

	-- One switch for everything you hear, and one for each kind
	type Sound = { text: string, toggle: () -> boolean, button: TextButton, on: boolean }
	local sounds: { Sound } = {}
	local all: TextButton
	local function anySound(): boolean
		for _, sound in sounds do
			if sound.on then
				return true
			end
		end
		return false
	end
	local function flip(sound: Sound)
		sound.on = sound.toggle()
		show(sound.button, sound.text, sound.on)
		show(all, "ALL SOUND", anySound())
	end
	local function setAll(on: boolean)
		for _, sound in sounds do
			if sound.on ~= on then
				flip(sound)
			end
		end
	end
	all = row("AllSound", 1, function()
		setAll(not anySound())
		hushRemote:FireServer("Sound", anySound())
	end)
	for i, sound in {
		{ name = "Music", text = "Music", toggle = music },
		{ name = "Voice", text = "Voices", toggle = voice },
		{ name = "Effects", text = "Sound effects", toggle = Sounds.toggle },
		{ name = "Nature", text = "Nature sounds", toggle = Nature.toggle },
	} do
		local new = { text = sound.text, toggle = sound.toggle, on = true } :: any
		new.button = row(sound.name, i + 2, function()
			flip(new)
		end)
		show(new.button, sound.text, true)
		table.insert(sounds, new)
	end
	show(all, "ALL SOUND", true)
	local vfx = row("Vfx", 2, function()
		Effects.set(not Effects.on())
		hushRemote:FireServer("Vfx", Effects.on())
	end)
	-- What you chose last time
	local restored = false
	local function restore()
		if player:GetAttribute("Loaded") and not restored then
			restored = true
			if stat("Muted") == 1 then
				setAll(false)
			end
			Effects.set(stat("NoVfx") == 0)
		end
	end
	player:GetAttributeChangedSignal("Loaded"):Connect(restore)
	restore()

	local tips = row("Tips", 7, function()
		hushRemote:FireServer("Tips")
	end)
	local chat = row("Chat", 8, function()
		hushRemote:FireServer("Chat")
	end)
	local duels = row("Duels", 9, function()
		hushRemote:FireServer("Duels")
	end)
	local trades = row("Trades", 10, function()
		hushRemote:FireServer("Trades")
	end)
	local invite = row("Invite", 11, function()
		Menus.invite()
	end)
	invite.Text = `INVITE A FRIEND: +{math.floor(Config.FriendBonus * 100 + 0.5)}%`
	invite.BackgroundColor3 = Ui.Blue
	row("Missions", 12, function()
		Panels.open("Missions")
	end).Text = "KAIRO'S MISSIONS"
	row("Ranks", 13, function()
		Panels.open("Ranks")
	end).Text = "LEADERBOARD"
	row("Guide", 14, function()
		Panels.open("Guide")
	end).Text = "GUIDE: HOW TO PLAY"
	local feedback: TextButton
	feedback = row("Feedback", 15, function()
		if not Menus.feedback() then
			feedback.Text = "ROBLOX CAN'T OPEN THE FORM NOW. TRY LATER"
			task.delay(4, function()
				feedback.Text = "LEAVE FEEDBACK"
			end)
		end
	end)
	feedback.Size = UDim2.fromOffset(580, 50)
	feedback.Text, feedback.TextSize, feedback.BackgroundColor3 = "LEAVE FEEDBACK", 21, Ui.Orange
	Panels.onRefresh(function()
		show(vfx, "VISUAL EFFECTS", Effects.on())
		show(duels, "Duel challenges", stat("NoDuels") == 0)
		show(trades, "Trade requests", stat("NoTrades") == 0)
		show(tips, "Reminders", stat("Quiet") == 0)
		show(chat, "My news in chat", stat("Hushed") == 0)
	end)
end

function Menus.build(gui: Instance, tour: () -> (), music: () -> boolean, voice: () -> boolean)
	buildSettings(gui, music, voice)
	Index.build(gui)
	Crates.build(gui)
	Season.build(gui)
	Treats.build(gui)
	Trades.build(gui)
	Ranks.build(gui)
	buildTest(gui)
	Duels.build(gui)
	buildWarp(gui)
	buildGuide(gui)
	buildMissions(gui, tour)
	buildBattle(gui)
	buildShop(gui)
	buildRebirth(gui)
	Panels.refresh()
end

return Menus
