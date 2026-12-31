-- A new player goes through the whole opening the way a person would: how long does it take?
for _, slowness in { 1.5, 2.2 } do -- seconds before they do anything
	local w = newWorld({}, { friends = 5, newcomer = true, prizes = true, touch = slowness < 2 })
	local p, root, hum = w.join(7)
	w.client(p)
	local t0 = clock
	local s, C = w.session(p), w.shared("Config")
	local gui = p.PlayerGui.Game
	local times, order = {}, {}
	local function saw(what) if not times[what] then times[what] = clock - t0 table.insert(order, `{what} {math.floor(clock - t0)}s`) end end
	local waits, holding = {}, nil
	local function ready(what) waits[what] = waits[what] or clock return clock - waits[what] > slowness end
	local zone = (w.shared("Plots").place(s.plot) * CFrame.new(w.shared("Plots").CollectZone)).Position
	local entry = w.workspace.Map.Gate.EntryMat.Position
	local lines, LOG, was = 0, {}, ""
	w.run(300, function()
		local r = s.race
		local now = ""
		for _, n in { "Talk", "Goal", "Press", "EggAction", "Offer", "Alert", "Center" } do local g = gui:FindFirstChild(n) if g and g.Visible then local t = "" for _, d in g:GetDescendants() do if (d.ClassName == "TextLabel") and d.Text ~= "" and d.Name ~= "Name" then t ..= d.Text .. " / " end end if g.Text and g.Text ~= "" then t ..= g.Text end now ..= n .. ": " .. t .. "  " end end
		if now ~= was then was = now table.insert(LOG, string.format("%5.1f %s", clock - t0, now)) end
		if s.data.egg == 2 then saw("egg open") end
		if s.data.speed > 0 then saw("first speed") end
		if w.workspace:FindFirstChild("Storm") then saw("meteors") end
		if s.data.aura ~= "" then saw("free aura") end
		if s.data.races == 1 and not r then saw("home from race 1") end
		if r and r.glance then saw("race 2") if not r.jumpAt then saw("far valley") end elseif r then saw("race 1") end
		if r and r.slowAt then saw("slow motion") end
		if r and r.missed then saw("hussed him") end
		if w.workspace:FindFirstChild("Dream") then saw("goal") end
		if s.data.trainer > 0 then saw("court") end
		if gui.Prizes.Visible then saw("7-day prizes") return "stop" end
		if gui.Caption.Visible and gui.Caption.Line2.Text == (w.shared("Brainrots").ById[C.First.kind]).name then saw("reveal") end
		if gui.Caption.Visible and gui.Prizes.Visible then lines += 1 end
		local egg = w.workspace:FindFirstChild("BigEgg")
		local to
		hum.WalkSpeed = if r then (if clock + 1000000 < r.start then 0 else w.server("Race").carrySpeed(r) * 0.94) else w.server("Sessions").running(s) * 0.94
		if hum.PlatformStand or w.screen("Runner").still then hum.WalkSpeed = 0 end
		if egg and egg.Spot.Hatch.Enabled then
			if ready("hatch") then egg.Spot.Hatch.Triggered:Fire() end
		elseif r and r.slowAt then
			if ready("huss") then w.screen("Runner").dash() end
		elseif r then
			local one
			for _, pickup in r.pickups do if pickup.mine then one = pickup end end
			if #r.carry > 0 then to = Vector3.new(0, 0, if r.glance then root.Position.Z - 50 else 5)
			elseif one and clock + 1000000 > r.flungUntil then
				to = Vector3.new(one.x, 0, -one.d)
				if (Vector3.new(root.Position.X, 0, root.Position.Z) - to).Magnitude < 5 then
					to = nil
					if holding ~= one.id then holding = one.id waits.hold = clock w.ask(p, "hold", one.id)
					elseif clock - waits.hold > 0.7 then w.ask(p, "grab", one.id) end
				end
			end
		elseif #s.data.holding > 0 then
			saw("holding an egg")
			to = (w.shared("Plots").place(s.plot)).Position
			if gui.EggAction.Visible and ready("place") then saw("placed it") gui.EggAction.Activated:Fire() end
		elseif #s.data.incubating > 0 and s.data.races == 1 then
			to = (w.shared("Plots").place(s.plot) * CFrame.new(-2.5, 0, -20)).Position
			if gui.EggAction.Visible and ready("hatchit") then saw("hatched it") gui.EggAction.Activated:Fire() end
		elseif w.screen("Opening").speed and s.data.speed == 0 and ready("speed") then
			to = w.workspace.Map.Upgrades.Zone.Position
			if (root.Position - to).Magnitude < 7 then
				if gui.Upgrades.Visible then if ready("tap") then local b = gui.Upgrades:FindFirstChild("speed5", true) or gui.Upgrades:FindFirstChild("speed1", true) if b then b.Buy.Activated:Fire() else w.ask(p, "upgrade", "speed", 5) end end
				elseif ready("open") then w.workspace.Map.Upgrades.Keeper:FindFirstChild("Open", true).Triggered:Fire() end
			end
		elseif w.screen("Opening").court and ready("court") then
			local sign = w.screen("TrainerView").where
			to = sign
			if (root.Position - sign).Magnitude < 9 and ready("buy") then to = nil if s.data.trainer == 0 then w.workspace.Court.Screen.Buy.Triggered:Fire() end end
		elseif s.data.races == 1 and w.screen("Opening").race and ready("race2") then to = entry - Vector3.new(0, 0, 6)
		elseif s.data.races == 0 and s.data.egg == 2 and w.workspace:FindFirstChild("Arrow") and ready("race") then to = entry - Vector3.new(0, 0, 6) end
		local gap = if to then Vector3.new(to.X - root.Position.X, 0, to.Z - root.Position.Z) else Vector3.zero
		hum.MoveDirection = if gap.Magnitude > 1 then gap.Unit else Vector3.zero
	end, root, hum)
	print("ORDER", table.concat(order, ", "), "races", s.data.races, "tips", w.screen("Panels").opened(), "money", s.data.money, "at", -root.Position.Z)
	print(`ok  speed {s.data.speed}, money {s.data.money}`)
	print(`ok  TIMES waiting {slowness} s each time: ` .. table.concat(order, ", "))
	check("the opening is over within 3 minutes", times["7-day prizes"] and times["7-day prizes"] < 180)
	check("never more than two races", s.data.races == 2)
	check("the court made the huss longer", s.data.trainer == 1 and (w.shared("Economy").huss(s.data.huss)) > C.Huss.seconds)
	check("their first egg gets a reveal", times.reveal ~= nil and times.reveal - times["hatched it"] < 2)
	check("they bought speed", s.data.speed >= 5)
end
