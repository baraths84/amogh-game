--!strict
-- The limited brainrot on the pedestal: only so many exist, in all servers together.
-- Nobody gets to pay for one that isn't there: before Roblox asks for Robux, one is
-- put aside for this player, and it stays theirs while the question is on their screen.
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Items = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Items"))
local Sessions = require(script.Parent.Sessions)

local ITEM = Items.Products.limited
local HOLD = 180 -- seconds one is put aside. Renewed while the question is open.

type Stock = { sold: { [string]: number }, held: { [string]: number } }

local Limited = {}
local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("Limited1")
end)
local asking: { [Player]: boolean } = {}

local function count(list: { [string]: number }): number
	local total = 0
	for _ in list do
		total += 1
	end
	return total
end

-- Changes the stock for all servers at once. False if Roblox is having trouble.
local function change(edit: (Stock) -> boolean): boolean
	local from = store
	if not from then
		return false
	end
	return (pcall(function()
		from:UpdateAsync("limited_" .. ITEM.kind, function(raw: any)
			local stock: Stock = if type(raw) == "table" and raw.sold and raw.held then raw else { sold = {}, held = {} }
			for id, till in stock.held do
				if till < os.time() then
					stock.held[id] = nil
				end
			end
			local keep = edit(stock)
			Workspace:SetAttribute("LimitedLeft", math.max(0, ITEM.stock - count(stock.sold)))
			return if keep then stock else nil
		end)
	end))
end

local function hold(player: Player): string
	local answer = "trouble"
	local ok = change(function(stock)
		local id = tostring(player.UserId)
		stock.held[id] = nil
		if count(stock.sold) >= ITEM.stock then
			answer = "gone"
			return false
		elseif count(stock.sold) + count(stock.held) >= ITEM.stock then
			answer = "busy"
			return false
		end
		stock.held[id] = os.time() + HOLD
		answer = "yours"
		return true
	end)
	return if ok then answer else "trouble"
end

local function release(player: Player)
	change(function(stock)
		stock.held[tostring(player.UserId)] = nil
		return true
	end)
end

function Limited.ask(session: Sessions.Session)
	local player = session.player
	if asking[player] then
		return
	end
	asking[player] = true
	local answer = hold(player)
	if answer ~= "yours" then
		asking[player] = nil
		Sessions.note(player, if answer == "gone" then "Sold out! All of them have an owner." elseif answer == "busy" then "Someone is buying the last one right now. Try again in a few minutes!" else "Roblox isn't answering. Try again in a moment!", "bad")
		return
	end
	MarketplaceService:PromptProductPurchase(player, ITEM.id)
	task.spawn(function() -- keeps it aside for as long as they think about it
		while asking[player] and player.Parent do
			task.wait(HOLD / 3)
			if asking[player] then
				hold(player)
			end
		end
	end)
end

-- They paid. Only true once every server knows it is sold.
function Limited.sold(player: Player, purchase: string): boolean
	return change(function(stock)
		stock.held[tostring(player.UserId)] = nil
		stock.sold[purchase] = player.UserId
		return true
	end)
end

function Limited.start()
	Workspace:SetAttribute("LimitedLeft", ITEM.stock)
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, id: number, bought: boolean)
		local player = Players:GetPlayerByUserId(userId)
		if player and id == ITEM.id and id ~= 0 then
			asking[player] = nil
			if not bought then
				release(player)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if asking[player] then
			asking[player] = nil
			release(player)
		end
	end)
	task.spawn(function()
		while ITEM.id ~= 0 do
			change(function()
				return false
			end)
			task.wait(60)
		end
	end)
end

return Limited
