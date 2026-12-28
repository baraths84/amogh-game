--!strict
-- Things bought with Robux. Roblox tells us about each purchase, and money from
-- one is handed over exactly once.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))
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
	if pass and pass.id ~= 0 and not session.passes[key] then
		MarketplaceService:PromptGamePassPurchase(session.player, pass.id)
	elseif product and product.id ~= 0 then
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
			if receipt.ProductId ~= Items.Products.cash.id then
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
			local amount = Store.truck(session)
			-- Not counted as earned, so Robux can't buy a place on the leaderboard
			session.data.money += amount
			session.dirty = true
			for id, at in receipts do -- forget very old ones
				if os.time() - at > 90 * 86400 then
					receipts[id] = nil
				end
			end
			receipts[receipt.PurchaseId] = os.time()
			Sessions.note(player, "The Money Truck is here!", "big")
		end
		-- Only settled once it's safely saved. Until then Roblox asks again.
		if Store.save and Store.save(session) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

return Store
