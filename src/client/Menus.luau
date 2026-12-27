--!strict
-- The pop-up screens: battle, shop and rebirth. Only one is open at a time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local SocialService = game:GetService("SocialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Elements = require(Shared:WaitForChild("Elements"))
local Items = require(Shared:WaitForChild("Items"))
local Missions = require(Shared:WaitForChild("Missions"))
local Pets = require(Shared:WaitForChild("Pets"))
local Skills = require(Shared:WaitForChild("Skills"))
local Stats = require(Shared:WaitForChild("Stats"))
local Lettering = require(Shared:WaitForChild("Lettering"))
local Chrome = require(script.Parent.Chrome)
local PetBodies = require(script.Parent.Pets)
local Ui = require(script.Parent.Ui)

local CARD_COLOR = Color3.fromRGB(34, 46, 92)
local RIM = Color3.fromRGB(74, 92, 150) -- quiet edges, so the chosen card stands out
local SOFT = Color3.fromRGB(196, 208, 236) -- for the small print
local ROBUX = Color3.fromRGB(28, 140, 84)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local queueRemote = remotes:WaitForChild("Queue") :: RemoteEvent
local itemRemote = remotes:WaitForChild("Item") :: RemoteEvent
local buyRemote = remotes:WaitForChild("Buy") :: RemoteEvent
local giftRemote = remotes:WaitForChild("Gift") :: RemoteEvent
local codeRemote = remotes:WaitForChild("Code") :: RemoteEvent
local petRemote = remotes:WaitForChild("Pet") :: RemoteEvent
local elementRemote = remotes:WaitForChild("Element") :: RemoteEvent
local visitRemote = remotes:WaitForChild("VisitGuardian") :: RemoteEvent
local testRemote = remotes:WaitForChild("Test") :: RemoteEvent
local warpRemote = remotes:WaitForChild("Warp") :: RemoteEvent
local rebirthRemote = remotes:WaitForChild("Rebirth") :: RemoteEvent

local Menus = {}
local panels: { [string]: Frame } = {}
local refreshers: { () -> () } = {}
local joined = os.clock()
local showPage: (string) -> () = function() end

local function stat(name: string): number
	return player:GetAttribute(name) :: number? or 0
end

local function panel(name: string, title: string, height: number, gui: Instance): Frame
	local new = Ui.frame(name, UDim2.new(0.5, 0, 0.5, -30), UDim2.fromOffset(620, height), Vector2.new(0.5, 0.5), gui)
	new.BackgroundTransparency = 0.05
	new.ZIndex = 10
	new.Visible = false
	new.Active = true -- so taps on the panel don't also train
	Ui.outline(new, Ui.Rim).Thickness = 3
	Chrome.line("Title", UDim2.fromOffset(20, 4), UDim2.new(1, -40, 0, 46), 34, new)(title)
	local close = Ui.button("Close", UDim2.new(1, -10, 0, 10), UDim2.fromOffset(40, 40), Vector2.new(1, 0), Ui.Red, new)
	close.Text = "X"
	close.Activated:Connect(function()
		new.Visible = false
	end)
	panels[name] = new
	return new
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

function Menus.toggle(name: string)
	for other, frame in panels do
		frame.Visible = other == name and not frame.Visible
	end
	showPage("Free")
end

-- Is a menu open?
function Menus.isOpen(): boolean
	for _, frame in panels do
		if frame.Visible then
			return true
		end
	end
	return false
end

function Menus.open(name: string)
	Menus.close()
	Menus.toggle(name)
end

function Menus.close()
	for _, frame in panels do
		frame.Visible = false
	end
end

function Menus.refresh()
	for _, refresh in refreshers do
		refresh()
	end
end

local function buildBattle(gui: Instance)
	local frame = panel("Battle", "AURA BATTLES", 444, gui)
	local about = Ui.label("About", UDim2.fromOffset(20, 50), UDim2.new(1, -40, 0, 44), 16, frame)
	about.TextWrapped = true
	about.Text = "Beat the other team with your aura powers and win Ryo."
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
	prize.Text = `Win {Config.WinCash} Ryo, lose {Config.LoseCash} Ryo, +{Config.KnockoutCash} Ryo per knockout.\nMatches with no other players pay less.`
	table.insert(refreshers, function()
		for mode, button in buttons do
			button.Text = if player:GetAttribute("Queue") == mode then "LEAVE" else mode
		end
	end)

	local about2 = Ui.label("Element", UDim2.fromOffset(20, 258), UDim2.new(1, -40, 0, 24), 16, frame)
	for i, element in Elements.List do
		local button = Ui.button(element.id, UDim2.fromOffset(20 + (i - 1) * 147, 286), UDim2.fromOffset(139, 66), Vector2.zero, Ui.Panel, frame)
		button.TextSize = 16
		button.Text = `{element.icon}\n{element.name}`
		button.Activated:Connect(function()
			elementRemote:FireServer(element.id)
		end)
		table.insert(refreshers, function()
			local chosen = player:GetAttribute("Element") == element.id
			button.BackgroundColor3 = if chosen then element.color:Lerp(Ui.Panel, 0.3) else Ui.Panel
			Ui.outline(button, element.color).Thickness = if chosen then 4 else 2
		end)
	end
	table.insert(refreshers, function()
		local element = Elements.find(player:GetAttribute("Element") :: string? or "")
		about2.Text = if element then `{element.name}: {element.about}` else "Pick an element for your aura blasts"
	end)

	local guardian = Ui.button("Guardian", UDim2.fromOffset(20, 368), UDim2.fromOffset(580, 56), Vector2.zero, Ui.Orange, frame)
	guardian.TextSize = 19
	guardian.Activated:Connect(function()
		if Workspace:GetAttribute("GuardianUntil") then
			visitRemote:FireServer()
			frame.Visible = false
		end
	end)
	table.insert(refreshers, function()
		local awake = Workspace:GetAttribute("GuardianUntil") ~= nil
		local wait = math.max(0, math.ceil((Workspace:GetAttribute("GuardianAt") :: number? or 0) - Workspace:GetServerTimeNow()))
		guardian.Text = if awake
			then "FIGHT STONEHEART WITH EVERYONE!"
			else `The guardian Stoneheart wakes in {wait // 60}:{string.format("%02d", wait % 60)}`
		guardian.BackgroundTransparency = if awake then 0 else 0.6
	end)
end

-- A shop card: a picture, a name, one short line, and a button-like tag that
-- says what a tap does. Five fit in a row.
local CARD = Vector2.new(110, 146)
type Card = { button: TextButton, picture: Frame, name: TextLabel, line: TextLabel, tag: TextLabel }

local function card(name: string, column: number, y: number, accent: Color3, parent: Instance): Card
	local button = Ui.button(name, UDim2.fromOffset(20 + (column - 1) * (CARD.X + 7.5), y), UDim2.fromOffset(CARD.X, CARD.Y), Vector2.zero, CARD_COLOR, parent)
	button.Text = ""
	local picture = Ui.frame("Picture", UDim2.fromOffset(6, 6), UDim2.new(1, -12, 0, 72), Vector2.zero, button)
	picture.BackgroundTransparency = 0
	picture.BackgroundColor3 = accent:Lerp(Ui.Panel, 0.6)
	picture.Active = false
	local title = Ui.label("Name", UDim2.fromOffset(4, 80), UDim2.new(1, -8, 0, 20), 16, button)
	local line = Ui.label("Line", UDim2.fromOffset(4, 98), UDim2.new(1, -8, 0, 16), 13, button)
	line.TextColor3 = SOFT
	local tag = Ui.label("Tag", UDim2.fromOffset(8, 118), UDim2.new(1, -16, 0, 22), 13, button)
	tag.BackgroundTransparency = 0
	Ui.round(tag, 11)
	return { button = button, picture = picture, name = title, line = line, tag = tag }
end

local function setTag(tag: TextLabel, text: string, color: Color3)
	tag.Text = text
	tag.BackgroundColor3 = color
	tag.TextColor3 = if color == Ui.Gold then Ui.Panel else Ui.White
end

local function heading(text: string, y: number, color: Color3, parent: Instance): TextLabel
	local new = Ui.label("Heading", UDim2.fromOffset(22, y), UDim2.new(1, -44, 0, 20), 15, parent)
	new.Text = text
	new.TextColor3 = color
	new.TextXAlignment = Enum.TextXAlignment.Left
	return new
end

local function owns(key: string): boolean
	return table.find(string.split(player:GetAttribute("Owned") :: string? or "", ","), key) ~= nil
end

local function buildItems(page: Frame)
	heading("AURA COLORS", 0, Ui.Orange, page)
	heading("NAME TAGS", 180, Ui.Orange, page)
	local places = { Style = 0, Title = 0 }
	for i, item in Items.Cash do
		places[item.kind] += 1
		local new = card("Card" .. i, places[item.kind], if item.kind == "Style" then 22 else 202, item.color, page)
		if item.kind == "Style" then
			new.name.Text = string.gsub(item.name, " Aura", "")
			for ring = 3, 1, -1 do -- a soft glowing ball
				local ball = Ui.frame("Ball", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(16 * ring + 8, 16 * ring + 8), Vector2.new(0.5, 0.5), new.picture)
				ball.BackgroundColor3 = item.color:Lerp(Ui.White, if ring == 1 then 0.6 else 0)
				ball.BackgroundTransparency = if ring == 3 then 0.65 elseif ring == 2 then 0.2 else 0
				Ui.round(ball, 40)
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
		new.line.Text = "Aura color"
		new.button.Activated:Connect(function()
			itemRemote:FireServer(item.id)
		end)
		table.insert(refreshers, function()
			local wearing = player:GetAttribute(item.kind) == item.id
			if wearing then
				setTag(new.tag, "WEARING", Ui.Green)
			elseif owns(item.id) then
				setTag(new.tag, "WEAR", Ui.Blue)
			else
				setTag(new.tag, Stats.format(item.price) .. " Ryo", Ui.Gold)
			end
			Ui.outline(new.button, if wearing then Ui.Green else RIM)
		end)
	end
end

local function buildSpirits(page: Frame)
	heading("LIGHT SPIRITS", 0, Color3.fromRGB(255, 226, 150), page)
	heading("SHADOW SPIRITS", 180, Color3.fromRGB(196, 150, 255), page)
	-- One line for everything else, so the cards stay clean
	local tip = Ui.label("Tip", UDim2.fromOffset(20, 354), UDim2.new(1, -40, 0, 22), 14, page)
	tip.TextColor3 = SOFT
	tip.Text = "Your pet boosts all training. It levels up while it's out with you."
	local places = { Light = 0, Shadow = 0 }
	for _, pet in Pets.List do
		local pass: Items.Pass? = nil
		for _, one in Items.Passes do
			if one.key == pet.pass then
				pass = one
			end
		end
		if pass and pass.id == 0 and not RunService:IsStudio() then
			continue
		end
		places[pet.side] += 1
		local new = card(pet.id, places[pet.side], if pet.side == "Light" then 22 else 202, pet.accent, page)
		new.name.Text = pet.name
		local view = Instance.new("ViewportFrame")
		view.Name = "View"
		view.Size = UDim2.fromScale(1, 1)
		view.BackgroundTransparency = 1
		view.Ambient = Color3.fromRGB(190, 180, 200)
		view.LightColor = Color3.fromRGB(255, 244, 226)
		view.LightDirection = Vector3.new(0.5, -1, 0.9)
		view.Parent = new.picture
		local bar = Ui.frame("Bar", UDim2.new(0, 6, 1, -8), UDim2.new(1, -12, 0, 4), Vector2.zero, new.picture)
		local fill = Ui.frame("Fill", UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), Vector2.zero, bar)
		fill.BackgroundTransparency = 0
		fill.BackgroundColor3 = Ui.Green
		local function mine(): boolean
			return owns(Pets.key(pet)) or (pet.pass ~= nil and player:GetAttribute(pet.pass) == true)
		end
		new.button.Activated:Connect(function()
			if mine() or pet.price then
				petRemote:FireServer(pet.id)
			elseif pet.pass then
				buyRemote:FireServer(pet.pass)
			elseif pet.where then
				tip.Text = `Clue: {pet.name} is {pet.where}.`
				tip.TextColor3 = Ui.Gold
			end
		end)
		local shown = 0
		table.insert(refreshers, function()
			local have = mine()
			local xp = string.match("," .. (player:GetAttribute("PetXp") :: string? or ""), `,{pet.id}=(%d+)`)
			local level, share = Pets.level(tonumber(xp) or 0)
			local stage = Pets.stage(level)
			if stage ~= shown and page.Visible then -- drawn the first time you look
				shown = stage
				PetBodies.picture(pet, stage, view)
			end
			local percent = math.floor(Pets.boost(pet.id, level) * 100 + 0.5)
			new.line.Text = if have then `LV {level}   +{percent}%` else `+{percent}%`
			bar.Visible = have
			fill.Size = UDim2.fromScale(share, 1)
			local out = player:GetAttribute("Pet") == pet.id
			if out then
				setTag(new.tag, "WITH YOU", Ui.Green)
			elseif have then
				setTag(new.tag, "CALL", Ui.Blue)
			elseif pet.price then
				setTag(new.tag, Stats.format(pet.price) .. " Ryo", Ui.Gold)
			elseif pass then
				setTag(new.tag, `R$ {pass.robux}`, ROBUX)
			else
				setTag(new.tag, "FIND IT", Ui.Purple)
			end
			Ui.outline(new.button, if out then Ui.Green else RIM)
		end)
	end
end

-- Robux items stay hidden until their ids are set, except in Studio.
type RobuxItem = { key: string, name: string, about: string, pass: boolean, robux: number }
local ICONS = { Vip = "👑", DoubleStrength = "💪", DoubleStamina = "👟", DoubleAura = "✨", AutoTrain = "🎯", PetNova = "⭐", Boost = "🚀", CashSmall = "💰", CashBig = "💎" }

-- The cheapest come first.
local function robuxItems(): { RobuxItem }
	local list: { RobuxItem } = {}
	for _, pass in Items.Passes do
		if pass.id ~= 0 or RunService:IsStudio() then
			table.insert(list, { key = pass.key, name = pass.name, about = pass.about, pass = true, robux = pass.robux })
		end
	end
	for _, product in Items.Products do
		if product.id ~= 0 or RunService:IsStudio() then
			table.insert(list, { key = product.key, name = product.name, about = product.about, pass = false, robux = product.robux })
		end
	end
	table.sort(list, function(a: RobuxItem, b: RobuxItem): boolean
		return a.robux < b.robux
	end)
	return list
end

local function buildRobux(page: Frame, robux: { RobuxItem })
	for i, item in robux do
		local column, row = (i - 1) % 3, (i - 1) // 3
		local button = Ui.button("Card" .. i, UDim2.fromOffset(20 + column * 196, 4 + row * 122), UDim2.fromOffset(188, 114), Vector2.zero, CARD_COLOR, page)
		button.Text = ""
		Ui.outline(button, RIM)
		local icon = Ui.label("Icon", UDim2.fromOffset(8, 8), UDim2.fromOffset(34, 34), 26, button)
		icon.Text = ICONS[item.key] or "🎁"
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
			buyRemote:FireServer(item.key)
		end)
		table.insert(refreshers, function()
			if item.pass and player:GetAttribute(item.key) == true then
				setTag(tag, "OWNED ✓", Ui.Green)
			else
				setTag(tag, `R$ {item.robux}`, ROBUX)
			end
		end)
	end
end

local function buildFree(page: Frame)
	heading("TIME PRIZES", 0, Ui.Orange, page)
	for i, gift in Config.Gifts do
		local button = Ui.button("Gift" .. i, UDim2.fromOffset(20 + (i - 1) * 147, 24), UDim2.fromOffset(139, 124), Vector2.zero, CARD_COLOR, page)
		button.Text = ""
		Ui.label("Icon", UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 44), 34, button).Text = "🎁"
		Ui.label("Prize", UDim2.fromOffset(0, 56), UDim2.new(1, 0, 0, 24), 18, button).Text = `{gift.cash} Ryo`
		local tag = Ui.label("Tag", UDim2.fromOffset(10, 90), UDim2.new(1, -20, 0, 26), 15, button)
		tag.BackgroundTransparency = 0
		Ui.round(tag, 13)
		button.Activated:Connect(function()
			giftRemote:FireServer()
		end)
		table.insert(refreshers, function()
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
	box.BackgroundColor3 = Color3.fromRGB(34, 46, 92)
	box.TextColor3 = Ui.White
	box.Font = Enum.Font.GothamBold
	box.TextSize = 22
	box.Text = ""
	box.Parent = page
	Ui.round(box, 10)
	table.insert(refreshers, function()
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

	heading("DAILY REWARD", 252, Ui.Orange, page)
	local daily = Ui.label("Daily", UDim2.fromOffset(22, 276), UDim2.fromOffset(400, 52), 16, page)
	daily.TextXAlignment = Enum.TextXAlignment.Left
	table.insert(refreshers, function()
		local streak = stat("Streak")
		local cash = Config.DailyCash[streak % #Config.DailyCash + 1]
		daily.Text = `Daily reward: day {streak} collected.\nCome back tomorrow for {cash} Ryo.`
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
	local names = if #robux > 0 then { "Free", "Items", "Spirits", "Robux" } else { "Free", "Items", "Spirits" }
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
	tabs.Spirits.Text = "SPIRITS"
	buildSpirits(pages.Spirits)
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
		Menus.refresh()
	end
	showPage("Free")
end

-- Everything about rebirth: what it takes, what you lose, and what you get
local function buildRebirth(gui: Instance)
	local frame = panel("Rebirth", "REBIRTH", 420, gui)
	local lines: { [string]: TextLabel } = {}
	for i, name in { "Need", "Lose", "Keep", "Get" } do
		local y = 64 + (i - 1) * 70
		local heading = Ui.label(name .. "Title", UDim2.fromOffset(24, y), UDim2.fromOffset(120, 60), 18, frame)
		heading.Text = "YOU " .. string.upper(name)
		heading.TextColor3 = Ui.Orange
		heading.TextXAlignment = Enum.TextXAlignment.Left
		local line = Ui.label(name, UDim2.fromOffset(150, y), UDim2.fromOffset(450, 60), 17, frame)
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.TextWrapped = true
		lines[name] = line
	end
	lines.Lose.Text = "Strength and stamina go back to 0."
	lines.Keep.Text = "Your aura, Ryo, items and powers."
	local go = Ui.button("Button", UDim2.new(0.5, 0, 1, -18), UDim2.fromOffset(340, 54), Vector2.new(0.5, 1), Ui.Orange, frame)
	go.Activated:Connect(function()
		if Stats.canRebirth(stat("Strength"), stat("Stamina"), stat("Rebirths")) then
			rebirthRemote:FireServer()
			frame.Visible = false
		end
	end)
	table.insert(refreshers, function()
		local strength, stamina, rebirths = stat("Strength"), stat("Stamina"), stat("Rebirths")
		local need = Stats.rebirthNeed(rebirths)
		local function progress(name: string, value: number): string
			return `{name} {Stats.format(math.min(value, need))} / {Stats.format(need)}{if value >= need then "  ✓" else ""}`
		end
		lines.Need.Text = progress("Strength", strength) .. "\n" .. progress("Stamina", stamina)
		local now, after = Stats.multiplier(rebirths), Stats.multiplier(rebirths + 1)
		local get = { string.format("Training speed: %.2fx, up from %.2fx", after, now) }
		for _, perk in Config.Perks do
			if perk.rebirths == rebirths + 1 then
				table.insert(get, `New power: {perk.name}`)
			end
		end
		for _, arena in Config.Arenas do
			if arena.rebirths == rebirths + 1 then
				table.insert(get, `New island: {arena.name}, {arena.bonus}x aura`)
			end
		end
		lines.Get.Text = table.concat(get, "\n")
		local ready = Stats.canRebirth(strength, stamina, rebirths)
		go.Text = if ready then "REBIRTH NOW" else "KEEP TRAINING"
		go.BackgroundTransparency = if ready then 0 else 0.6
	end)
end

-- Kairo's three missions for today
local function buildMissions(gui: Instance, tour: () -> ())
	local frame = panel("Missions", "DAILY MISSIONS", 400, gui)
	for i = 1, Missions.Count do
		local y = 62 + (i - 1) * 76
		local row = Ui.frame("Mission" .. i, UDim2.fromOffset(20, y), UDim2.fromOffset(580, 66), Vector2.zero, frame)
		row.BackgroundColor3 = Color3.fromRGB(34, 46, 92)
		local text = Ui.label("Text", UDim2.fromOffset(16, 8), UDim2.fromOffset(420, 26), 18, row)
		text.TextXAlignment = Enum.TextXAlignment.Left
		local back = Ui.frame("Back", UDim2.fromOffset(16, 42), UDim2.fromOffset(420, 12), Vector2.zero, row)
		local fill = Ui.frame("Fill", UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), Vector2.zero, back)
		fill.BackgroundColor3 = Ui.Green
		fill.BackgroundTransparency = 0
		local prize = Ui.label("Prize", UDim2.fromOffset(446, 0), UDim2.new(1, -456, 1, 0), 17, row)
		table.insert(refreshers, function()
			local mission = Missions.today(stat("MissionDay"))[i]
			local count = stat("Mission" .. i)
			local done = count >= mission.need
			text.Text = mission.text
			fill.Size = UDim2.fromScale(math.clamp(count / mission.need, 0, 1), 1)
			prize.Text = if done
				then "DONE ✓"
				elseif mission.stat == "timePlayed" then `{count // 60}/{mission.need // 60} min\n+{Missions.Reward} Ryo`
				else `{Stats.format(count)}/{mission.need}\n+{Missions.Reward} Ryo`
			prize.TextColor3 = if done then Ui.Green else Ui.Gold
		end)
	end
	local all = Ui.label("All", UDim2.fromOffset(20, 292), UDim2.new(1, -40, 0, 26), 16, frame)
	all.TextColor3 = Ui.Gold
	all.Text = `Finish all {Missions.Count} for +{Missions.AllReward} Ryo and {Missions.AllBoostMinutes} minutes of 2x. New ones every day!`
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
	local function spot(x: number, z: number): UDim2
		return UDim2.fromOffset(294 + x * 1.12, 56 + (z + 100) * 0.89)
	end
	-- Bridges, from the start island to everything it joins
	for _, place in Skills.Places do
		if place.rebirths == 0 and place.name ~= "Start" then
			local from, to = Vector2.new(0, 0), Vector2.new(place.x * 1.12, (place.z + 8) * 0.89)
			local gap = to - from
			local middle = spot(place.x / 2, (place.z - 8) / 2)
			local bridge = Ui.frame("Bridge", middle, UDim2.fromOffset(gap.Magnitude, 5), Vector2.new(0.5, 0.5), sea)
			bridge.BackgroundColor3 = Color3.fromRGB(255, 226, 180)
			bridge.BackgroundTransparency = 0.55
			bridge.Rotation = math.deg(math.atan2(gap.Y, gap.X))
		end
	end
	for number, place in Skills.Places do
		local button = Ui.button("Place" .. number, spot(place.x, place.z), UDim2.fromOffset(102, 42), Vector2.new(0.5, 0.5), Ui.Panel, sea)
		button.TextSize = 13
		button.TextWrapped = true
		button.Activated:Connect(function()
			if stat("Rebirths") >= place.rebirths then
				warpRemote:FireServer(number)
				frame.Visible = false
			end
		end)
		table.insert(refreshers, function()
			local open = stat("Rebirths") >= place.rebirths
			button.Text = if open then place.name else `🔒 {place.name}\nRebirth {place.rebirths}`
			button.BackgroundTransparency = if open then 0 else 0.35
			button.TextTransparency = if open then 0 else 0.3
			Ui.outline(button, if open then Ui.Orange else Ui.Rim)
		end)
	end
end

-- Everything there is to look up later: your powers, and how the game works
local TIPS = {
	{ "Strength", "Iron Gym. Pop bubbles fast for up to 3x. Your blasts hit harder." },
	{ "Stamina", "Stamina Track. Dodge runners for up to 3x. You sprint longer and take more hits." },
	{ "Aura", "Stand still to meditate. The Aura Plaza and rebirth islands pay more." },
	{ "Fights", "The Brawl Yard trains all three stats. BATTLE wins you Ryo. Burst when it's full, and shield to block." },
	{ "Rebirth", "Resets strength and stamina for faster training, a new island and a new power." },
	{ "Stoneheart", "The stone guardian wakes every 15 minutes. Fight it together for Ryo." },
	{ "Spirits", "Find them on the islands or in the SHOP. They follow you and boost training." },
	{ "Free stuff", "Time prizes, daily rewards and codes are in the SHOP. Kairo has three missions a day." },
	{ "AFK Island", "Stand there to keep earning while you're away, even offline." },
	{ "Aura Storm", "Every 10 minutes, everyone earns double aura for a minute." },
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
		card.BackgroundColor3 = Color3.fromRGB(34, 46, 92)
		local icon = Ui.label("Icon", UDim2.fromOffset(6, 0), UDim2.new(0, 52, 1, 0), 32, card)
		icon.Text = skill.icon
		local title = Ui.label("Title", UDim2.fromOffset(62, 8), UDim2.new(1, -70, 0, 20), 17, card)
		title.Text = skill.name
		local how = Ui.label("How", UDim2.fromOffset(62, 28), UDim2.new(1, -70, 0, 18), 14, card)
		local about = Ui.label("About", UDim2.fromOffset(62, 46), UDim2.new(1, -70, 0, 34), 13, card)
		about.Text = skill.about
		about.TextWrapped = true
		for _, line in { title, how, about } do
			line.TextXAlignment = Enum.TextXAlignment.Left
		end
		table.insert(refreshers, function()
			local has = Skills.has(skill, stat("Aura"), stat("Rebirths"))
			local coming = Skills.next(stat("Aura")) == skill
			how.Text = if has
				then (if UserInputService.TouchEnabled then skill.touch else skill.key)
				else `{if coming then "NEXT" else "Unlocks"}: {Skills.need(skill)}`
			how.TextColor3 = if has then Ui.Green else Ui.Gold
			card.BackgroundTransparency = if has or coming then 0 else 0.55
			icon.TextTransparency = if has then 0 else 0.55
			Ui.outline(card, if coming then Ui.Gold elseif has then Ui.Green else Ui.Rim).Transparency = if has or coming then 0 else 0.7
		end)
	end
	for i, tip in TIPS do
		local y = 4 + (i - 1) * 38
		local name = Ui.label("Name" .. i, UDim2.fromOffset(20, y), UDim2.fromOffset(110, 36), 16, pages["How to play"])
		name.Text = tip[1]
		name.TextColor3 = Ui.Orange
		local line = Ui.label("Tip" .. i, UDim2.fromOffset(134, y), UDim2.fromOffset(466, 36), 14, pages["How to play"])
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
	{ "Boss", "WAKE THE BOSS NOW" },
	{ "Replay", "REPLAY THE OPENING" },
	{ "Reset", "BE A NEW PLAYER" },
}
local function buildTest(gui: Instance)
	local frame = panel("Tests", "TEST MENU", 396, gui)
	for i, test in TESTS do
		local column, row = (i - 1) % 2, (i - 1) // 2
		local button = Ui.button(test[1], UDim2.fromOffset(20 + column * 296, 58 + row * 56), UDim2.fromOffset(284, 46), Vector2.zero, Ui.Panel, frame)
		button.Text = test[2]
		button.TextSize = 17
		button.Activated:Connect(function()
			testRemote:FireServer(test[1])
			if test[1] == "Replay" or test[1] == "Reset" then
				frame.Visible = false
			end
		end)
	end
	local note = Ui.label("Note", UDim2.fromOffset(20, 344), UDim2.new(1, -40, 0, 40), 14, frame)
	note.Text = "Only in Roblox Studio. Players never see this. Nothing here is saved: press Play again to get your real progress back."
	note.TextWrapped = true
end

function Menus.build(gui: Instance, tour: () -> ())
	buildTest(gui)
	buildWarp(gui)
	buildGuide(gui)
	buildMissions(gui, tour)
	buildBattle(gui)
	buildShop(gui)
	buildRebirth(gui)
	Menus.refresh()
end

return Menus
