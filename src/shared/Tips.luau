--!strict
-- What Kairo teaches after the tutorial: one small thing at a time, when it
-- first matters to you. The order here is the order he'd pick. No aura numbers,
-- and nothing about the Under.
export type Tip = {
	id: string, -- saved, so never rename one
	text: string,
	point: string?, -- a main button to point at
	soon: boolean?, -- worth saying right away, not in two minutes
	-- see gives an attribute as a number, or how many are in a list
	ready: (see: (string) -> number) -> boolean,
	known: ((see: (string) -> number) -> boolean)?, -- you've already found out by yourself
}

local Tips = {}

Tips.List = {
	{
		id = "rebirth",
		text = "Your little tree is full grown. Tap it to be REBORN. You start your training over, but you come back faster.",
		point = "Rebirth",
		soon = true,
		ready = function(see)
			return see("CanRebirth") == 1
		end,
		known = function(see)
			return see("Top") > 0
		end,
	},
	{
		id = "trade",
		text = "People trust you now. You can TRADE spirits with them. Look twice before you say yes.",
		point = "TradeList",
		soon = true,
		ready = function(see)
			return see("Top") >= 3
		end,
	},
	{
		id = "code",
		text = "There's a drawer of free things in the SHOP that nobody opens. The code is TRAINEE. I wasn't very creative.",
		point = "Shop",
		ready = function()
			return true
		end,
		known = function(see)
			return see("TourCode") == 1
		end,
	},
	{
		id = "missions",
		text = "I have missions, if you're bored. My camp's by the big sword. It's temporary.",
		ready = function()
			return true
		end,
		known = function(see)
			return see("MissionsDone") > 0
		end,
	},
	{
		id = "rewards",
		text = "There's a free spin in REWARDS every day, and a present for coming back. No catch. I checked.",
		point = "Rewards",
		ready = function(see)
			return see("Level") >= 4
		end,
	},
	{
		id = "spirits",
		text = "Spirits hide on these islands. If one likes you, it follows you and helps you train. Keep training with it beside you and it levels up, and helps even more.",
		point = "Spirits",
		ready = function(see)
			return see("Level") >= 4
		end,
		known = function(see)
			return see("Pet") >= 2
		end,
	},
	{
		id = "key",
		text = "You've got a key! It opens a crate in the SHOP. The odds are written on the side.",
		point = "Shop",
		ready = function(see)
			return see("Keys") > 0 and see("Goal") >= 2
		end,
	},
	{
		id = "treetop",
		text = "Someone built stairs up the Spirit Tree. Get to the top and everything pays double for a moment. Nice view, too.",
		ready = function(see)
			return see("Aura") >= 250
		end,
	},
	{
		id = "battle",
		text = "BATTLE is where you fight other players for Ryo. That's money. You can pick your element in there too.",
		point = "Battle",
		ready = function(see)
			return see("Level") >= 3
		end,
		known = function(see)
			return see("Matches") > 0
		end,
	},
	{
		id = "chest",
		text = "There's a treasure chest over the little bridge. I don't know who keeps filling it.",
		ready = function(see)
			return see("Level") >= 3
		end,
		known = function(see)
			return see("ChestAt") > 0
		end,
	},
	{
		id = "friends",
		text = "Training alone is slow. You get faster for each friend who's here. You can invite them in the settings.",
		point = "Settings",
		ready = function(see)
			return see("Level") >= 3
		end,
		known = function(see)
			return see("Friends") > 0
		end,
	},
	{
		id = "rings",
		text = "See the gold rings above the start? Fly through the first one, and don't stop.",
		ready = function(see)
			return see("Aura") >= 500
		end,
	},
	{
		id = "boss",
		text = "Every so often a boss wakes up, and everyone goes. They drop spirits you can't find anywhere else.",
		ready = function(see)
			return see("Level") >= 4
		end,
		known = function(see)
			return see("BossWins") > 0
		end,
	},
	{
		id = "afk",
		text = "Need to go? Leave yourself on the AFK Island and you'll keep earning. If you close the game, your spirit jar still fills.",
		ready = function(see)
			return see("Level") >= 4
		end,
	},
	{
		id = "duel",
		text = "You're not alone. Walk up to someone and press DUEL. Be nice about it.",
		soon = true,
		ready = function(see)
			return see("Level") >= 3 and see("Players") > 1
		end,
	},
	{
		id = "index",
		text = "Fill a page of the INDEX and there's a prize waiting. It's in with your spirits.",
		point = "Spirits",
		ready = function(see)
			return see("Found") >= 3
		end,
	},
	{
		id = "fuse",
		text = "Some Light and Shadow spirits can FUSE. Nobody knows why. It's very cute.",
		point = "Spirits",
		ready = function(see)
			return see("Found") >= 5
		end,
	},
	{
		id = "built",
		text = "Look up past the plaza. Something got built on one of those bare rocks. That happens every time you're reborn.",
		ready = function(see)
			return see("Top") >= 1
		end,
	},
	{
		id = "tower",
		text = "That tall tower? It's under BATTLE too. I've never seen the top. Well. Once.",
		point = "Battle",
		ready = function(see)
			return see("Top") >= 1
		end,
		known = function(see)
			return see("TowerBest") > 0
		end,
	},
	{
		id = "endless",
		text = "You've gone past every aura I have a name for. From here the islands make up new ones, just for you. They never stop. Look in the SHOP, under ITEMS.",
		point = "Shop",
		ready = function(see)
			return see("Aura") >= 60000
		end,
	},
} :: { Tip }

function Tips.find(id: unknown): Tip?
	for _, tip in Tips.List do
		if tip.id == id then
			return tip
		end
	end
	return nil
end

return Tips
