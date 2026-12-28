--!strict
-- The item shop, Robux purchases, daily rewards, playtime gifts and codes.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Items = require(Shared:WaitForChild("Items"))
local Limited = require(Shared:WaitForChild("Limited"))
local Stats = require(Shared:WaitForChild("Stats"))
local Worlds = require(Shared:WaitForChild("Worlds"))
local Rewards = require(script.Parent.Rewards)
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

local RECEIPTS_KEPT = 1000
local RECEIPT_SECONDS = 180 * 86400
local LOADING_SECONDS = 60 -- how long a receipt waits for its player's save
local CODE_SECONDS = 5 -- between tries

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
	if item.rebirths and data.top < item.rebirths then
		Sessions.notify(player, `Unlocks at rebirth {item.rebirths}`)
		return
	end
	if item.under and not Worlds.knows(data.top) then
		return
	end
	if item.ultimates and data.ultimates < item.ultimates then
		Sessions.notify(player, `Unlocks at Ultimate Rebirth {item.ultimates}`)
		return
	end
	if item.aura and data.aura < item.aura then
		Sessions.notify(player, `Unlocks at {Stats.format(item.aura)} aura`)
		return
	end
	if item.won and not data.owned[item.id] then
		return
	end
	if not item.rebirths and not item.ultimates and not item.aura and not data.owned[item.id] then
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

-- Turns on a pass, and everything in it if it's a bundle
local function own(session: Sessions.Session, pass: Items.Pass)
	session.passes[pass.key] = true
	for _, key in pass.gives or {} do
		session.passes[key] = true
	end
	if session.passes.PetNova then
		session.data.found.nova = true
		session.data.owned.pet_nova = true
	end
	local once = "bundle_" .. pass.key
	if pass.cash and not session.data.owned[once] then
		session.data.owned[once] = true
		session.data.cash += pass.cash
	end
end

-- Robux: ask Roblox to show its own purchase window
buyRemote.OnServerEvent:Connect(function(player: Player, key: unknown)
	local session = Sessions.all[player]
	if not session then
		return
	elseif not session.canSave and not RunService:IsStudio() then
		Sessions.notify(player, "Roblox couldn't open your save, so the shop is closed for now. Rejoin in a minute")
		return
	end
	local function owns(other: string): boolean
		return session.passes[other] == true
	end
	for _, pass in Items.Passes do
		if
			pass.key == key
			and pass.id ~= 0
			and (not pass.line or pass == Items.next(pass.line, owns))
			and (not pass.gives or Items.bundleOpen(pass.gives, owns))
			and (pass.line ~= "Keys" or Rewards.mayBuyRandom(player)) -- more keys means more crates
		then
			MarketplaceService:PromptGamePassPurchase(player, pass.id)
		end
	end
	for _, product in Items.Products do
		if product.key == key and product.id ~= 0 and (not (product.crate or product.spins) or Rewards.mayBuyRandom(player)) then
			MarketplaceService:PromptProductPurchase(player, product.id)
		end
	end
end)

-- Anyone who buys something gets the supporter pet of the week, once a week. Spending
-- more never gives more.
local function thank(player: Player, session: Sessions.Session)
	local week = Limited.week(os.time())
	if session.data.thanked < week then
		session.data.thanked = week
		Rewards.give(player, session, { pet = Limited.pet("fan", week) })
	end
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, id: number, bought: boolean)
	local session = Sessions.all[player]
	if not session or not bought then
		return
	end
	for _, pass in Items.Passes do
		if pass.id == id and not session.passes[pass.key] then
			own(session, pass)
			session.data.robuxSpent += pass.robux
			Sessions.notify(player, `Thank you! {pass.name} is yours`, GOLD)
			Rewards.announce(player, `{player.DisplayName} got {pass.name}. Thank you!`)
			thank(player, session)
			Sessions.publish(player)
		end
	end
end)

-- Only forgets a purchase that is both very old and one of very many, so one
-- that Roblox might still ask about is always remembered.
local function forgetOld(receipts: { [string]: number })
	local ids = {}
	for id in receipts do
		table.insert(ids, id)
	end
	if #ids <= RECEIPTS_KEPT then
		return
	end
	table.sort(ids, function(a, b)
		return receipts[a] < receipts[b]
	end)
	for i = 1, #ids - RECEIPTS_KEPT do
		if os.time() - receipts[ids[i]] > RECEIPT_SECONDS then
			receipts[ids[i]] = nil
		end
	end
end

-- Roblox calls this until we say the purchase was delivered. We only say so
-- once it is saved, and the receipt list stops anything being given twice.
local function deliver(receipt: any): Enum.ProductPurchaseDecision
	local later = Enum.ProductPurchaseDecision.NotProcessedYet
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local giveUp = os.clock() + LOADING_SECONDS
	while player and player.Parent and not Sessions.all[player] and os.clock() < giveUp do
		task.wait(0.5) -- bought last time, and still loading this time
	end
	local session = player and Sessions.all[player]
	-- Nothing is really paid for in Studio, where saving is often off.
	local testing = RunService:IsStudio()
	if not player or not session then
		return later
	elseif not session.canSave and not testing then
		Sessions.notify(player, "Your purchase is safe. Rejoin in a minute and it will be here", GOLD)
		return later
	end
	local data = session.data
	if not data.receipts[receipt.PurchaseId] then
		local found, bought = false, ""
		for _, product in Items.Products do
			if product.id ~= 0 and product.id == receipt.ProductId then
				found = true
				data.cash += product.cash
				data.spins += product.spins or 0
				addBoost(session, product.boostMinutes)
				data.robuxSpent += receipt.CurrencySpent or 0
				if product.crate then
					Rewards.open(player, session, product.crate)
				else
					Sessions.notify(player, `Thank you! {product.name} added`, GOLD)
				end
				bought = product.name
			end
		end
		if not found then
			return later
		end
		Rewards.announce(player, `{player.DisplayName} got {bought}. Thank you!`)
		thank(player, session)
		data.receipts[receipt.PurchaseId] = os.time()
		forgetOld(data.receipts)
		Sessions.publish(player)
	end
	if testing and (session.real or not session.canSave) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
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
	Sessions.notify(player, `Gift opened! +{Sessions.earnCash(player, gift.cash)} Ryo`, GOLD)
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
	if os.clock() < session.codeAgain then
		Sessions.notify(player, "Wait a few seconds, then try again")
		return
	end
	session.codeAgain = os.clock() + CODE_SECONDS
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

-- Passes, the egg and what was earned while away. Runs once on joining.
function Store.welcome(player: Player, session: Sessions.Session)
	local now = os.time()

	Rewards.fillJar(session, now)
	Rewards.layEgg(session, now)
	Rewards.checkPolicy(player, session)

	if Items.GroupId ~= 0 then
		task.spawn(function()
			local ok, inside = pcall(function()
				return player:IsInGroupAsync(Items.GroupId)
			end)
			if ok and inside then
				session.member = true
				Sessions.notify(player, `Thanks for being in our group! +{math.floor(Config.GroupBonus * 100 + 0.5)}% Ryo`, GOLD)
			end
		end)
	end

	for _, pass in Items.Passes do
		if pass.id ~= 0 then
			task.spawn(function()
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
				end)
				if ok and owns then
					own(session, pass)
					if pass.key == "BigJar" and session.data.jarSeconds > 0 then
						Rewards.fillJar(session, now) -- it was filled before we knew
					end
					Sessions.publish(player)
				end
			end)
		end
	end
end

return Store
