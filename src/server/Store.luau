--!strict
-- The item shop, Robux purchases, daily rewards, playtime gifts and codes.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Items = require(Shared:WaitForChild("Items"))
local Stats = require(Shared:WaitForChild("Stats"))
local Saves = require(script.Parent.Saves)
local Sessions = require(script.Parent.Sessions)

local GOLD = Color3.fromRGB(255, 215, 70)

-- Share these in the game's description and on social media.
local CODES: { [string]: { cash: number, boostMinutes: number } } = {
	RELEASE = { cash = 250, boostMinutes = 10 },
	AURA = { cash = 100, boostMinutes = 0 },
	SKY = { cash = 100, boostMinutes = 5 },
	TRAINEE = { cash = 150, boostMinutes = 5 }, -- the guide gives this one out on the tour
}

-- For trying things out in Roblox Studio, as often as you like. It does nothing
-- in the published game, and isn't saved. TestMenu.luau has more.
local TEST_CODE = "TEST"
local TEST_AURA, TEST_CASH = 1000, 5000
local GYM_CODE = "TESTGYM"
local GYM_STATS = 1000 -- strength and stamina, enough for the first two rebirths

local itemRemote = Sessions.remote("Item")
local buyRemote = Sessions.remote("Buy")
local giftRemote = Sessions.remote("Gift")
local codeRemote = Sessions.remote("Code")

local Store = {}

local function addBoost(session: Sessions.Session, minutes: number)
	if minutes > 0 then
		session.data.boostUntil = math.max(os.time(), session.data.boostUntil) + minutes * 60
	end
end

-- Buy a cash item, or put it on or take it off if you own it
itemRemote.OnServerEvent:Connect(function(player: Player, id: unknown)
	local session = Sessions.all[player]
	local item = if type(id) == "string" then Items.find(id) else nil
	if not session or not item then
		return
	end
	local data = session.data
	if not data.owned[item.id] then
		if data.cash < item.price then
			Sessions.notify(player, "Win aura battles to get more Ryo")
			return
		end
		data.cash -= item.price
		data.owned[item.id] = true
		Sessions.notify(player, `Unlocked {item.name}!`, item.color)
	end
	if item.kind == "Style" then
		data.style = if data.style == item.id then "" else item.id
	else
		data.title = if data.title == item.id then "" else item.id
	end
	Sessions.publish(player)
end)

-- Robux: ask Roblox to show its own purchase window
buyRemote.OnServerEvent:Connect(function(player: Player, key: unknown)
	for _, pass in Items.Passes do
		if pass.key == key and pass.id ~= 0 then
			MarketplaceService:PromptGamePassPurchase(player, pass.id)
		end
	end
	for _, product in Items.Products do
		if product.key == key and product.id ~= 0 then
			MarketplaceService:PromptProductPurchase(player, product.id)
		end
	end
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, id: number, bought: boolean)
	local session = Sessions.all[player]
	if not session or not bought then
		return
	end
	for _, pass in Items.Passes do
		if pass.id == id and not session.passes[pass.key] then
			session.passes[pass.key] = true
			session.data.robuxSpent += pass.robux
			Sessions.notify(player, `Thank you! {pass.name} is yours`, GOLD)
			Sessions.publish(player)
		end
	end
end)

-- Roblox calls this until we say the purchase was delivered. We only say so
-- once it is saved, and the receipt list stops anything being given twice.
local function deliver(receipt: any): Enum.ProductPurchaseDecision
	local later = Enum.ProductPurchaseDecision.NotProcessedYet
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local session = player and Sessions.all[player]
	if not player or not session or not session.canSave then
		return later
	end
	local data = session.data
	if not table.find(data.receipts, receipt.PurchaseId) then
		local found = false
		for _, product in Items.Products do
			if product.id ~= 0 and product.id == receipt.ProductId then
				found = true
				data.cash += product.cash
				addBoost(session, product.boostMinutes)
				data.robuxSpent += receipt.CurrencySpent or 0
				Sessions.notify(player, `Thank you! {product.name} added`, GOLD)
			end
		end
		if not found then
			return later
		end
		table.insert(data.receipts, receipt.PurchaseId)
		if #data.receipts > 100 then
			table.remove(data.receipts, 1)
		end
		Sessions.publish(player)
	end
	if session.real then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- testing in Studio, where nothing is really paid for
	end
	return if Saves.save(player.UserId, data, false) then Enum.ProductPurchaseDecision.PurchaseGranted else later
end
MarketplaceService.ProcessReceipt = deliver

-- Playtime gifts, in order
giftRemote.OnServerEvent:Connect(function(player: Player)
	local session = Sessions.all[player]
	local gift = session and Config.Gifts[session.gifts + 1]
	if not session or not gift or os.clock() - session.joined < gift.minutes * 60 then
		return
	end
	session.gifts += 1
	session.data.cash += gift.cash
	Sessions.notify(player, `Gift opened! +{gift.cash} Ryo`, GOLD)
	Sessions.publish(player)
end)

codeRemote.OnServerEvent:Connect(function(player: Player, text: unknown)
	local session = Sessions.all[player]
	if not session or type(text) ~= "string" or #text > 30 then
		return
	end
	local code = string.upper((string.gsub(text, "%s", "")))
	if code == TEST_CODE and RunService:IsStudio() then
		Sessions.stopSaving(session)
		session.data.awake = 1
		session.data.aura += TEST_AURA
		session.data.cash += TEST_CASH
		Sessions.notify(player, `Studio test: +{TEST_AURA} aura and +{TEST_CASH} Ryo`, GOLD)
		Sessions.publish(player)
		return
	end
	if code == GYM_CODE and RunService:IsStudio() then
		Sessions.stopSaving(session)
		session.data.strength += GYM_STATS
		session.data.stamina += GYM_STATS
		Sessions.notify(player, `Studio test: +{GYM_STATS} strength and stamina`, GOLD)
		Sessions.publish(player)
		return
	end
	local reward = CODES[code]
	if not reward then
		Sessions.notify(player, "That code doesn't work")
	elseif session.data.codes[code] then
		Sessions.notify(player, "You already used that code")
	else
		session.data.codes[code] = true
		session.data.cash += reward.cash
		addBoost(session, reward.boostMinutes)
		Sessions.notify(player, `Code used! +{reward.cash} Ryo`, GOLD)
		Sessions.publish(player)
	end
end)

-- Passes, the daily reward and aura earned while away. Runs once on joining.
function Store.welcome(player: Player, session: Sessions.Session)
	local data = session.data
	local now = os.time()

	if data.lastSeen > 0 then
		local away = math.min(now - data.lastSeen, Config.OfflineHours * 3600)
		local gained = if data.awake == 1 or data.afk == 1 then away * Config.OfflineAuraRate else 0
		if gained >= 10 then
			local before = data.aura
			Sessions.addAura(session, gained)
			local message = `While you were away: +{Stats.format(data.aura - before)} aura`
			if data.afk == 1 then
				local strength = data.strength
				local rest = away * Config.AfkOfflinePerSecond
				Sessions.addStrength(session, rest)
				Sessions.addStamina(session, rest)
				message ..= `, +{Stats.format(data.strength - strength)} strength and stamina`
			end
			Sessions.notify(player, message)
		end
	end

	local today = now // 86400
	if today > data.lastDaily then
		data.streak = if today == data.lastDaily + 1 then data.streak + 1 else 1
		data.lastDaily = today
		local cash = Config.DailyCash[(data.streak - 1) % #Config.DailyCash + 1]
		data.cash += cash
		task.delay(6, function()
			Sessions.notify(player, `Day {data.streak} reward: +{cash} Ryo. Come back tomorrow for more!`, GOLD)
		end)
	end

	for _, pass in Items.Passes do
		if pass.id ~= 0 then
			task.spawn(function()
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
				end)
				if ok and owns then
					session.passes[pass.key] = true
					Sessions.publish(player)
				end
			end)
		end
	end
end

return Store
