-- Don Voltino, the aura sparks, what the games on the court pay, and the free lucky block
local w = newWorld({}, { friends = 7 })
local p, root = w.join(7)
w.client(p) w.run(1)
local s = w.session(p)
local Auras, Economy, Config, Sessions = w.shared("Auras"), w.shared("Economy"), w.shared("Config"), w.server("Sessions")
local gui = p.PlayerGui.Game

check("nobody starts with a spark", s.data.aura == "" and p.Character:GetAttribute("Aura") == nil)
local before, number = Sessions.running(s), Sessions.speed(s)
w.ask(p, "aura") w.run(0.3)
check("the first one is free and on", s.data.auras.spark and s.data.aura == "spark" and p.Character:GetAttribute("Aura") == "spark" and s.data.money == 0)
check("it makes you that much faster", math.abs(Sessions.speed(s) / number - 1.15) < 1e-6 and math.abs(Sessions.running(s) / before - 1.15) < 0.01)
check("and the Husatron doesn't get faster with you", Sessions.running(s, true) == before)
local function glow() for _, one in w.workspace:GetChildren() do if one.Name == "Aura" then return one end end end
check("you see it", glow() ~= nil and #glow():GetChildren() >= 20)
w.ask(p, "aura", "volt") w.run(0.2)
check("the others cost money", not s.data.auras.volt and s.data.aura == "spark")
s.data.money = 6e4
w.ask(p, "aura", "volt") w.run(0.3)
check("and you can buy them", s.data.auras.volt and s.data.aura == "volt" and s.data.money < 2e4)
w.ask(p, "aura", "volt") w.run(0.3)
check("take one off", s.data.aura == "" and p.Character:GetAttribute("Aura") == nil and glow() == nil)
w.ask(p, "aura", "spark") w.ask(p, "aura", "nonsense") w.ask(p, "aura", 5) w.run(0.2)
check("and put another on", s.data.aura == "spark")
for i = 2, #Auras.List do check("every next one is faster and dearer", Auras.List[i].times > Auras.List[i - 1].times and Auras.List[i].price > Auras.List[i - 1].price) end
s.data.speed = 5000
check("never too fast to steer", Sessions.running(s) <= Config.TopSpeed)
s.data.speed = 0
local clean = w.server("Data").clean({ auras = { spark = true, fake = true }, aura = "fake", races = 9 })
check("a save keeps only real ones", clean.auras.spark and not clean.auras.fake and clean.aura == "" and clean.gift == 0)

-- Don Voltino
local volt
for _, one in w.workspace:GetChildren() do if one.Name == "Voltino" then volt = one end end
root.Position = Vector3.new(0, 3, 150)
w.run(0.5, nil, root)
local from = volt.Spot.Position
w.run(4, nil, root)
check("Don Voltino walks around", (volt.Spot.Position - from).Magnitude > 15)
root.Position = volt.Spot.Position + Vector3.new(6, 3, 0)
w.run(0.5, nil, root) from = volt.Spot.Position w.run(2, nil, root)
check("and stops for you", (volt.Spot.Position - from).Magnitude < 1)
volt.Spot.Talk.Triggered:Fire() w.run(0.3)
check("he shows what he has", gui.Auras.Visible)

-- The court pays
s.data.peak = 100
w.ask(p, "score", "snake", 10) w.run(0.3)
check("nothing if you're not on your court", s.data.gamesPaid.times == 0 and s.data.games.snake == nil)
s.data.trainer = 1
root.CFrame = (w.shared("Plots").court(s.plot)) + Vector3.new(0, 3, 0)
w.run(1, nil, root)
check("on the court", p:GetAttribute("Trained") ~= nil)
local money = s.data.money
w.ask(p, "score", "snake", 10) w.run(0.2, nil, root)
check("half of the points pay half", math.abs(s.data.money - money - 3000) < 60 and s.data.gamesPaid.times == 1)
money = s.data.money
w.ask(p, "score", "snake", 1e9) w.run(0.2, nil, root)
check("not twice in a moment", s.data.money - money < 60)
w.run(9, nil, root) money = s.data.money
w.ask(p, "score", "whack", 1e9) w.run(0.2, nil, root)
check("a made-up score gets no more than a good one", s.data.money - money <= 6100)
w.run(9, nil, root)
s.data.games.bats = 3
w.ask(p, "score", "bats", 8) w.run(0.2, nil, root)
check("a new best gives a huss", s.data.moreHuss == 1)
for _ = 1, 14 do w.run(9, nil, root) w.ask(p, "score", "row", 2) end
check("only so many a day", s.data.gamesPaid.times == Config.GamePay.aDay)
w.server("Race").begin(s)
local _, normal = Economy.huss(s.data.huss)
check("the extra huss is in the next race, once", s.race.husses == normal + 1 and s.data.moreHuss == 0)
w.server("Race").cancel(s)

-- The free lucky block
s.data.egg, s.data.gift, s.data.blocks = 1, 3, {}
w.run(5)
check("it waits for the egg", s.data.gift == 3)
s.data.egg = 2
w.run(5)
check("and comes once", s.data.gift == 0 and #s.data.blocks + (#s.data.items) >= 1)
local many = #s.data.blocks
w.run(5)
check("only once", #s.data.blocks <= many)
