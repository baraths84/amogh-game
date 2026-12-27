--!strict
-- The pop-up screens: battle, shop and rebirth. Only one is open at a time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local SocialService = game:GetService("SocialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Elements = require(Shared:WaitForChild("Elements"))
local Items = require(Shared:WaitForChild("Items"))
local Missions = require(Shared:WaitForChild("Missions"))
local Pets = require(Shared:WaitForChild("Pets"))
local Stats = require(Shared:WaitForChild("Stats"))
local Chrome = require(script.Parent.Chrome)
local Ui = require(script.Parent.Ui)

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

function Menus.invite()
	local ok, allowed = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	if ok and allowed then
		pcall(function()
			SocialService:PromptGameInvite(player)
		end)
	end
end

function Menus.toggle(name: string)
	for other, frame in panels do
		frame.Visible = other == name and not frame.Visible
	end
	showPage(if stat("TourCode") == 0 or Menus.giftReady() then "Free" else "Items")
	Menus.refresh()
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
	about.Text = "Beat the other team with your aura powers and win Ryo. There is always a match ready for you."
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

-- One square in the shop
local function card(parent: Instance, index: number, y: number, height: number, color: Color3): TextButton
	local column, row = (index - 1) % 3, (index - 1) // 3
	local button = Ui.button(
		"Card" .. index,
		UDim2.fromOffset(20 + column * 196, y + row * (height + 8)),
		UDim2.fromOffset(188, height),
		Vector2.zero,
		color,
		parent
	)
	button.TextSize = 16
	button.TextWrapped = true
	return button
end

local function buildItems(page: Frame)
	Ui.label("About", UDim2.fromOffset(20, 0), UDim2.new(1, -40, 0, 24), 16, page).Text =
		"Buy with Ryo you win in aura battles. Tap an owned item to wear it."
	for i, item in Items.Cash do
		local button = card(page, i, 34, 92, Color3.fromRGB(26, 36, 76))
		button.TextColor3 = item.color:Lerp(Ui.White, 0.4)
		Ui.outline(button, item.color)
		button.Activated:Connect(function()
			itemRemote:FireServer(item.id)
		end)
		table.insert(refreshers, function()
			local owned = table.find(string.split(player:GetAttribute("Owned") :: string? or "", ","), item.id) ~= nil
			local wearing = player:GetAttribute(item.kind) == item.id
			button.Text = `{item.name}\n{if wearing then "WEARING" elseif owned then "WEAR" else Stats.format(item.price) .. " Ryo"}`
		end)
	end
end

local function buildSpirits(page: Frame)
	Ui.label("About", UDim2.fromOffset(20, 0), UDim2.new(1, -40, 0, 24), 16, page).Text =
		"Good Light Spirits and evil Shadow Spirits boost all training. Tap yours to call it."
	local index = 0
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
		index += 1
		local button = card(page, index, 34, 92, if pet.side == "Shadow" then Color3.fromRGB(38, 14, 26) else pet.accent:Lerp(Ui.Panel, 0.65))
		local tint = if pet.side == "Shadow" then pet.accent else pet.color
		button.TextColor3 = tint:Lerp(Ui.White, 0.5)
		Ui.outline(button, tint)
		local function mine(): boolean
			if pet.pass then
				return player:GetAttribute(pet.pass) == true
			end
			return table.find(string.split(player:GetAttribute("Owned") :: string? or "", ","), Pets.key(pet)) ~= nil
		end
		button.Activated:Connect(function()
			if pet.pass and not mine() then
				buyRemote:FireServer(pet.pass)
			else
				petRemote:FireServer(pet.id)
			end
		end)
		table.insert(refreshers, function()
			local state = if player:GetAttribute("Pet") == pet.id
				then "WITH YOU"
				elseif mine() then "CALL"
				elseif pet.price then Stats.format(pet.price) .. " Ryo"
				elseif pass then `R$ {pass.robux}`
				else pet.where or ""
			button.Text = `{string.upper(pet.name)}  +{math.floor(pet.boost * 100 + 0.5)}%\n{pet.side}\n{state}`
		end)
	end
end

-- Robux items stay hidden until their ids are set, except in Studio.
type RobuxItem = { key: string, text: string, pass: boolean, robux: number }

-- The cheapest come first.
local function robuxItems(): { RobuxItem }
	local list: { RobuxItem } = {}
	for _, pass in Items.Passes do
		if pass.id ~= 0 or RunService:IsStudio() then
			table.insert(list, { key = pass.key, text = `{pass.name}\n{pass.about}\nR$ {pass.robux}`, pass = true, robux = pass.robux })
		end
	end
	for _, product in Items.Products do
		if product.id ~= 0 or RunService:IsStudio() then
			table.insert(list, { key = product.key, text = `{product.name}\n{product.about}\nR$ {product.robux}`, pass = false, robux = product.robux })
		end
	end
	table.sort(list, function(a: RobuxItem, b: RobuxItem): boolean
		return a.robux < b.robux
	end)
	return list
end

local function buildRobux(page: Frame, robux: { RobuxItem })
	for i, item in robux do
		local button = card(page, i, 0, 104, Color3.fromRGB(28, 120, 74))
		Ui.outline(button, Ui.Green)
		button.Activated:Connect(function()
			buyRemote:FireServer(item.key)
		end)
		table.insert(refreshers, function()
			local owned = item.pass and player:GetAttribute(item.key) == true
			button.Text = if owned then item.text .. " (OWNED)" else item.text
		end)
	end
end

local function buildFree(page: Frame)
	Ui.label("GiftTitle", UDim2.fromOffset(20, 0), UDim2.new(1, -40, 0, 24), 16, page).Text = "Keep playing to open time prizes"
	for i, gift in Config.Gifts do
		local button =
			Ui.button("Gift" .. i, UDim2.fromOffset(20 + (i - 1) * 147, 32), UDim2.fromOffset(139, 84), Vector2.zero, Ui.Gold, page)
		button.TextColor3 = Ui.Panel
		button.TextSize = 18
		button.Activated:Connect(function()
			giftRemote:FireServer()
		end)
		table.insert(refreshers, function()
			local opened = stat("Gifts")
			local left = math.max(0, gift.minutes * 60 - (os.clock() - joined))
			local ready = i == opened + 1 and left == 0
			button.BackgroundTransparency = if ready then 0 else 0.35
			button.Text = if i <= opened
				then "OPENED"
				elseif left == 0 then `OPEN\n{gift.cash} Ryo`
				else string.format("%d:%02d\n%d Ryo", left // 60, left % 60, gift.cash)
		end)
	end

	Ui.label("CodeTitle", UDim2.fromOffset(20, 134), UDim2.new(1, -40, 0, 24), 16, page).Text = "Have a code?"
	local box = Instance.new("TextBox")
	box.Name = "Code"
	box.Position = UDim2.fromOffset(20, 166)
	box.Size = UDim2.fromOffset(400, 56)
	box.BackgroundColor3 = Color3.fromRGB(34, 46, 92)
	box.TextColor3 = Ui.White
	box.Font = Enum.Font.GothamBold
	box.TextSize = 22
	box.Text = ""
	box.Parent = page
	Ui.round(box, 10)
	table.insert(refreshers, function()
		box.PlaceholderText = if stat("TourCode") == 0 then "Type your free code: TRAINEE" else "Type it here"
	end)
	local redeem = Ui.button("Redeem", UDim2.fromOffset(432, 166), UDim2.fromOffset(168, 56), Vector2.zero, Ui.Green, page)
	redeem.Text = "REDEEM"
	redeem.Activated:Connect(function()
		if box.Text ~= "" then
			codeRemote:FireServer(box.Text)
			box.Text = ""
		end
	end)

	local daily = Ui.label("Daily", UDim2.fromOffset(20, 246), UDim2.fromOffset(400, 56), 17, page)
	daily.TextXAlignment = Enum.TextXAlignment.Left
	daily.TextColor3 = Ui.Gold
	table.insert(refreshers, function()
		local streak = stat("Streak")
		local cash = Config.DailyCash[streak % #Config.DailyCash + 1]
		daily.Text = `Daily reward: day {streak} collected.\nCome back tomorrow for {cash} Ryo.`
	end)
	local invite = Ui.button("Invite", UDim2.fromOffset(432, 246), UDim2.fromOffset(168, 56), Vector2.zero, Ui.Blue, page)
	invite.Text = "INVITE"
	invite.Activated:Connect(Menus.invite)
end

local function buildShop(gui: Instance)
	local frame = panel("Shop", "SHOP", 460, gui)
	local robux = robuxItems()
	local pages: { [string]: Frame } = {}
	local tabs: { [string]: TextButton } = {}
	local names = if #robux > 0 then { "Items", "Spirits", "Free", "Robux" } else { "Items", "Spirits", "Free" }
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
			tabs[name].BackgroundColor3 = if name == chosen then Ui.Orange else Color3.fromRGB(34, 46, 92)
		end
	end
	showPage("Items")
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

function Menus.build(gui: Instance, tour: () -> ())
	buildMissions(gui, tour)
	buildBattle(gui)
	buildShop(gui)
	buildRebirth(gui)
	Menus.refresh()
end

return Menus
