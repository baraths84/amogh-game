--!strict
-- What Robux items really cost. Roblox knows the price set in the Creator
-- Dashboard, and whether the item is on sale at all. Until it answers, or if it
-- can't, the price in Items.luau stands.
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Items = require(Shared:WaitForChild("Items"))

local AGAIN = 300 -- seconds until it asks again, so price changes show up

local Sale = {}

local prices: { [string]: number } = {}
local closed: { [string]: boolean } = {}

-- Can players buy it right now?
function Sale.open(key: string): boolean
	return not closed[key]
end

-- The price to show, like "R$ 5"
function Sale.tag(key: string, listed: number): string
	return if closed[key] then "NOT ON SALE YET" else `R$ {prices[key] or listed}`
end

local function ask(key: string, id: number, kind: Enum.InfoType)
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(id, kind)
	end)
	if ok and info then
		closed[key] = info.IsForSale == false
		prices[key] = tonumber(info.PriceInRobux)
	end
end

local function askAll()
	for _, pass in Items.Passes do
		if pass.id ~= 0 then
			task.spawn(ask, pass.key, pass.id, Enum.InfoType.GamePass)
		end
	end
	for _, product in Items.Products do
		if product.id ~= 0 then
			task.spawn(ask, product.key, product.id, Enum.InfoType.Product)
		end
	end
end

function Sale.start()
	task.spawn(function()
		while true do
			askAll()
			task.wait(AGAIN)
		end
	end)
end

return Sale
