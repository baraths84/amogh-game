--!strict
-- What Josh says and where he takes new players. Each path starts where the one
-- before it ends. After moving anything on the map, check the paths by running
-- python3 tests/run.py, and get new ones from tests/routes.py.
local Config = require(script.Parent.Config)

-- touch is the version for phones and tablets
export type Line = { text: string, touch: string?, point: string? } -- point is a menu button to point at
export type Goal = { text: string, touch: string?, stat: string, need: number, zone: string?, mat: boolean? }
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
	{ text = "Hey! I'm Josh. So you're the new trainee." },
	{ text = "Stick with me and I'll show you how to become a legend." },
} :: { Line }

Tour.Stops = {
	{
		name = "Iron Gym",
		walk = { text = "First stop, the Iron Gym. Follow me!" },
		path = { { -48, -4 }, { -72, 0 } },
		lines = {
			{ text = "This is where you build strength. It makes your aura blasts hit harder." },
		},
		goal = { text = "Stop on a mat and pop 8 bubbles", stat = "Pops", need = 8, zone = "Strength", mat = true },
		praise = { text = "Nice! Pop faster to build a combo, up to 3x. Press STOP and follow me." },
	},
	{
		name = "Bot Battle",
		walk = { text = "Let's test that strength. Hold Shift to sprint!", touch = "Let's test that strength. Press SPRINT to go faster!" },
		path = { { -48, 4 }, { -46, 8 }, { -50, 28 }, { -56, 30 }, { -182, 32 }, { -188, 38 }, { -256, 44 } },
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
		path = { { -188, 38 }, { -154, 20 }, { -138, 4 }, { -136, -2 }, { -124, -24 }, { -118, -30 }, { -64, -36 }, { 0, -54 } },
		lines = {
			{ text = "Running builds stamina, so you can sprint longer and take more hits." },
			{ text = "The leaderboards are right behind us. Get your name up there!" },
		},
		goal = { text = "Run on the track and dodge the runners", stat = "Stamina", need = 40, zone = "Stamina" },
		praise = { text = "Good moves! Dodge a few in a row for a combo, up to 3x." },
	},
	{
		name = "Aura Plaza",
		walk = { text = "Now for the best part. Aura." },
		path = { { 4, -28 }, { 60, 8 } },
		lines = {
			{ text = "Aura is your power. Stand still anywhere and you'll meditate to earn it." },
		},
		goal = { text = "Stand still in the plaza and earn 10 aura", stat = "Aura", need = 10, zone = "Aura" },
		praise = { text = "Feel that? The more aura you have, the cooler you look." },
	},
	{
		name = "Rebirth Arenas",
		walk = { text = "One last thing to show you." },
		path = { { 64, 22 }, { 150, 22 }, { 198, 0 } },
		lines = {
			{ text = "These arenas give even more aura. Each rebirth unlocks the next one." },
			{ text = `Rebirth at {Config.RebirthBaseNeed} strength and stamina. You start over, but train {Config.RebirthMultiplier}x faster with a new power.` },
			{ text = "Press BATTLE to fight other players for cash. No players? You fight bots.", point = "Battle" },
			{ text = "Spend your cash in the SHOP on new auras and titles.", point = "Shop" },
			{ text = "And check REWARDS for free gifts.", point = "Rewards" },
			{ text = "That's everything. Go build your aura, trainee!" },
		},
	},
} :: { Stop }

return Tour
