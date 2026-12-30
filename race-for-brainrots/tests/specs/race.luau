-- A first visit from start to finish, seen from the player's own screen.
local w = newWorld({}, { friends = 7 })
local p, root, hum = w.join(7)
w.client(p)
w.run(1.5)
local s = w.session(p)
local Config = w.shared("Config")
local gui = p.PlayerGui.Game

check("a new player gets a base", w.workspace.Bases.Base1:GetAttribute("Owner") == 7 and s.plot == 1)
check("all 4 bases stand there, also the empty ones", #w.workspace.Bases:GetChildren() == 4 and w.workspace.Bases.Base4.Sign.SurfaceGui.Words.Text == "Empty Base")
check("yours is marked", w.workspace.Bases.Base1.Sign:FindFirstChild("Yours") ~= nil)
check("the base has 10 open slots from the start", w.shared("Economy").slots(0) == 10 and w.workspace.Bases.Base1.Slots:FindFirstChild("Pad10") ~= nil and not w.workspace.Bases.Base1.Slots:FindFirstChild("Pad11"))
check("the sign has their name", w.workspace.Bases.Base1.Sign.SurfaceGui.Words.Text == "Tester7's Base")
local home = w.workspace.Bases.Base1.CollectMat.Position
check("the very first time they stand in front of the race", math.abs(root.Position.X) < 2 and root.Position.Z > 25 and root.Position.Z < 50)
check("and look into it", w.workspace.CurrentCamera.CFrame.LookVector.Z < -0.8)
s.data.races, s.data.tips.prizes, s.dirty = 0, nil, true
w.run(0.4)
local arrow = w.workspace:FindFirstChild("Arrow")
check("an arrow shows the way to the race", arrow ~= nil)
local side = {}
for _, one in gui.Side:GetChildren() do if one:IsA("TextButton") then table.insert(side, one.Name) end end
check("on the left are Shop, Index, Rebirth, and Trade", table.concat(side, ",") == "Shop,Index,Rebirth,Trade")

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
check("the arrow points at the COLLECT ZONE", w.workspace:FindFirstChild("Arrow") ~= nil)
check("nothing is in the base yet", #s.data.items == 0)
local won = #s.data.holding
local zone = (w.shared("Plots").place(1) * CFrame.new(w.shared("Plots").CollectZone)).Position
root.Position = Vector3.new(zone.X, 3, zone.Z)
w.run(1.5)
check("walking into the COLLECT ZONE puts them in the base", #s.data.items == won and #s.data.holding == 0)
check("the arrow is gone again, or leads to the free aura", not w.workspace:FindFirstChild("Arrow") or string.find(p.PlayerGui.Game.Goal.Words.Text, "aura") ~= nil)
local slab = w.workspace.Bases.Base1.Slots.Slot1
check("a brainrot stands on slot 1 with its name tag", slab:FindFirstChild("Rig") ~= nil and slab:FindFirstChild("Tag") ~= nil)
w.run(5)
local cash = s.data.items[1].cash
check("it earns money", cash > 0)
check("the green pad shows the money", string.find(w.workspace.Bases.Base1.Slots.Pad1.Money.Words.Text, "%$%d") ~= nil)
local money = s.data.money
local pad = w.workspace.Bases.Base1.Slots.Pad1.Position
local had = s.data.items[1].cash
root.Position = Vector3.new(pad.X, 4, pad.Z)
w.run(0.5)
check("stepping on the pad collects it", s.data.money > money and s.data.items[1].cash < had)

-- The second race doesn't say the same again
root.Position = Vector3.new(0, 3, 6)
w.run(1)
check("you can race again", s.race ~= nil)
check("the old results are gone", gui:FindFirstChild("Results") == nil)
local again = false
w.run(18, function() local words = gui.Talk.Bubble.Words.Text again = again or (gui.Talk.Visible and (string.find(words, "Farther") or string.find(words, "slower")) ~= nil) return nil end, root, hum)
check("the hints never come back", not again)
check("tips are saved", s.data.tips.far and s.data.tips.heavy and s.data.tips.race)
