-- Every brainrot has its own animation.
local w = newWorld({}, { friends = 1 })
local p, root = w.join(7)
w.client(p) w.run(1)
local Acts, Rig, B, Looks = w.screen("Acts"), w.screen("Rig"), w.shared("Brainrots"), w.shared("Looks")
local missing, twice, seen = {}, {}, {}
for _, one in B.List do
	local act = Acts.List[one.id]
	if not act or not Acts.Moves[act.move] or not Acts.Things[act.thing] then table.insert(missing, one.id) continue end
	local key = act.move .. act.way .. act.thing
	if seen[key] then table.insert(twice, `{one.id}={seen[key]}`) end
	seen[key] = one.id
end
check("all 100 have one " .. table.concat(missing, " "), #missing == 0)
check("and no two are the same " .. table.concat(twice, " "), #twice == 0)
for name, move in Acts.Moves do
	local good = true
	for i = 0, 40 do
		local at = move(i / 40, 5)
		if at.Position.Magnitude ~= at.Position.Magnitude or at.Position.Magnitude > 14 then good = false end
	end
	for _, t in { 0, 1 } do
		local at = move(t, 5)
		if at.Position.Magnitude > 0.05 or (at * Vector3.new(0, 5, 0) - Vector3.new(0, 5, 0)).Magnitude > 0.1 then good = false end
	end
	check(`{name} starts and ends where it stands`, good)
end
local most, bad = 0, 0
for _, one in B.List do
	local rig = Rig.new(Looks.get(one.id), w.workspace, Looks.fit(one.id, 5, 6))
	local before, seenThing = #rig.parts, false
	for i = 0, 80 do
		Rig.pose(rig, CFrame.new(0, 0, 0), Acts.pose(rig, one.id, i * 0.1))
		for k = before + 1, #rig.parts do
			local y = rig.parts[k].Position.Y
			if y > 0 then seenThing = true elseif y > -30 and y < -3 then bad += 1 end
			if rig.parts[k].Position.Magnitude > 100 then bad += 1 end
		end
	end
	if not seenThing then bad += 1 end
	Rig.pose(rig, CFrame.new(0, 0, 0), Acts.pose(rig, one.id, 2.5))
	for k = before + 1, #rig.parts do if rig.parts[k].Position.Y > 0 then bad += 1 end end
	most = math.max(most, #rig.parts - before)
	Rig.remove(rig)
end
check("everyone's thing comes, stays near and goes away", bad == 0)
check(`never more than {most} small parts`, most <= 20)
