--!strict
-- Trading spare pets: who to trade with, the card that asks, and the table you
-- both put pets on. The server decides everything, in src/server/Trades.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Pets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Pets"))
local Icons = require(script.Parent.Icons)
local Panels = require(script.Parent.Panels)
local Ui = require(script.Parent.Ui)

local SLOTS = 4
local MOST = 6 -- players in the list
local BAG = 12 -- kinds of spares shown at once

type State = { with: string, mine: { string }, theirs: { string }, myYes: number, theirYes: number, wait: number }

local player = Players.LocalPlayer
local tradeRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Trade") :: RemoteEvent
local Trades = {}
local state: State? = nil
local waitUntil = 0

local function buildList(gui: Instance)
	local frame = Panels.new("TradeList", "TRADE", 460, 400, gui)
	local about = Ui.label("About", UDim2.fromOffset(20, 52), UDim2.new(1, -40, 0, 40), 15, frame)
	about.TextColor3 = Panels.Soft
	about.TextWrapped = true
	local rows = {}
	for i = 1, MOST do
		local row = Ui.button("Player" .. i, UDim2.fromOffset(20, 100 + (i - 1) * 46), UDim2.new(1, -40, 0, 40), Vector2.zero, Panels.Card, frame)
		row.TextSize = 16
		local who: Player? = nil
		row.Activated:Connect(function()
			if who then
				tradeRemote:FireServer("Ask", who.UserId)
				frame.Visible = false
			end
		end)
		rows[i] = function(now: Player?)
			who = now
			row.Visible = now ~= nil
			row.Text = if now then now.DisplayName else ""
		end
	end
	Panels.onRefresh(function()
		local list: { Player } = {}
		if player:GetAttribute("MayTrade") == true then
			for _, who in Players:GetPlayers() do
				local ready = who:GetAttribute("MayTrade") == true and who:GetAttribute("Tutorial") == 1 and who:GetAttribute("NoTrades") ~= 1
				if who ~= player and ready and (who:GetAttribute("Top") :: number? or 0) >= Config.TradeRebirths then
					table.insert(list, who)
				end
			end
		end
		for i, set in rows do
			set(list[i])
		end
		about.Text = if player:GetAttribute("MayTrade") ~= true
			then "Trading isn't available where you live."
			elseif (player:GetAttribute("Top") :: number? or 0) < Config.TradeRebirths then `Trading opens at {Config.TradeRebirths} rebirths.`
			elseif #Players:GetPlayers() < 2 then "You're the only one here right now. Invite a friend!"
			elseif #list == 0 then `Nobody here can trade yet. It takes {Config.TradeRebirths} rebirths.`
			else "Pick someone. You can only trade spares, so your own spirits are always safe."
	end)
end

local function buildAsk(gui: Instance)
	local card = Ui.frame("TradeCard", UDim2.new(0.5, 0, 0, 100), UDim2.fromOffset(400, 118), Vector2.new(0.5, 0), gui)
	card.BackgroundColor3 = Panels.Card
	card.BackgroundTransparency = 0.04
	card.Visible = false
	card.ZIndex = 12
	Ui.outline(card, Ui.Blue).Thickness = 3
	Icons.draw("Trade", UDim2.fromOffset(38, 34), 42, card)
	local text = Ui.label("Text", UDim2.fromOffset(72, 14), UDim2.new(1, -84, 0, 36), 18, card)
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextTruncate = Enum.TextTruncate.AtEnd
	for i, answer in { "Yes", "No" } do
		local button = Ui.button(answer, UDim2.fromOffset(14 + (i - 1) * 190, 60), UDim2.fromOffset(182, 46), Vector2.zero, if i == 1 then Ui.Green else Ui.Panel, card)
		button.Text = if i == 1 then "TRADE" else "NOT NOW"
		button.TextSize = 18
		button.Activated:Connect(function()
			card.Visible = false
			tradeRemote:FireServer(answer)
		end)
	end
	local shows = 0
	return function(name: string?, seconds: number?)
		shows += 1
		local mine = shows
		card.Visible = name ~= nil
		if name then
			text.Text = `{name} wants to trade`
			task.delay(seconds or 20, function()
				if shows == mine then
					card.Visible = false
				end
			end)
		end
	end
end

local function buildTable(gui: Instance): Frame
	local frame = Panels.new("Trade", "TRADE", 620, 470, gui)
	local function side(name: string, x: number, press: ((number) -> ())?): (TextLabel, TextLabel, (offer: { string }) -> ())
		local title = Ui.label(name .. "Title", UDim2.fromOffset(x, 54), UDim2.fromOffset(280, 22), 16, frame)
		local yes = Ui.label(name .. "Yes", UDim2.fromOffset(x, 200), UDim2.fromOffset(280, 20), 14, frame)
		local slots = {}
		for i = 1, SLOTS do
			local slot = Ui.button(name .. i, UDim2.fromOffset(x + (i - 1) * 71, 82), UDim2.fromOffset(66, 112), Vector2.zero, Panels.Card, frame)
			slot.Text = ""
			Ui.outline(slot, Panels.Rim)
			local picture = Ui.frame("Picture", UDim2.fromOffset(3, 6), UDim2.fromOffset(60, 72), Vector2.zero, slot)
			picture.BackgroundTransparency = 1
			picture.Active = false
			local pet = Ui.label("Name", UDim2.fromOffset(0, 84), UDim2.new(1, 0, 0, 20), 13, slot)
			if press then
				slot.Activated:Connect(function()
					press(i)
				end)
			end
			slots[i] = { picture = picture, draw = Panels.petView(picture), name = pet }
		end
		return title, yes, function(offer)
			for i, slot in slots do
				local pet = if offer[i] then Pets.find(offer[i]) else nil
				slot.picture.Visible = pet ~= nil
				slot.name.Text = if pet then pet.name else ""
				if pet then
					slot.name.TextColor3 = Pets.Rarities[pet.rarity]
					slot.draw(pet, 1)
				end
			end
		end
	end
	local myTitle, myYes, drawMine = side("Mine", 20, function(i)
		tradeRemote:FireServer("Take", i)
	end)
	local theirTitle, theirYes, drawTheirs = side("Theirs", 318)
	myTitle.Text = "YOU GIVE"

	local bagTitle = Ui.label("BagTitle", UDim2.fromOffset(20, 226), UDim2.fromOffset(580, 20), 15, frame)
	bagTitle.TextColor3 = Panels.Soft
	local bag = {}
	for i = 1, BAG do
		local button = Ui.button("Spare" .. i, UDim2.fromOffset(20 + (i - 1) % 4 * 146, 252 + (i - 1) // 4 * 44), UDim2.fromOffset(140, 38), Vector2.zero, Panels.Card, frame)
		button.TextSize = 15
		local id = ""
		button.Activated:Connect(function()
			tradeRemote:FireServer("Add", id)
		end)
		bag[i] = function(pet: Pets.Pet?, left: number)
			button.Visible = pet ~= nil
			if pet then
				id = pet.id
				button.Text = `{pet.name}  x{left}`
				button.TextColor3 = Pets.Rarities[pet.rarity]
				button.TextTransparency = if left > 0 then 0 else 0.45
			end
		end
	end
	local agree = Ui.button("Agree", UDim2.fromOffset(20, 398), UDim2.fromOffset(400, 54), Vector2.zero, Ui.Green, frame)
	agree.TextSize = 20
	agree.Activated:Connect(function()
		tradeRemote:FireServer("Agree")
	end)
	local stop = Ui.button("Stop", UDim2.fromOffset(432, 398), UDim2.fromOffset(168, 54), Vector2.zero, Ui.Red, frame)
	stop.Text = "CANCEL"
	stop.TextSize = 18
	stop.Activated:Connect(function()
		frame.Visible = false
	end)
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not frame.Visible and state then
			state = nil
			tradeRemote:FireServer("Stop")
		end
	end)

	Panels.onRefresh(function()
		local now = state
		if not now then
			return
		end
		theirTitle.Text = `{string.upper(now.with)} GIVES`
		drawMine(now.mine)
		drawTheirs(now.theirs)
		for label, yes in { [myYes] = now.myYes, [theirYes] = now.theirYes } do
			label.Text = if yes == 0 then "Choosing..." elseif yes == 1 then "READY ✓" else "SURE ✓✓"
			label.TextColor3 = if yes == 0 then Panels.Soft else Ui.Green
		end
		local shown = 0
		for _, pet in Pets.List do
			local spares = Panels.count("Spares", pet.id)
			if spares > 0 and not pet.pass and shown < BAG then
				shown += 1
				for _, id in now.mine do
					spares -= if id == pet.id then 1 else 0
				end
				bag[shown](pet, spares)
			end
		end
		for i = shown + 1, BAG do
			bag[i](nil, 0)
		end
		bagTitle.Text = if shown > 0 then "YOUR SPARES: tap one to offer it, tap it above to take it back" else "You have no spares to give, but you can still get a gift"
		local empty = #now.mine + #now.theirs == 0
		local wait = math.ceil(waitUntil - os.clock())
		agree.Text = if empty then "PUT SOMETHING ON THE TABLE"
			elseif wait > 0 then `LOOK IT OVER... {wait}`
			elseif now.myYes == 0 then `READY  •  costs {Config.TradeFee} Ryo each`
			elseif now.myYes == 1 and now.theirYes == 0 then `WAITING FOR {string.upper(now.with)}`
			elseif now.myYes == 1 then "YES, I'M SURE. TRADE!"
			else "ALMOST DONE..."
		local press = not empty and wait <= 0 and (now.myYes == 0 or (now.myYes == 1 and now.theirYes >= 1))
		Panels.dim(agree, not press, Ui.Green)
	end)
	return frame
end

function Trades.build(gui: Instance)
	buildList(gui)
	local asks = buildAsk(gui)
	local frame = buildTable(gui)
	tradeRemote.OnClientEvent:Connect(function(what: string, value: any, seconds: number?)
		if what == "Ask" then
			asks(value, seconds)
		elseif what == "Deal" then
			local first = state == nil
			state = value :: State
			waitUntil = os.clock() + (value :: State).wait
			if first then
				Panels.open("Trade")
			end
			Panels.refresh()
		elseif what == "Close" then
			state = nil
			frame.Visible = false
		end
	end)
end

return Trades
