--!strict
-- Every power, in the order most players unlock them. The guide screen, the
-- buttons' unlock messages and Kairo's lessons all come from this list.
local Config = require(script.Parent.Config)

export type Skill = {
	id: string,
	name: string,
	icon: string,
	aura: number, -- aura needed
	rebirths: number, -- or rebirths needed
	about: string, -- for the guide screen
	key: string, -- how to use it, on a computer
	touch: string, -- and on a phone or tablet
	lesson: string, -- what Kairo says before you try it
	tease: string?, -- what Kairo hints at when it is the next one
	used: string, -- an attribute that changes when you use it
}
export type Place = { name: string, x: number, y: number, z: number, rebirths: number, from: string?, drawn: Vector2? }

local Skills = {}

Skills.List = {
	{
		id = "Form",
		name = "Aura Form",
		icon = "Flame",
		aura = Config.FormAura,
		rebirths = 0,
		about = "Train faster and hit harder for a few seconds",
		key = "Press T",
		touch = "Tap FORM",
		lesson = "You can hold an aura form now. You train faster in it, and hit harder.",
		used = "FormReadyAt",
	},
	{
		id = "DoubleJump",
		name = "Double Jump",
		icon = "Jump",
		aura = Config.DoubleJumpAura,
		rebirths = 0,
		about = "Jump a second time in the air",
		key = "Jump, then press Space again",
		touch = "Jump, then tap jump again",
		lesson = "Feel how light you are? Jump, then jump again before you land.",
		used = "AirJumped",
	},
	{
		id = "Fly",
		name = "Fly",
		icon = "Wing",
		aura = Config.FlyAura,
		rebirths = 0,
		about = "Look where you want to go. Hold jump to climb",
		key = "Press R",
		touch = "Tap FLY",
		lesson = "Okay. Don't panic. You can FLY now. Look where you want to go, and hold jump to climb.",
		tease = "Keep going. Before long, the ground gets optional.",
		used = "Flying",
	},
	{
		id = "Warp",
		name = "Teleport",
		icon = "Warp",
		aura = Config.WarpAura,
		rebirths = 0,
		about = "Pick an island on the map and appear there",
		key = "Press G",
		touch = "Tap WARP",
		lesson = "You're quick enough to teleport now. Open the map and pick an island.",
		tease = "Next, distance stops mattering. I can't explain it better than that.",
		used = "WarpReadyAt",
	},
	{
		id = "Slam",
		name = "Aura Slam",
		icon = "Slam",
		aura = Config.SlamAura,
		rebirths = 0,
		about = "Dive into the ground, any time you're in the air. Long falls slam by themselves",
		key = "In the air, press C",
		touch = "In the air, tap SLAM",
		lesson = "This one's loud. Get up high, then come down like a comet. Aura slam. Sorry in advance to the grass.",
		tease = "The next one is loud. You'll want to be somewhere high.",
		used = "Slamming",
	},
	{
		id = "Clone",
		name = "Aura Clone",
		icon = "Twins",
		aura = Config.CloneAura,
		rebirths = 0,
		about = "Leave a copy of yourself behind and speed away",
		key = "Press X",
		touch = "Tap CLONE",
		lesson = "The aura clone! It leaves a copy of you behind to fool your rivals while you speed away.",
		tease = "There's one more trick in there. You'll never be lonely again.",
		used = "CloneReadyAt",
	},
	{
		id = "Dash",
		name = "Aura Dash",
		icon = "Wind",
		aura = 0,
		rebirths = 1,
		about = "A quick burst of speed",
		key = "Press Q",
		touch = "Tap DASH",
		lesson = "Reborn, and faster than ever! You can dash now.",
		used = "Dashed",
	},
	{
		id = "ExtraJump",
		name = "Extra Jump",
		icon = "Jump",
		aura = 0,
		rebirths = 2,
		about = "One more jump in the air",
		key = "Keep pressing Space",
		touch = "Keep tapping jump",
		lesson = "Another rebirth, another jump. You get one more in the air now!",
		used = "AirJumped",
	},
} :: { Skill }

function Skills.has(skill: Skill, aura: number, rebirths: number): boolean
	return aura >= skill.aura and rebirths >= skill.rebirths
end

-- What it takes, in words
function Skills.need(skill: Skill): string
	if skill.rebirths > 0 then
		return `rebirth {skill.rebirths}`
	end
	return `{string.gsub(tostring(skill.aura), "^(%d+)(%d%d%d)$", "%1,%2")} aura`
end

-- The next power your aura will unlock
function Skills.next(aura: number): Skill?
	for _, skill in Skills.List do
		if skill.rebirths == 0 and aura < skill.aura then
			return skill
		end
	end
	return nil
end

-- Where you can teleport. These are clear spots on the map from scripts/build_map.py.
Skills.Places = {
	{ name = "Start", x = 0, y = 4, z = -8, rebirths = 0 },
	{ name = "Iron Gym", x = -91, y = 4, z = 0, rebirths = 0 },
	{ name = "Stamina Track", x = 88, y = 4, z = 6, rebirths = 0 },
	{ name = "Brawl Yard", x = -110, y = 4, z = -100, rebirths = 0 },
	{ name = "Aura Arena", x = 110, y = 4, z = -100, rebirths = 0 },
	{ name = "Aura Plaza", x = 2, y = 4, z = 104, rebirths = 0 },
	{ name = "AFK Island", x = -90, y = 4, z = 90, rebirths = 0 },
	{ name = "Boss Lair", x = -188, y = 4, z = 98, rebirths = 0, from = "AFK Island" },
	{ name = "Sakura Garden", x = 119.5, y = 20.5, z = 146, rebirths = 1 },
	{ name = "Lava Forge", x = 68.8, y = 36.5, z = 234, rebirths = 2 },
	{ name = "Ice Temple", x = -31, y = 52.5, z = 252, rebirths = 3 },
	{ name = "Cosmic Void", x = -108.7, y = 68.5, z = 187, rebirths = 4 },
	{ name = "Ember Isle", x = -206, y = 4, z = -12, rebirths = 0, from = "Boss Lair" },
	{ name = "Gale Isle", x = -222, y = 4, z = -134, rebirths = 0, from = "Ember Isle" },
	{ name = "Storm Isle", x = 272, y = 4, z = -124, rebirths = 0, from = "Aura Arena" },
	{ name = "Tide Isle", x = 276, y = 4, z = -4, rebirths = 0, from = "Storm Isle" },
	{ name = "Whisper Grove", x = -58, y = 4, z = 197, rebirths = 0, from = "Aura Plaza", drawn = Vector2.new(98, 330) }, -- drawn aside, since the rebirth islands float over it
} :: { Place }

-- Where wild spirits turn up: these places, by number, a few steps from where you land
Skills.WildPlaces = { 2, 3, 4, 5, 6, 7, 13, 14, 15, 16 }
Skills.WildHome = 17 -- the grove they live in, where they are most often

function Skills.wildSpot(number: number): Vector3
	local place = Skills.Places[number]
	return Vector3.new(place.x, place.y - 0.6, place.z)
end

return Skills
