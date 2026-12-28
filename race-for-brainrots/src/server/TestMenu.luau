--!strict
-- Shortcuts for testing. These only exist inside Roblox Studio.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Brainrots = require(Shared:WaitForChild("Brainrots"))
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Items = require(Shared:WaitForChild("Items"))
local Storms = require(Shared:WaitForChild("Storms"))
local Bases = require(script.Parent.Bases)
local Race = require(script.Parent.Race)
local Sessions = require(script.Parent.Sessions)
local Shop = require(script.Parent.Shop)
local Weather = require(script.Parent.Weather)

local TestMenu = {}
local tried = 0

function TestMenu.start(actions: { [string]: (Sessions.Session, any, any) -> () })
	actions.test = function(session: Sessions.Session, what: any)
		local data = session.data
		if what == "money" then
			Sessions.earn(session, math.max(1000, data.money * 9))
		elseif what == "levels" then
			data.speed, data.strength, data.backpack = data.speed + 8, data.strength + 5, math.min(Config.Upgrades.backpack.max, data.backpack + 1)
			session.dirty = true
		elseif what == "brainrots" then -- one of each rarity
			for _, rarity in Brainrots.Rarities do
				local kinds = Brainrots.ByRarity[rarity.id]
				Sessions.give(session, kinds[math.random(#kinds)].id)
			end
			Bases.show(session)
		elseif what == "rebirth" then
			data.money = Economy.rebirthPrice(data.rebirths)
			Shop.rebirth(session)
		elseif what == "ahead" then -- 200 meters farther in a race
			local race = session.race :: Race.Race?
			if race then
				Race.jump(session, math.min(1550, race.guard.d / Config.StudsPerMeter + 200))
			end
		elseif what == "storm" then -- the next calamity, one after the other
			tried = tried % #Storms.List + 1
			Weather.begin(Storms.List[tried])
		elseif what == "boosts" then -- everything in a Huss Pack
			Sessions.boost(session, Items.Products.pack)
		elseif what == "hurry" then -- only 5 seconds left
			local race = session.race :: Race.Race?
			if race then
				race.start -= math.max(0, race.start + Config.RaceSeconds - 5 - workspace:GetServerTimeNow())
			end
		end
	end
end

return TestMenu
