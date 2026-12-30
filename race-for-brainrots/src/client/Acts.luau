--!strict
-- What every brainrot does now and then: the potato throws his top hat, the frog king leaps, the
-- log swings its bat. Each has a move for its whole body and something of its own that flies. The
-- brainrots are one piece each, so those things are made here from a few plain parts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Storms = require(Shared:WaitForChild("Storms"))
local Themes = require(Shared:WaitForChild("Themes"))
local Rig = require(script.Parent.Rig)

export type Act = { move: string, way: string, thing: string }
type Bit = { shape: string, size: Vector3, at: Vector3, color: Color3, turn: Vector3?, neon: boolean? }

local Acts = {}
local LASTS = 1.9 -- seconds
local HIDDEN = CFrame.new(0, -60, 0) -- under the ground

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local BLACK, RED, GOLD, WHITE = rgb(30, 28, 36), rgb(222, 40, 46), rgb(255, 200, 46), rgb(248, 246, 250)
local YELLOW, GREEN, BLUE, BROWN = rgb(255, 224, 60), rgb(76, 190, 70), rgb(60, 170, 255), rgb(136, 84, 46)
local PINK, PURPLE, ORANGE, GREY = rgb(255, 130, 190), rgb(140, 80, 230), rgb(255, 140, 40), rgb(150, 156, 172)

local function block(w: number, h: number, d: number, color: Color3, y: number?, x: number?, turn: number?, neon: boolean?): Bit
	return { shape = "Block", size = Vector3.new(w, h, d), at = Vector3.new(x or 0, y or 0, 0), color = color, turn = if turn then Vector3.new(0, 0, turn) else nil, neon = neon }
end
local function ball(size: number, color: Color3, y: number?, x: number?, neon: boolean?): Bit
	return { shape = "Ball", size = Vector3.new(size, size, size), at = Vector3.new(x or 0, y or 0, 0), color = color, neon = neon }
end
-- Lies flat, like a plate
local function disc(wide: number, thick: number, color: Color3, y: number?, neon: boolean?): Bit
	return { shape = "Cylinder", size = Vector3.new(thick, wide, wide), at = Vector3.new(0, y or 0, 0), color = color, turn = Vector3.new(0, 0, 90), neon = neon }
end

-- The things, for a brainrot that is 5 studs tall
Acts.Things = {
	tophat = { disc(1.7, 0.14, BLACK), disc(1.1, 1, BLACK, 0.5), disc(1.16, 0.2, RED, 0.2) },
	bowler = { disc(1.8, 0.12, BLACK), ball(1.15, BLACK, 0.2), disc(1.18, 0.16, GREY, 0.14) },
	redhat = { disc(1.8, 0.12, RED), disc(1.1, 0.6, RED, 0.3), disc(1.14, 0.16, BLACK, 0.14) },
	sheriff = { disc(1.9, 0.12, BROWN), disc(1, 0.7, BROWN, 0.36), disc(1.04, 0.16, GOLD, 0.14) },
	sombrero = { disc(2.8, 0.16, rgb(236, 176, 60)), disc(2.3, 0.18, RED, 0.03), disc(1, 0.8, rgb(236, 176, 60), 0.4) },
	chefhat = { disc(1, 0.6, WHITE), ball(1.25, WHITE, 0.6) },
	crown = { disc(1.2, 0.4, GOLD), block(0.24, 0.5, 0.24, GOLD, 0.4, 0.45), block(0.24, 0.5, 0.24, GOLD, 0.4, -0.45), ball(0.3, RED, 0.02, 0.5) },
	cane = { block(0.16, 2, 0.16, BROWN), block(0.6, 0.16, 0.16, BROWN, 1, 0.22) },
	glasses = { block(0.7, 0.5, 0.12, BLACK, 0, -0.45), block(0.7, 0.5, 0.12, BLACK, 0, 0.45), block(0.4, 0.12, 0.12, BLACK, 0.12) },
	case = { block(1.2, 0.8, 0.36, BROWN), block(0.5, 0.14, 0.14, BLACK, 0.5), block(0.2, 0.2, 0.4, GOLD, 0.1) },
	bat = { block(0.24, 1.1, 0.24, BROWN, -0.5), block(0.46, 1.2, 0.46, rgb(206, 150, 90), 0.6) },
	sticks = { block(0.14, 1.6, 0.14, rgb(226, 180, 120), 0, 0, 35), block(0.14, 1.6, 0.14, rgb(226, 180, 120), 0, 0, -35) },
	weight = { block(1.6, 0.2, 0.2, GREY), block(0.36, 0.9, 0.9, BLACK, 0, 0.7), block(0.36, 0.9, 0.9, BLACK, 0, -0.7) },
	lasso = { disc(2.6, 0.1, rgb(206, 160, 90)), disc(2.1, 0.12, rgb(236, 200, 140)) },
	coin = { disc(0.8, 0.16, GOLD), disc(0.5, 0.2, YELLOW) },
	bar = { block(0.9, 0.36, 0.44, GOLD) },
	bill = { block(0.9, 0.06, 0.46, GREEN), block(0.3, 0.08, 0.3, rgb(180, 240, 170)) },
	paper = { block(0.7, 0.05, 0.9, WHITE) },
	banana = { block(0.3, 0.7, 0.3, YELLOW, 0.24, 0.1, 24), block(0.3, 0.7, 0.3, YELLOW, -0.24, 0.1, -24) },
	peel = { disc(0.5, 0.2, YELLOW), block(1.2, 0.1, 0.3, YELLOW), { shape = "Block", size = Vector3.new(0.3, 0.1, 1.2), at = Vector3.zero, color = YELLOW } },
	tomato = { ball(0.6, RED), block(0.3, 0.1, 0.3, GREEN, 0.3) },
	melon = { block(0.9, 0.4, 0.24, RED), block(0.9, 0.16, 0.26, GREEN, -0.26) },
	orange = { ball(0.95, ORANGE), block(0.36, 0.1, 0.24, GREEN, 0.5) },
	pineapple = { disc(0.9, 0.2, YELLOW), disc(0.34, 0.24, rgb(255, 250, 200)) },
	coconut = { ball(0.9, BROWN), disc(0.5, 0.1, WHITE, 0.42) },
	toastie = { block(1.1, 1, 0.24, rgb(196, 130, 62)), block(0.86, 0.76, 0.28, rgb(250, 214, 140)) },
	egg = { disc(1.2, 0.14, WHITE), ball(0.5, rgb(255, 190, 40), 0.1) },
	cheese = { block(0.6, 0.5, 0.6, rgb(255, 206, 60)) },
	pizza = { disc(1.5, 0.16, rgb(226, 160, 70)), disc(1.25, 0.18, rgb(255, 210, 80), 0.03), disc(0.36, 0.2, RED, 0.06) },
	slice = { block(0.8, 0.14, 0.7, rgb(255, 210, 80)), block(0.84, 0.24, 0.18, rgb(206, 140, 60), 0.02) },
	milk = { block(0.5, 0.7, 0.5, WHITE), block(0.3, 0.3, 0.3, BLUE, 0.46) },
	fish = { ball(0.6, BLUE), block(0.5, 0.36, 0.2, BLUE, 0, 0.36), block(0.2, 0.6, 0.12, rgb(40, 120, 220), 0, 0.64) },
	beachball = { ball(1.1, WHITE), disc(1.12, 0.3, RED) },
	baseball = { ball(0.5, WHITE), disc(0.52, 0.1, RED) },
	note = { ball(0.36, BLACK, -0.36, -0.12), block(0.1, 0.8, 0.1, BLACK), block(0.36, 0.16, 0.1, BLACK, 0.36, 0.16) },
	heart = { block(0.42, 0.42, 0.2, rgb(255, 70, 110), 0, 0, 45), ball(0.36, rgb(255, 70, 110), 0.2, 0.17), ball(0.36, rgb(255, 70, 110), 0.2, -0.17) },
	petal = { block(0.4, 0.1, 0.4, PINK, 0, 0, 20) },
	flower = { ball(0.3, YELLOW), disc(0.7, 0.14, PINK) },
	feather = { block(0.24, 0.7, 0.08, WHITE) },
	leaf = { block(0.5, 0.08, 0.36, GREEN), block(0.1, 0.1, 0.5, rgb(40, 130, 44)) },
	clover = { ball(0.34, GREEN, 0.14), ball(0.34, GREEN, -0.08, 0.18), ball(0.34, GREEN, -0.08, -0.18) },
	bubble = { ball(0.5, rgb(170, 226, 255)) },
	foam = { ball(0.6, rgb(255, 120, 90)) },
	drop = { ball(0.4, BLUE) },
	ink = { ball(0.6, rgb(60, 30, 90)) },
	snow = { ball(0.7, WHITE) },
	puff = { ball(0.8, rgb(236, 244, 255)), ball(0.6, rgb(236, 244, 255), -0.1, 0.45) },
	ice = { block(0.5, 0.5, 0.5, rgb(160, 226, 255)) },
	jelly = { block(0.5, 0.5, 0.5, rgb(90, 220, 110)) },
	gear = { disc(0.8, 0.2, GREY), block(1, 0.18, 0.24, GREY), block(0.3, 0.24, 0.3, GOLD) },
	bolt = { block(0.24, 0.6, 0.16, YELLOW, 0.24, 0.1, -20, true), block(0.24, 0.6, 0.16, YELLOW, -0.24, -0.06, -20, true) },
	spark = { block(0.3, 0.3, 0.3, YELLOW, 0, 0, 45, true) },
	fire = { block(0.6, 0.6, 0.6, ORANGE, 0, 0, 45, true), block(0.36, 0.36, 0.66, YELLOW, 0, 0, 45, true) },
	lava = { ball(0.6, rgb(255, 90, 20), 0, 0, true) },
	star = { block(0.6, 0.6, 0.16, YELLOW, 0, 0, 0, true), block(0.6, 0.6, 0.18, YELLOW, 0, 0, 45, true) },
	badge = { block(0.55, 0.55, 0.14, GOLD), block(0.55, 0.55, 0.16, GOLD, 0, 0, 45) },
	magic = { block(0.4, 0.4, 0.4, rgb(190, 120, 255), 0, 0, 45, true) },
	soul = { ball(0.55, rgb(150, 240, 255), 0, 0, true) },
	hoop = { disc(2.6, 0.1, rgb(80, 210, 255), 0, true) },
	laser = { block(0.16, 0.16, 1.2, rgb(110, 255, 110), 0, 0, 0, true) },
	throwstar = { block(1, 0.24, 0.1, GREY), block(0.24, 1, 0.1, GREY) },
	rocket = { block(0.4, 1, 0.4, RED), block(0.3, 0.3, 0.3, WHITE, 0.62), block(0.3, 0.4, 0.3, ORANGE, -0.66, 0, 0, true) },
	roll = { disc(0.8, 0.8, WHITE), disc(0.3, 0.84, BROWN) },
	horseshoe = { block(0.2, 0.9, 0.16, GREY, 0, 0.36), block(0.2, 0.9, 0.16, GREY, 0, -0.36), block(0.9, 0.2, 0.16, GREY, 0.4) },
	minicow = { block(0.8, 0.5, 0.5, WHITE), block(0.36, 0.36, 0.52, BLACK, 0, 0.1), block(0.36, 0.36, 0.36, PINK, 0.1, 0.5) },
	world = { ball(0.8, PURPLE), disc(1.4, 0.08, GOLD) },
	gem = { block(0.5, 0.5, 0.5, rgb(255, 120, 250), 0, 0, 45, true) },
	cup = { disc(0.9, 0.7, GOLD, 0.3), block(0.24, 0.5, 0.24, GOLD, -0.2), disc(0.7, 0.2, BROWN, -0.5) },
	gift = { block(0.7, 0.7, 0.7, GREEN), block(0.2, 0.74, 0.74, RED), block(0.6, 0.24, 0.2, RED, 0.46) },
} :: { [string]: { Bit } }

local function act(move: string, way: string, thing: string): Act
	return { move = move, way = way, thing = thing }
end
Acts.List = {
	sock = act("wiggle", "toss", "cane"), egg = act("stomp", "toss", "bowler"), apple = act("roll", "burst", "tomato"), duck = act("dash", "burst", "feather"),
	cactus = act("wiggle", "burst", "flower"), lemon = act("dance", "toss", "banana"), camel = act("bow", "rain", "leaf"), snake = act("stomp", "toss", "sheriff"),
	toast = act("jump", "toss", "toastie"), teapot = act("fly", "rise", "puff"), hippo = act("shake", "toss", "egg"), banana = act("fall", "shoot", "peel"),
	snail = act("jump", "rain", "banana"), koala = act("dance", "orbit", "banana"), giraffe = act("flip", "shoot", "banana"), pencil = act("spin", "burst", "leaf"),
	star = act("swim", "burst", "bubble"), hedgehog = act("jump", "orbit", "pineapple"), roll = act("shake", "shoot", "roll"), gamepad = act("nod", "burst", "note"),
	tv = act("dash", "rain", "petal"), piggy = act("bow", "toss", "tophat"), fox = act("spin", "twirl", "lasso"), mystery = act("shake", "launch", "rocket"),
	popsicle = act("dance", "toss", "glasses"), mouse = act("bow", "rain", "paper"), penguin = act("dash", "toss", "redhat"), yeti = act("jump", "shoot", "snow"),
	jellyfish = act("swim", "rise", "bubble"), crab = act("flip", "toss", "beachball"), shark = act("dash", "toss", "fish"), octopus = act("spin", "orbit", "ink"),
	carrot = act("jump", "twirl", "lasso"), candy = act("bow", "burst", "badge"), crow = act("nod", "toss", "coin"), pumpkin = act("roll", "burst", "melon"),
	cheese = act("wiggle", "rain", "cheese"), cow = act("shake", "burst", "ice"), fondue = act("spin", "orbit", "petal"), yoyo = act("jump", "burst", "spark"),
	train = act("jump", "burst", "jelly"), jackbox = act("shake", "orbit", "gear"), bee = act("dash", "rise", "foam"), guitar = act("spin", "shoot", "baseball"),
	frog = act("leap", "toss", "crown"), owl = act("nod", "toss", "tophat"), mole = act("dash", "burst", "bill"), ring = act("swim", "orbit", "bar"),
	diamond = act("shake", "orbit", "crown"), mushroom = act("dance", "toss", "pizza"), gnome = act("wiggle", "orbit", "leaf"), ladybug = act("stomp", "rain", "banana"),
	bulb = act("dance", "burst", "heart"), clock = act("nod", "rain", "clover"), gorilla = act("stomp", "shoot", "coin"), cube = act("shake", "rise", "hoop"),
	dodo = act("stomp", "shoot", "drop"), mammoth = act("dance", "orbit", "flower"), trex = act("roar", "shoot", "melon"), volcano = act("shake", "burst", "lava"),
	pig = act("spin", "shoot", "drop"), balloon = act("sway", "toss", "coconut"), cloud = act("fly", "burst", "star"), phoenix = act("leap", "burst", "fire"),
	taxi = act("spin", "burst", "petal"), bear = act("stomp", "toss", "weight"), rhino = act("flip", "burst", "fire"), whale = act("barrel", "orbit", "puff"),
	anchor = act("dash", "toss", "melon"), parrot = act("dance", "toss", "sombrero"), chest = act("bow", "rain", "coin"), cannon = act("nod", "burst", "paper"),
	pizza = act("flip", "orbit", "slice"), turtle = act("spin", "toss", "bat"), panda = act("dash", "burst", "coin"), fries = act("spin", "orbit", "heart"),
	king = act("bow", "toss", "crown"), koi = act("flip", "rain", "fish"), lantern = act("float", "orbit", "soul"), sushi = act("flip", "shoot", "throwstar"),
	dragon = act("nod", "orbit", "coin"), battery = act("spin", "burst", "bolt"), vacuum = act("float", "rise", "hoop"), robocat = act("fly", "orbit", "star"),
	ghost = act("dance", "burst", "bolt"), lion = act("sway", "toss", "fish"), sloth = act("wiggle", "toss", "banana"), honeypot = act("jump", "toss", "orange"),
	unicorn = act("leap", "toss", "horseshoe"), potion = act("float", "shoot", "laser"), rabbit = act("sway", "orbit", "crown"), wizard = act("float", "burst", "magic"),
	eel = act("shake", "rain", "bolt"), ufo = act("float", "rise", "minicow"), tornado = act("fly", "orbit", "milk"), planet = act("float", "orbit", "world"),
	astrochick = act("sway", "toss", "case"), drummer = act("nod", "toss", "sticks"), baby = act("roar", "shoot", "fire"), goldbat = act("stomp", "burst", "coin"),
	-- The ones you can't find in a race
	supremo = act("float", "burst", "gem"), topcash = act("jump", "rain", "bill"), topcup = act("leap", "toss", "cup"), rainbow = act("float", "burst", "heart"),
} :: { [string]: Act }
local OTHERS = act("flip", "burst", "gift") -- whoever isn't in the list
for _, theme in Themes.List do -- the ones in a lucky block do what the one they're shaped after does
	for n, prize in (theme :: any).block do
		Acts.List[`{theme.id}{n}`] = Acts.List[`{theme.id}{n}`] or Acts.List[prize.like]
	end
end
local MANY = { toss = 1, twirl = 1, launch = 1, orbit = 3, shoot = 3, rise = 3, rain = 5, burst = 6 }

function Acts.of(kind: string): Act
	return Acts.List[(Storms.split(kind))] or OTHERS
end

-- How its body goes, from 0 to 1. Always back where it started. tall is its height.
local PI = math.pi
local function around(tall: number, up: number, turn: CFrame): CFrame -- turns around its middle
	return CFrame.new(0, up + tall / 2, 0) * turn * CFrame.new(0, -tall / 2, 0)
end
local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end
local MOVES: { [string]: (number, number) -> CFrame } = {
	wiggle = function(t)
		return CFrame.Angles(0, math.sin(t * PI * 4) * 0.35, math.sin(t * PI * 6) * 0.2)
	end,
	stomp = function(t, tall)
		local step = math.abs(math.sin(t * PI * 4))
		return CFrame.new(0, step * tall * 0.12, 0) * CFrame.Angles(0, 0, math.sin(t * PI * 4) * 0.16)
	end,
	roll = function(t, tall)
		return CFrame.new(math.sin(t * PI * 2) * tall * 0.24, 0, 0) * around(tall, 0, CFrame.Angles(0, 0, -math.sin(t * PI * 2) * 1.5))
	end,
	dash = function(t, tall)
		return CFrame.new(0, math.abs(math.sin(t * PI * 6)) * tall * 0.05, -math.sin(t * PI) ^ 2 * tall * 0.34) * CFrame.Angles(-math.sin(t * PI * 2) * 0.3, 0, 0)
	end,
	dance = function(t, tall)
		return CFrame.new(math.sin(t * PI * 4) * tall * 0.12, math.abs(math.sin(t * PI * 4)) * tall * 0.06, 0) * CFrame.Angles(0, math.sin(t * PI * 2) * 0.7, math.sin(t * PI * 4) * 0.16)
	end,
	bow = function(t)
		return CFrame.Angles(-math.sin(t * PI) ^ 2 * 0.55, 0, 0)
	end,
	jump = function(t, tall)
		return CFrame.new(0, math.abs(math.sin(t * PI * 2)) * tall * (if t < 0.5 then 0.5 else 0.22), 0)
	end,
	leap = function(t, tall)
		return CFrame.new(0, math.sin(t * PI) * tall * 0.95, 0) * CFrame.Angles(-math.sin(t * PI * 2) * 0.3, 0, 0)
	end,
	flip = function(t, tall)
		return around(tall, math.sin(t * PI) * tall * 0.75, CFrame.Angles(smooth(t) * PI * 2, 0, 0))
	end,
	barrel = function(t, tall)
		return around(tall, math.sin(t * PI) * tall * 0.6, CFrame.Angles(0, 0, smooth(t) * PI * 2))
	end,
	spin = function(t, tall)
		return CFrame.new(0, math.sin(t * PI) * tall * 0.14, 0) * CFrame.Angles(0, smooth(t) * PI * 6, 0)
	end,
	fly = function(t, tall)
		return CFrame.new(0, math.sin(t * PI) * tall * 0.7, 0) * CFrame.Angles(-math.sin(t * PI) * 0.4, smooth(t) * PI * 2, 0)
	end,
	float = function(t, tall)
		return CFrame.new(0, math.sin(t * PI) * tall * 0.4, 0) * CFrame.Angles(0, math.sin(t * PI * 2) * 0.5, math.sin(t * PI * 4) * 0.08)
	end,
	swim = function(t, tall)
		return CFrame.new(0, math.sin(t * PI) * tall * 0.45, 0) * CFrame.Angles(0, math.sin(t * PI * 6) * 0.3, math.sin(t * PI * 2) * 0.35)
	end,
	shake = function(t)
		return CFrame.new(math.sin(t * PI * 22) * 0.12 * math.sin(t * PI), 0, 0) * CFrame.Angles(0, 0, math.sin(t * PI * 18) * 0.07 * math.sin(t * PI))
	end,
	nod = function(t, tall)
		return CFrame.new(0, math.abs(math.sin(t * PI * 5)) * tall * 0.03, 0) * CFrame.Angles(-math.sin(t * PI * 5) ^ 2 * 0.3, 0, 0)
	end,
	sway = function(t)
		return CFrame.Angles(math.sin(t * PI) * 0.16, 0, math.sin(t * PI * 2) * 0.34)
	end,
	fall = function(t)
		local down = math.clamp(t / 0.22, 0, 1) ^ 2 * (1 - smooth(math.clamp((t - 0.66) / 0.34, 0, 1)))
		return CFrame.Angles(down * PI * 0.46, 0, 0)
	end,
	roar = function(t, tall)
		return CFrame.new(0, 0, -math.sin(t * PI) * tall * 0.08) * CFrame.Angles(math.sin(t * PI * 2) * 0.32, math.sin(t * PI * 10) * 0.05, 0)
	end,
}
Acts.Moves = MOVES

-- Where thing number i is, and nil while it isn't there. size is 1 for one that is 5 studs tall.
local WAYS: { [string]: (number, number, number, number) -> CFrame? } = {
	toss = function(t, _, tall) -- off its head, high up, and back on
		if t < 0.06 or t > 0.96 then
			return nil
		end
		local s = (t - 0.06) / 0.9
		return CFrame.new(0, tall * (0.92 + math.sin(s * PI) * 0.95), 0) * CFrame.Angles(smooth(s) * PI * 4, 0, 0)
	end,
	twirl = function(t, _, tall)
		return CFrame.new(math.sin(t * PI * 8) * tall * 0.05, tall * (1.05 + math.sin(t * PI) * 0.12), 0) * CFrame.Angles(math.sin(t * PI * 8) * 0.25, t * PI * 10, math.cos(t * PI * 8) * 0.25)
	end,
	launch = function(t, _, tall)
		if t < 0.25 then
			return nil
		end
		local s = (t - 0.25) / 0.75
		return CFrame.new(math.sin(s * PI * 5) * tall * 0.05, tall * (0.9 + s * s * 2.2), 0)
	end,
	orbit = function(t, i, tall)
		local a, r = i / 3 * PI * 2 + t * PI * 4, tall * 0.62 * math.sin(math.min(1, math.min(t, 1 - t) * 6) * PI / 2)
		return CFrame.new(math.cos(a) * r, tall * 0.55 + math.sin(a * 2) * tall * 0.1, math.sin(a) * r) * CFrame.Angles(t * 6, a, 0)
	end,
	shoot = function(t, i, tall)
		local s = (t - 0.12 - i * 0.16) / 0.42
		if s < 0 or s > 1 then
			return nil
		end
		return CFrame.new(math.sin(i * 2.6) * tall * 0.16 * s, tall * (0.55 + math.sin(s * PI) * 0.16 - s * 0.3), -tall * (0.25 + s * 1.3)) * CFrame.Angles(0, 0, s * PI * 4)
	end,
	rise = function(t, i, tall)
		local s = (t - i * 0.14) / 0.58
		if s < 0 or s > 1 then
			return nil
		end
		return CFrame.new(math.sin(i * 2.2 + s * 4) * tall * 0.08, tall * (0.1 + s * 1.35), -tall * 0.05) * CFrame.Angles(0, s * PI, 0)
	end,
	rain = function(t, i, tall)
		local s = (t - i * 0.09) / 0.55
		if s < 0 or s > 1 then
			return nil
		end
		return CFrame.new(math.cos(i * 2.4) * tall * 0.42, tall * (1.7 - s * s * 1.65), math.sin(i * 2.4) * tall * 0.36) * CFrame.Angles(s * 5 + i, i, s * 4)
	end,
	burst = function(t, i, tall)
		local s = (t - 0.22) / 0.62
		if s < 0 or s > 1 then
			return nil
		end
		local a = i / 6 * PI * 2 + 0.4
		local r = tall * (0.1 + s * 0.75)
		return CFrame.new(math.cos(a) * r, tall * (0.75 + s * 1.7 - s * s * 2.2), math.sin(a) * r) * CFrame.Angles(s * 7, a, s * 5)
	end,
}

-- Its things become parts of the rig, so they move and go away together with it
local function equip(rig: Rig.Rig, one: Act)
	local size = rig.height / 5
	for i = 1, MANY[one.way] do
		local group = `act{i}` -- these stay where they are when it moves
		rig.joints[group] = Vector3.zero
		for _, bit in Acts.Things[one.thing] do
			local part = Instance.new("Part")
			part.Name = "Thing"
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
			part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			if bit.shape == "Cylinder" then
				part.Shape = Enum.PartType.Cylinder
			elseif bit.shape == "Ball" then
				part.Shape = Enum.PartType.Ball
			end
			part.Size = bit.size * size
			part.Color = bit.color
			part.Material = if bit.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
			part.CFrame = HIDDEN
			part.Parent = rig.folder
			table.insert(rig.parts, part)
			local turn = bit.turn or Vector3.zero
			table.insert(rig.places, CFrame.new(bit.at * size) * CFrame.Angles(math.rad(turn.X), math.rad(turn.Y), math.rad(turn.Z)))
			table.insert(rig.groups, group)
		end
	end
end

local ready: { [Rig.Rig]: boolean } = setmetatable({}, { __mode = "k" }) :: any
-- How it stands at this moment: hopping, and every few seconds its own act
function Acts.pose(rig: Rig.Rig, kind: string, time: number): Rig.Pose
	local one = Acts.of(kind)
	local pose = Rig.idle(time)
	local every = 5 + #kind % 4 * 0.6
	local t = time % every / LASTS
	local on = t < 1
	if on and not ready[rig] then
		ready[rig] = true
		equip(rig, one)
	end
	local up = 0 -- a hat that is thrown while jumping starts higher
	if on then
		local whole, middle = MOVES[one.move](t, rig.height), rig.height / 2
		pose.whole = whole
		up = if one.way == "rain" then 0 else (whole * Vector3.new(0, middle, 0)).Y - middle
	end
	if ready[rig] then
		for i = 1, MANY[one.way] do
			local at = if on then WAYS[one.way](t, i - 1, rig.height, 0) else nil
			pose[`act{i}`] = if at then CFrame.new(0, up, 0) * at else HIDDEN
		end
	end
	return pose
end

return Acts
