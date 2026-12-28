--!strict
-- Things bought with Robux. Roblox tells us about each purchase, and money from
-- one is handed over exactly once.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Items = require(Shared:WaitForChild("Items"))
local Bases = require(script.Parent.Bases)
local Sessions = require(script.Parent.Sessions)

local Store = {}
Store.save = nil :: ((Sessions.Session) -> boolean)?

function Store.check(session: Sessions.Session)
	for key, pass in Items.Passes :: any do
		if pass.id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(session.player.UserId, pass.id)
			end)
			if ok and owns then
				session.passes[key] = true
				session.dirty = true
			end
		end
	end
end

function Store.truck(session: Sessions.Session): number
	return math.max(Items.TruckLeast, Sessions.income(session) * 60 * Items.TruckMinutes)
end

function Store.ask(session: Sessions.Session, key: any)
	local pass, product = (Items.Passes :: any)[key], (Items.Products :: any)[key]
	local item = pass or product
	if item and item.id == 0 then
		Sessions.note(session.player, `{item.name} isn't on sale yet`, "info")
		return
	end
	if pass and not session.passes[key] then
		MarketplaceService:PromptGamePassPurchase(session.player, pass.id)
	elseif product then
		local which = product.which
		if which and (session.data :: any)[which] + 10 > (Config.Upgrades :: any)[which].max then
			return -- never sell levels there's no room for
		end
		MarketplaceService:PromptProductPurchase(session.player, product.id)
	end
end

function Store.start()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, id: number, bought: boolean)
		local session = Sessions.all[player]
		if session and bought then
			for key, pass in Items.Passes :: any do
				if pass.id == id then
					session.passes[key] = true
					session.dirty = true
					Bases.show(session)
					Sessions.note(player, `{pass.name} is yours. Thank you!`, "big")
				end
			end
		end
	end)
	MarketplaceService.ProcessReceipt = function(receipt: any)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		local session = player and Sessions.all[player]
		if not player or not session then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local receipts = session.data.receipts
		if not receipts[receipt.PurchaseId] then
			local bought: any = nil
			for _, product in Items.Products :: any do
				if product.id ~= 0 and product.id == receipt.ProductId then
					bought = product
				end
			end
			if not bought then
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
			if bought.which then
				local data, most = session.data :: any, (Config.Upgrades :: any)[bought.which].max
				data[bought.which] = math.min(most, data[bought.which] + 10)
				data.paid[bought.which] = math.min(most, data.paid[bought.which] + 10)
			else
				-- Not counted as earned, so Robux can't buy a place on the leaderboard
				session.data.money += Store.truck(session)
			end
			session.dirty = true
			for id, at in receipts do -- forget very old ones
				if os.time() - at > 90 * 86400 then
					receipts[id] = nil
				end
			end
			receipts[receipt.PurchaseId] = os.time()
			Sessions.note(player, if bought.which then `{bought.name}! Thank you!` else "The Money Truck is here!", "big")
		end
		-- Only settled once it's safely saved. Until then Roblox asks again.
		if Store.save and Store.save(session) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

return Store
