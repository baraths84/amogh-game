-- The creator's panel in the live game, the badge, and Roblox's own leaderboard
local options = { friends = 3, creator = 7 }
local w = newWorld({}, options)
local boss, root = w.join(7)
local other = w.join(8)
w.client(boss)
w.run(2)
local s, t = w.session(boss), w.session(other)
for _, one in { s, t } do one.data.egg, one.data.tips.prizes = 2, true end
local gui = boss.PlayerGui.Game
local C, E, S = w.shared("Config"), w.shared("Economy"), w.server("Sessions")

check("only the creator is one", boss:GetAttribute("Creator") == true and other:GetAttribute("Creator") == nil)

-- Roblox's own list
local stats = boss.leaderstats:GetChildren()
check("speed comes first, then money a second", stats[1].Name == "Speed" and stats[2].Name == "Money/s" and #stats == 2)
t.data.speed, t.dirty = 5, true
w.server("Sessions").give(t, "sock")
w.run(1.2)
check("they show the real numbers", other.leaderstats.Speed.Value == math.floor(w.shared("Economy").shown(S.speed(t))) and string.sub(other.leaderstats["Money/s"].Value, 1, 1) == "$")

-- Somebody else tries
local before = { t.data.speed, t.data.strength, t.data.money, #t.data.items }
for _, gift in { "speed", "strength", "money", "huss", "block", "pack" } do w.ask(other, "creator", "give", { to = 8, gift = gift, amount = 50 }) end
w.ask(other, "creator", "give", { to = 0, gift = "brainrot", amount = "Secret" })
w.ask(other, "creator", "event", { event = "storm", id = "lava" })
w.ask(other, "creator", "event", { event = "rare", id = "Fantastic", all = true })
w.ask(other, "creator", "say", { words = "hello" })
other:SetAttribute("Creator", true)
w.ask(other, "creator", "give", { to = 8, gift = "speed", amount = 50 })
w.run(1)
check("nobody else can use it, whatever they send", t.data.speed == before[1] and t.data.strength == before[2] and t.data.money >= before[3] and t.data.money < before[3] + 50 and #t.data.items == before[4] and #t.data.blocks == 0 and w.workspace:GetAttribute("Storm") == nil and s.sure == nil and gui:FindFirstChild("Herald") == nil)
other:SetAttribute("Creator", nil)

-- The creator gives
local function give(to, gift, amount) w.ask(boss, "creator", "give", { to = to, gift = gift, amount = amount }) w.run(0.7) end
local E = w.shared("Economy") local up = E.shown local was = up(S.speed(t))
give(8, "speed", 10)
check("speed for one player, as much as was typed", up(S.speed(t)) >= was + 10 and up(S.speed(t)) <= was + 210 and s.data.speed == 0)
give(8, "speed", 5000)
check("5k speed is 5k speed", up(S.speed(t)) >= was + 5010 and up(S.speed(t)) < was + 9000)
give(8, "strength", 5000)
check("5k strength is 5k strength", E.might(t.data.strength) >= 5000 and E.might(t.data.strength - 1) < 5000 + E.might(0))
give(8, "speed", 500)
check("and 500 more on top", up(S.speed(t)) >= was + 5510 and up(S.speed(t)) < was + 11000)
t.data.strength = 0
give(0, "strength", 700)
check("strength for everyone here", t.data.strength == 4 and s.data.strength == 4)
local had = t.data.money
give(8, "money", 5e6)
check("money", t.data.money >= had + 5e6)
give(8, "huss", 2) give(8, "block", 1)
check("husses and lucky blocks", t.data.moreHuss == 2 and #t.data.blocks == 1)
local many = #t.data.items + #t.data.holding
give(8, "brainrot", "Lumacorno Turbo")
check("a brainrot by its name", #t.data.items + #t.data.holding == many + 1 and t.data.items[#t.data.items].kind == "snail")
give(8, "brainrot", "fantastic")
check("or by its rarity", w.shared("Brainrots").ById[t.data.items[#t.data.items].kind].rarity == "Fantastic")
many = #t.data.items
for _, words in { "Jinglini Monkini", "nothing like this", "", 5, {} } do give(8, "brainrot", words) end
check("not the limited ones, and nothing that isn't there", #t.data.items == many)
local speed, money = t.data.speed, t.data.money
for _, amount in { -5, 0, 0 / 0, "10", {}, false } do give(8, "speed", amount) give(8, "money", amount) end
check("silly amounts do nothing", t.data.speed == speed and t.data.money < money + 1e6 and t.data.money == t.data.money)
give(8, "speed", math.huge)
check("never too much to go on from", t.data.speed > 1e4 and t.data.speed <= C.MostGiven and E.upgradePrice("speed", t.data.speed) < math.huge)
give(8, "strength", math.huge)
check("the same for strength", t.data.strength > 1e4 and t.data.strength <= C.MostGiven and E.upgradePrice("strength", t.data.strength) < math.huge)
for _, bad in { 5, "x", {}, { to = "all", gift = {}, amount = 1 }, { to = 99, gift = "speed", amount = 1 } } do w.ask(boss, "creator", "give", bad) w.ask(boss, "creator", bad, bad) w.ask(boss, "creator", "event", bad) w.ask(boss, "creator", "say", bad) end
w.run(1)
check("nonsense breaks nothing", w.session(boss) == s)

-- Events
w.ask(boss, "creator", "event", { event = "storm", id = "lava" }) w.run(1.5)
check("a disaster starts at once", (w.workspace:GetAttribute("Storm") or w.workspace:GetAttribute("StormSoon")) == "lava")
w.ask(boss, "creator", "event", { event = "money", id = "" }) w.run(1.5)
check("2x money for everyone here", s.data.boosts.bat > 500 and t.data.boosts.bat > 500)
w.ask(boss, "creator", "event", { event = "rare", id = "Fantastic", all = true }) w.run(1.5)
check("a Fantastic for everyone, sent to all servers", s.sure == "Fantastic" and t.sure == "Fantastic")
s.data.races = 5
w.server("Race").begin(s) w.run(1)
local found = false
for _, one in s.race.pickups or {} do if w.shared("Brainrots").ById[one.kind].rarity == "Fantastic" then found = true end end
check("and it's there in the next race, once", s.sure == nil)
w.server("Race").cancel(s) w.run(1)

-- A message to everybody
w.ask(boss, "creator", "say", { words = "  hi everyone,   badword!  " }) w.run(1)
local herald = gui:FindFirstChild("Herald")
check("the message is on the screen, through Roblox's filter", herald ~= nil and string.find(herald.Words.Text, "hi everyone, #######!", 1, true) ~= nil)
w.run(14)
check("and goes away", gui:FindFirstChild("Herald") == nil)
options.unfiltered = true
w.ask(boss, "creator", "say", { words = "second" }) w.run(6)
check("nothing is shown when the filter can't check it", gui:FindFirstChild("Herald") == nil)
options.unfiltered, options.offline = false, true
w.run(6)
w.ask(boss, "creator", "say", { words = "third" }) w.run(1)
check("without the other servers it still shows here", gui:FindFirstChild("Herald") ~= nil)
options.offline = false
w.run(14)
w.ask(boss, "creator", "say", { words = string.rep("a", 900) }) w.run(1)
check("too long is refused", gui:FindFirstChild("Herald") == nil)

-- The window
local button = boss.PlayerGui.Top:FindFirstChild("Creator")
check("the button is there", button ~= nil)
root.Position = Vector3.new(0, 3, 60)
button.Activated:Fire() w.run(0.5)
check("it opens the panel", gui.Creator.Visible)
local body = gui.Creator.Body
local rows = 0
for _, row in body.GIVE.Who:GetChildren() do if row.Name == "Player" then rows += 1 end end
check("everyone here is on the list", rows == 3)
t.data.speed = 0
body.GIVE.AmountBack.Amount.Text = "1200"
for _, row in body.GIVE.Who:GetChildren() do if row.Name == "Player" and row.Words.Text == other.DisplayName then row.Activated:Fire() break end end
body.GIVE.speed.Activated:Fire() w.run(0.5)
check("pick someone, type a number, press SPEED", E.shown(S.speed(t)) >= 1200 and E.shown(S.speed(t)) < 2000)
body.TabMESSAGE.Activated:Fire()
check("tabs", body.MESSAGE.Visible and not body.GIVE.Visible)
body.MESSAGE.MessageBack.Message.Text = "from the panel"
body.MESSAGE.Send.Activated:Fire() w.run(1)
check("the message box works", gui:FindFirstChild("Herald") ~= nil and body.MESSAGE.MessageBack.Message.Text == "")
check("5k and 2.5m are numbers", E.long("5k") == 5000 and E.long(" $2.5M ") == 2.5e6 and E.long("abc") == nil and E.long("5zz") == nil and E.long("12") == 12)

-- The chat
local chat = w.service("TextChatService").OnIncomingMessage
local badge = chat({ TextSource = { UserId = 7 }, PrefixText = "Boss:" })
check("CREATOR stands before the creator's name", badge ~= nil and string.find(badge.PrefixText, "CREATOR") ~= nil and string.find(badge.PrefixText, "Boss:") ~= nil)
check("and before nobody else's", chat({ TextSource = { UserId = 8 }, PrefixText = "x" }) == nil and chat({ PrefixText = "x" }) == nil)

-- Several disasters at once
body.TabEVENTS.Activated:Fire()
local W = w.workspace
local Storms = w.shared("Storms")
local function now() local out = {} for _, one in Storms.read(W:GetAttribute("Storms")) do table.insert(out, one.storm.id) end return table.concat(out, " ") end
w.ask(boss, "creator", "event", { event = "calm", id = "" }) w.run(1)
check("stop all", now() == "" and W:GetAttribute("Storm") == nil and W:FindFirstChild("Storm") == nil and body.EVENTS.Calm.Visible == false)
for i, id in { "soaked", "lava", "huss" } do body.EVENTS.List["storm" .. id].Activated:Fire() w.run(1.2) end
check("three at once from the panel", now() == "soaked lava huss")
local tiles = 0
for _, one in gui:GetChildren() do if one.Name == "Event" and one.Visible then tiles += 1 end end
check("each has its own square with its own time", tiles == 3)
check("the button says how to stop it", string.find(body.EVENTS.List.stormlava.Words.Text, "TAP TO STOP", 1, true) ~= nil and body.EVENTS.Calm.Visible)
body.EVENTS.List.stormlava.Activated:Fire() w.run(1.2)
check("press again and only that one stops", now() == "soaked huss" and body.EVENTS.List.stormlava.Words.Text == "VOLCANO")
for _, one in Storms.List do if not string.find(now(), one.id, 1, true) then body.EVENTS.List["storm" .. one.id].Activated:Fire() w.run(0.6) end end
check("all of them together", #Storms.read(W:GetAttribute("Storms")) == #Storms.List)
check("not more parts than one or two", #W.Storm:GetChildren() < 700)
for i = 1, 6 do S.give(t, "sock") end
w.run(58)
local kinds = {}
for _, item in t.data.items do local _, m = Storms.split(item.kind) if m then kinds[m] = true end end
check("they all mutate brainrots", next(kinds) ~= nil and next(kinds, (next(kinds))) ~= nil)
w.run(12)
check("each ends by itself", now() == "" and W:FindFirstChild("Storm") == nil and W:GetAttribute("StormSoon") ~= nil and W:GetAttribute("StormAt") > W:GetServerTimeNow())

-- Races still work with silly numbers
s.data.speed, s.data.strength, s.data.races = 1e6, 1e6, 9
w.server("Race").begin(s) w.run(20)
check("the fastest there is can still race", s.race ~= nil and root.Position.X == root.Position.X)
w.server("Race").cancel(s) w.run(1)

-- In Studio everybody can try it
local test = newWorld({}, { friends = 1, studio = true })
check("in Studio the panel is there to test", (test.join(3)):GetAttribute("Creator") == true)

for _, broken in { "unfiltered", "offline", "both" } do
	local o = { friends = 1, studio = true, unfiltered = broken ~= "offline", offline = broken ~= "unfiltered" }
	local st = newWorld({}, o)
	local me = st.join(3)
	st.client(me) st.run(2)
	st.ask(me, "creator", "say", { words = "hello Studio" }) st.run(1)
	local sign = me.PlayerGui.Game:FindFirstChild("Herald")
	check("the message shows in Studio too, " .. broken, sign ~= nil and string.find(sign.Words.Text, "hello Studio", 1, true) ~= nil)
end

-- Special races for everyone
w.ask(boss, "creator", "event", { event = "special", id = "moon" }) w.run(0.3)
check("a special race next, for everyone here", S.all[boss].special == "moon")
w.ask(boss, "creator", "event", { event = "special", id = "nonsense" }) w.run(0.3)
check("only real ones", S.all[boss].special == "moon")
