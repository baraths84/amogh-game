-- The top 10 of the week and its prizes.
local records = {}
local w = newWorld(records, { friends = 2 })
local Themes, B = w.shared("Themes"), w.shared("Brainrots")
local first = Themes.week(os.time())
local p = w.join(7)
w.run(1)
local s, S = w.session(p), w.server("Sessions")
check("a week is as long as a week", Themes.ends(first) - Themes.left(os.time()) == os.time())
for _, id in B.Top do
	check("the prizes have a look and stay with you", B.ById[id].bound and #w.shared("Looks").get(id).pieces > 20)
end
S.earn(s, 1000000)
s.data.holding = { "egg", "fox" }
S.deposit(s, 1) S.deposit(s, 1)
check("money and brainrots count for the week", s.data.week.money >= 1000000 and s.data.week.home == 2 and s.data.week.id == first)
local before = s.data.week.money
w.server("Store") s.data.money += 1e9
check("money from Robux doesn't", s.data.week.money == before)
-- Twelve others: eleven of them made more money, and nobody brought home more
records["Week_money_" .. first], records["Week_home_" .. first] = {}, {}
for i = 1, 11 do records["Week_money_" .. first][tostring(500 + i)] = 9e12 + i end
w.run(91)
check("the scores are sent in", records["Week_home_" .. first]["7"] == 2 and records["Week_money_" .. first]["7"] ~= nil)
w.server("Boards").turn()
if w.workspace.Map.Boards.SpeedTitle.Sign.Words.Text ~= "Week Brainrots" then w.server("Boards").turn() end
local rows = w.workspace.Map.Boards.Speed.Rows
check("the board shows them", #rows:GetChildren() == 5)
check("nothing is won before the week is over", s.data.items[3] == nil)
advance(Themes.left(os.time()) + 30)
w.run(95)
check("a new week starts at zero", s.data.week.id == first + 1 and s.data.week.home == 0 and #s.data.waiting == 1)
advance(400)
w.run(95)
local function has(id) local n = 0 for _, item in s.data.items do if (string.split(item.kind, "+"))[1] == id then n += 1 end end return n end
check("the top 10 wins its brainrot", has("topcup") == 1 and #s.data.waiting == 0)
check("number 12 doesn't", has("topcash") == 0)
w.run(200)
check("only once", has("topcup") == 1)
S.earn(s, 1e15)
w.run(95)
w.leave(p) w.run(1)
-- Away for two weeks
advance(15 * 86400)
w = newWorld(records, { friends = 2, job = "job2" })
p = w.join(7) w.run(95)
s = w.session(p)
check("the prize also comes weeks later", has("topcash") == 1 and has("topcup") == 1 and #s.data.waiting == 0)
-- In Studio nothing counts
local r2 = {}
local w2 = newWorld(r2, { friends = 2, studio = true })
local q = w2.join(9) w2.run(1)
local t = w2.session(q)
w2.server("Sessions").earn(t, 1e9)
w2.run(95)
check("tests in Studio never reach the boards", t.data.week.id < 0 and next(r2["Week_money_" .. -t.data.week.id] or {}) == nil and next(r2["Week_money_" .. t.data.week.id] or {}) == nil)
