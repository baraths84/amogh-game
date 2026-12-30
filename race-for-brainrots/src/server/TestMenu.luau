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
local tried, raced = 0, 0

function TestMenu.start(actions: { [string]: (Sessions.Session, any, any) -> () })
	actions.test = function(session: Sessions.Session, what: any)
		local data = session.data
		if what == "money" then
			Sessions.earn(session, math.max(200000, data.money * 9))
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
				Race.jump(session, math.min(2690, race.guard.d / Config.StudsPerMeter + 200))
			end
		elseif what == "storm" then -- the next disaster, one after the other
			tried = tried % #Storms.List + 1
			Weather.begin(Storms.List[tried])
		elseif what == "boosts" then -- everything in a Huss Pack
			Sessions.boost(session, Items.Products.pack)
		elseif what == "vip" then -- to look inside the V.I.P rooms without buying the pass
			session.passes.vip = if session.passes.vip then nil else true :: any
			session.dirty = true
			Sessions.note(session.player, if session.passes.vip then "TEST: V.I.P is ON" else "TEST: V.I.P is OFF", "info")
		elseif what == "surprise" then -- something really rare in the next race
			session.sure = Config.Surprises[1 + math.random(0, 1)].rarity
			Sessions.note(session.player, `TEST: a {session.sure} in your next race`, "info")
		elseif what == "special" then -- the next race is a special one
			raced = raced % #Config.Special.List + 1
			session.special = Config.Special.List[raced].id
			Sessions.note(session.player, `TEST: your next race is a {Config.Special.List[raced].name}`, "info")
		elseif what == "hurry" then -- only 5 seconds left
			local race = session.race :: Race.Race?
			if race then
				race.start -= math.max(0, race.start + race.seconds - 5 - workspace:GetServerTimeNow())
			end
		end
	end
end

return TestMenu
