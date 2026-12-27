--!strict
-- {guide} becomes the name of whoever gives the tour: one of your Roblox
-- friends, or Josh if you have none.
-- What the guide says and where he takes new players. Each path starts where the one
-- before it ends. After moving anything on the map, check the paths by running
-- python3 tests/run.py, and get new ones from tests/routes.py.
local Config = require(script.Parent.Config)

-- touch is the version for phones and tablets
export type Line = { text: string, touch: string?, point: string? } -- point is a menu button to point at
-- A goal with seconds moves on after that long, and is skipped if it's already done
export type Goal = { text: string, touch: string?, stat: string, need: number, zone: string?, mat: boolean?, point: string?, seconds: number? }
export type Stop = {
	name: string,
	walk: Line, -- said as you set off
	path: { { number } }, -- x and z of each corner
	lines: { Line }, -- said when you get there
	goal: Goal?, -- something to try before moving on
	praise: Line?,
}

local Tour = {}

Tour.Home = { 0, -20 }
Tour.Cash = 100 -- for finishing. Skipping gives nothing.

Tour.Hello = {
	{ text = "Hey! I'm {guide}. So you're the new trainee." },
	{ text = "Stick with me and I'll show you how to become a legend." },
} :: { Line }

Tour.Stops = {
	{
		name = "Iron Gym",
		walk = { text = "First stop, the Iron Gym. Follow me!" },
		path = { { -50, -2 }, { -90, 0 } },
		lines = {
			{ text = "This is where you build strength. It makes your aura blasts hit harder." },
		},
		goal = { text = "Stop on a mat and pop 8 bubbles", stat = "Pops", need = 8, zone = "Strength", mat = true },
		praise = { text = "Nice! Pop faster to build a combo, up to 3x. Press STOP and follow me." },
	},
	{
		name = "Bot Battle",
		walk = { text = "Let's test that strength. Hold Shift to sprint!", touch = "Let's test that strength. Press SPRINT to go faster!" },
		path = { { -46, -2 }, { -40, -24 }, { -34, -30 }, { -34, -32 }, { -90, -90 }, { -110, -96 } },
		lines = {
			{ text = "This is Bot Battle. Beating these fighters trains strength, stamina and aura all at once." },
		},
		goal = {
			text = "Go in and beat a fighter. Aim and click to fire!",
			touch = "Go in and beat a fighter. Aim and hold BLAST!",
			stat = "Knockouts",
			need = 1,
			zone = "Brawl",
		},
		praise = {
			text = "Great shot! Press E for a burst when it's full, and F for a shield. Come back out!",
			touch = "Great shot! Press BURST when it's full, and SHIELD to block. Come back out!",
		},
	},
	{
		name = "Stamina Track",
		walk = { text = "Next up, the Stamina Track." },
		path = { { -90, -90 }, { -30, -36 }, { 26, -16 }, { 30, -12 }, { 32, -10 }, { 48, -2 }, { 84, 2 }, { 86, 4 }, { 88, 6 } },
		lines = {
			{ text = "Running builds stamina, so you can sprint longer and take more hits." },
			{ text = "The best players get their name on the leaderboards at the start island." },
		},
		goal = { text = "Run on the track and dodge the runners", stat = "Stamina", need = 40, zone = "Stamina" },
		praise = { text = "Good moves! Dodge a few in a row for a combo, up to 3x." },
	},
	{
		name = "Aura Plaza",
		walk = { text = "Now for the best part. Aura." },
		path = { { 86, 4 }, { 82, 2 }, { 46, 2 }, { 6, 42 }, { 2, 48 }, { 2, 90 }, { 8, 102 } },
		lines = {
			{ text = "Aura is your power. Stand still anywhere and you'll meditate to earn it." },
		},
		goal = { text = "Stand still in the plaza and earn 10 aura", stat = "Aura", need = 10, zone = "Aura" },
		praise = { text = "Feel that? The more aura you have, the cooler you look." },
	},
	{
		name = "Rebirth Islands",
		walk = { text = "One last thing to show you. Look up!" },
		path = { { 18, 106 }, { 34, 124 } },
		lines = {
			{ text = "Those islands give even more aura. Each rebirth unlocks the next one." },
			{ text = "Press REBIRTH by your level to see what you need and what you get." },
			{ text = "Going away? Leave yourself on the AFK Island and you'll keep earning." },
			{ text = "Press BATTLE to fight other players for cash. No players? You fight bots.", point = "Battle" },
			{ text = "The SHOP has new auras and titles. Time prizes and codes are in there too.", point = "Shop" },
			{ text = "Here's a free code, just for you: TRAINEE", point = "Shop" },
		},
		goal = {
			text = "Open the SHOP, tap FREE PRIZES and enter TRAINEE",
			stat = "TourCode",
			need = 1,
			point = "Shop",
			seconds = 60,
		},
		praise = { text = "That's everything. Go build your aura, trainee!" },
	},
} :: { Stop }

return Tour
