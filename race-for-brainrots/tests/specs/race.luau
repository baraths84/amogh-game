-- A first visit from start to finish, seen from the player's own screen.
local w = newWorld({}, { friends = 7 })
local p, root, hum = w.join(7)
w.client(p)
w.run(1.5)
local s = w.session(p)
local Config = w.shared("Config")
local gui = p.PlayerGui.Game

check("a new player gets a base", w.workspace.Bases.Base1:GetAttribute("Owner") == 7 and s.plot == 1)
check("all 4 bases stand there, also the empty ones", #w.workspace.Bases:GetChildren() == 4)
local home = w.workspace.Bases.Base1.CollectMat.Position
check("and look into it", w.workspace.CurrentCamera.CFrame.LookVector.Z < -0.8)
s.data.races, s.data.tips.prizes, s.dirty = 0, nil, true
w.run(0.4)
local arrow = w.workspace:FindFirstChild("Arrow")
check("an arrow shows the way to the race", arrow ~= nil)
s.data.races, s.data.tips.prizes = 1, true
root.Position = Vector3.new(0, 3, 6)
w.run(0.3)
check("walking in starts a race", s.race ~= nil and p:GetAttribute("Racing"))
check("five bots race along", #s.race.bots == 5)
check("nothing covers the countdown", gui.RaceInfo.Visible and not gui.RaceInfo.Plate.Visible and not gui.RaceInfo.Standings.Visible)
check("the arrow is gone", not w.workspace:FindFirstChild("Arrow"))
local start = s.race.start
local tipFar, tipHeavy, lastEnd, minRoot, sawMoving = 0, 0, nil, 0, 0
local names = {}
local endedAt
w.players.LocalPlayer.AttributeChanged:Connect(function(key) if key == "Racing" and not p:GetAttribute("Racing") then endedAt = clock + 1000000 end end)
local go = runner(w, p, root, hum)
local before, heavier, wrongMath = nil, false, false
w.run(260, function(t)
	local r = s.race
	if not r then return "stop" end
	local talk = gui.Talk
	if talk.Visible then
		local words = talk.Bubble.Words.Text
		if string.find(words, "Farther") then tipFar += 1 elseif string.find(words, "slower") then tipHeavy += 1 end
	end
	if t > 10 then for _, label in gui.RaceInfo.Standings:GetChildren() do names[string.match(label.Text, "%d%. (%a+)") or ""] = true end end
	local room = w.server("Race").carrySpeed(r)
	if t > 190 then r.safeUntil = math.huge end -- so there is something to bring back
	if #r.carry > 1 and room < 20 then heavier = true end
	return go()
end, root, hum)
check("the race lasts exactly 240 seconds", near(endedAt - start, 240, 1 / 25))
check("more brainrots make you slower", heavier)
check("both hints were shown in the first race", tipFar > 0 and tipHeavy > 0)
check("the bots carry the friends' names", names.Friend and names.You and not names.Sock)
check("they got somewhere", s.data.best > 100)
check("they brought brainrots back", #s.data.holding > 0)
check("a prize was paid", s.data.money > 0)
check("back in front of their base", (root.Position - w.server("Bases").front(1).Position).Magnitude < 1)
check("the results are on screen", gui:FindFirstChild("Results") ~= nil)
check("an egg is in their hand right away", gui:GetAttribute("HeldEgg") == 1 and gui.RaceInventory.Egg1.Visible)
check("nothing is in the base yet", #s.data.items == 0)
local won = #s.data.holding
root.CFrame = w.shared("Plots").place(1) * CFrame.new(0, 3, 0)
w.run(0.5)
while #s.data.holding > 0 do w.ask(p, "placeEgg", 1, #s.data.holding) w.run(1.1) end
check("they open or place all of them", #s.data.incubating + #s.data.items == won)
for _, egg in s.data.incubating do egg.ready = 0 end
w.ask(p, "openEgg", 0) w.run(1.5)
check("and all of them hatch", #s.data.items == won and #s.data.incubating == 0)
local money = s.data.money
w.run(6)
check("they earn money, straight into the wallet", s.data.money > money)
-- The second race doesn't say the same again
root.Position = Vector3.new(0, 3, 6)
w.run(1)
check("you can race again", s.race ~= nil)
check("the old results are gone", gui:FindFirstChild("Results") == nil)
local again = false
w.run(18, function() local words = gui.Talk.Bubble.Words.Text again = again or (gui.Talk.Visible and (string.find(words, "Farther") or string.find(words, "slower")) ~= nil) return nil end, root, hum)
check("the hints never come back", not again)
check("tips are saved", s.data.tips.far and s.data.tips.heavy and s.data.tips.race)
