--!strict
-- Finding, buying and choosing spirit pets, and choosing an element.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Elements = require(Shared:WaitForChild("Elements"))
local Pets = require(Shared:WaitForChild("Pets"))
local Combat = require(script.Parent.Combat)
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
			Sessions.notify(player, pet.where or "Get this one in the ROBUX page", pet.color)
			return
		elseif data.cash < price then
			Sessions.notify(player, "Win aura battles to get more Ryo")
			return
		end
		data.cash -= price
		data.owned[key] = true
		Sessions.notify(player, `{pet.name} is your friend now!`, pet.color)
	end
	data.pet = if data.pet == pet.id then "" else pet.id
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

-- Once a second, a pet that was out while you trained grows a little.
local function grow(player: Player, session: Sessions.Session)
	local data = session.data
	local pet = Pets.find(data.pet)
	local fed = session.petFed
	session.petFed = 0
	if not pet or fed == 0 then
		return
	end
	local before = Pets.level(data.petXp[pet.id] or 0)
	if before == Pets.MaxLevel then
		return
	end
	data.petXp[pet.id] = (data.petXp[pet.id] or 0) + fed
	local after = Pets.level(data.petXp[pet.id])
	if after > before then
		local percent = math.floor(Pets.boost(pet.id, after) * 100 + 0.5)
		local new = if Pets.stage(after) > Pets.stage(before) then " It has a new look!" else ""
		Sessions.notify(player, `{pet.name} is level {after}! +{percent}% to all training.{new}`, pet.color)
		Sessions.publish(player)
	end
end

function Spirits.start()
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
				for _, pet in Pets.List do
					local key = Pets.key(pet)
					if root and pet.at and not session.data.owned[key] and (root.Position - pet.at).Magnitude < FIND_DISTANCE then
						session.data.owned[key] = true
						if session.data.pet == "" then
							session.data.pet = pet.id
						end
						Sessions.notify(player, `You found {pet.name}! +{math.floor(pet.boost * 100 + 0.5)}% to all training`, pet.color)
						Sessions.publish(player)
					end
				end
			end
		end
	end)
end

return Spirits
