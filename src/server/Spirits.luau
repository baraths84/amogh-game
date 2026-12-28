--!strict
-- Finding, buying and choosing spirit pets, and choosing an element.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Elements = require(Shared:WaitForChild("Elements"))
local Pets = require(Shared:WaitForChild("Pets"))
local Skills = require(Shared:WaitForChild("Skills"))
local Combat = require(script.Parent.Combat)
local Rewards = require(script.Parent.Rewards)
local Sessions = require(script.Parent.Sessions)

local FIND_DISTANCE = 7

local petRemote = Sessions.remote("Pet") -- buys a pet, or calls it or sends it home if it's yours
local elementRemote = Sessions.remote("Element")

local Spirits = {}

petRemote.OnServerEvent:Connect(function(player: Player, id: unknown)
	local session = Sessions.all[player]
	local pet = if type(id) == "string" then Pets.find(id) else nil
	if not session or not pet then
		return
	end
	local data = session.data
	local key = Pets.key(pet)
	local mine = data.owned[key] or (pet.pass ~= nil and session.passes[pet.pass] == true)
	if not mine then
		local price = pet.price
		if not price then
			Sessions.notify(player, `To meet {pet.name}: {pet.where}`, pet.color)
			return
		elseif data.cash < price then
			Sessions.notify(player, "Win aura battles to get more Ryo")
			return
		end
		data.cash -= price
		Sessions.notify(player, Rewards.givePet(player, session, pet.id), pet.color)
		data.pet = Pets.sendHome(data.pet, pet.id) -- so it's called below
	end
	data.pet = if Pets.isOut(data.pet, pet.id) then Pets.sendHome(data.pet, pet.id) else Pets.call(data.pet, pet.id)
	Sessions.publish(player)
end)

elementRemote.OnServerEvent:Connect(function(player: Player, id: unknown)
	local session = Sessions.all[player]
	local element = if type(id) == "string" then Elements.find(id) else nil
	if not session or not element or Combat.fighterOf(player) then
		return
	end
	session.data.element = if session.data.element == element.id then "" else element.id
	Sessions.publish(player)
end)

-- Once a second, the pets that were out while you trained grow a little.
local function grow(player: Player, session: Sessions.Session)
	local data = session.data
	local fed = session.petFed
	session.petFed = 0
	if fed == 0 then
		return
	end
	for _, pet in Pets.out(data.pet) do
		local before = Pets.level(data.petXp[pet.id] or 0)
		if before == Pets.MaxLevel then
			continue
		end
		data.petXp[pet.id] = (data.petXp[pet.id] or 0) + fed
		local after = Pets.level(data.petXp[pet.id])
		if after > before then
			data.petUps += after - before
			local percent = math.floor(Pets.boost(pet.id, after, data.radiant[pet.id]) * 100 + 0.5)
			local new = if Pets.stage(after) > Pets.stage(before) then " It has a new look!" else ""
			Sessions.notify(player, `{pet.name} is level {after}! +{percent}% to all training.{new}`, pet.color)
			Sessions.publish(player)
		end
	end
end

-- A wild spirit turns up on one island after another. Everyone who reaches it
-- in time gets one, so nobody has to race.
local wild: { pet: Pets.Pet, at: Vector3, caught: { [Player]: boolean } }? = nil
local turn = 0

function Spirits.showWild()
	turn += 1
	local pet = Pets.find(Config.WildPets[turn % #Config.WildPets + 1]) :: Pets.Pet
	local place = if math.random() < 0.45 then Skills.WildHome else Skills.WildPlaces[math.random(#Skills.WildPlaces)]
	local new = { pet = pet, at = Skills.wildSpot(place), caught = {} }
	wild = new
	Workspace:SetAttribute("Wild", `{pet.id},{place}`)
	task.delay(Config.WildSeconds, function()
		if wild == new then
			wild = nil
			Workspace:SetAttribute("Wild", nil)
		end
	end)
end

local function catch(player: Player, session: Sessions.Session, root: BasePart)
	local here = wild
	if here and not here.caught[player] and not Combat.fighterOf(player) and (root.Position - here.at).Magnitude < FIND_DISTANCE then
		here.caught[player] = true
		player:SetAttribute("WildCaught", Workspace:GetAttribute("Wild"))
		session.data.catches += 1
		Sessions.notify(player, "Caught it! " .. Rewards.givePet(player, session, here.pet.id), here.pet.accent)
		Sessions.publish(player)
	end
end

function Spirits.start()
	task.spawn(function()
		task.wait(Config.WildFirst)
		while true do
			Spirits.showWild()
			task.wait(Config.WildEvery / (if Sessions.event == "Spirit" then 2 else 1))
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for player, session in Sessions.all do
				grow(player, session)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.3)
			for player, session in Sessions.all do
				local root = Sessions.rootOf(player)
				if root then
					catch(player, session, root)
				end
				for _, pet in Pets.List do
					local key = Pets.key(pet)
					if root and pet.at and not session.data.owned[key] and (root.Position - pet.at).Magnitude < FIND_DISTANCE then
						Sessions.notify(player, Rewards.givePet(player, session, pet.id), pet.color)
						Sessions.publish(player)
					end
				end
			end
		end
	end)
end

return Spirits
