-- After the opening Don Voltino explains the rest: one thing at a time, when they can pay for it,
-- with the arrow at the real spot, until they've done it.
local w = newWorld({}, { friends = 5 })
local p, root = w.join(7)
w.client(p)
w.run(2)
local s = w.session(p)
local E, Config = w.shared("Economy"), w.shared("Config")
local gui = p.PlayerGui.Game
local function said() return if gui.Talk.Visible then w.screen("Talk") and gui.Talk.Bubble.Words.Text else "" end
local function has(words) return string.find(said(), words, 1, true) ~= nil end
local function arrow() return w.workspace:FindFirstChild("Arrow") ~= nil end
s.data.egg, s.data.races, s.data.trainer, s.data.speed, s.data.huss = 0, 2, 1, 2, 1
for _, name in Config.Opening do s.data.tips[name] = true end
s.data.prizeDay = 1e9
s.data.gift = 1
s.data.auras.spark, s.data.aura = true, "spark"
s.data.items, s.data.blocks = {}, {}
s.data.money = 0
w.server("Sessions").give(s, "egg")
w.server("Bases").show(s)
s.dirty = true
local item = s.data.items[1]
w.run(15)
s.data.blocks = {}
check("nothing is explained that they can't pay for", not has("Level up your brainrots") and not has("Get stronger") and not has("backpack"))
s.data.money = E.levelPrice("egg", 1) s.dirty = true
w.run(9)
check("first how to upgrade a brainrot", has("Level up your brainrots") and arrow())
w.run(20)
check("it stays until they do it", has("Level up your brainrots"))
item.level, s.data.money, s.dirty = 2, 0, true
w.run(2.5)
check("done, so it's gone and never comes back", said() == "" and s.data.tips.level == true)
s.data.money = E.upgradePrice("strength", 0) s.dirty = true
w.run(9)
check("then strength, with the arrow at the shop", has("Get stronger") and arrow())
s.data.strength, s.data.money, s.dirty = 1, 0, true
w.run(2.5)
check("strength is done", said() == "" and s.data.tips.strength == true)
s.data.money = E.upgradePrice("backpack", 0) s.dirty = true
w.run(9)
check("then the backpack", has("backpack") and arrow())
w.server("Race").begin(s)
w.run(6)
check("not a word of it in a race", not has("backpack"))
s.race.carry, s.race.seconds = {}, 0
w.run(1)
s.data.holding = {}
s.data.money = E.upgradePrice("backpack", 0) s.dirty = true
w.run(16)
check("it goes on after the race", has("backpack"))
w.run(70)
check("after a minute he gives up on it", not has("backpack") and s.data.tips.backpack == true)
s.data.backpack, s.data.races, s.dirty = 1, 4, true
w.run(12)
check("the index comes after four races", s.data.tips.index == true)
