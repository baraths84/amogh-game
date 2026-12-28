--!strict
-- Everything you can win: pets and their spares, crates, the daily spin, the
-- seven lanterns, the egg, the spirit jar, fusing, and prizes from the Index.
-- Chances come from src/shared/Prizes.luau, which the screen shows too.
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Items = require(Shared:WaitForChild("Items"))
local Pets = require(Shared:WaitForChild("Pets"))
local Prizes = require(Shared:WaitForChild("Prizes"))
local Combat = require(script.Parent.Combat)
local Live = require(script.Parent.Live)
local Sessions = require(script.Parent.Sessions)
local Stats = require(Shared:WaitForChild("Stats"))

local GOLD, PINK = Color3.fromRGB(255, 215, 70), Color3.fromRGB(255, 170, 214)
local SPIN_SECONDS = 4.6 -- the wheel in src/client/Treats.luau stops just before
local QUICK_SECONDS = 0.4 -- a quick spin only shows where it landed
local SPIN_AGAIN = 4 -- a little sooner, so a press right after it stops always counts
local DAY = 86400
local CHAT_GAP = 4 -- seconds between chat messages, so it never fills up
local CHAT_MOST = 6 -- waiting at once. Any more are left out

local crateRemote = Sessions.remote("Crate") -- asks to open one, and answers with which prize it was
local spinRemote = Sessions.remote("Spin")
local dayRemote = Sessions.remote("Lantern")
local eggRemote = Sessions.remote("Egg")
local jarRemote = Sessions.remote("Jar")
local fuseRemote = Sessions.remote("Fuse")
local radiantRemote = Sessions.remote("MakeRadiant")
local pageRemote = Sessions.remote("IndexPrize")
local hushRemote = Sessions.remote("Hush")
local announceRemote = Sessions.remote("Announce")

local Rewards = {}

local mayBuy: { [Player]: boolean } = {}
local news: { string } = {}

local function today(): number
	return os.time() // DAY
end

-- Tells everyone on the server, in chat. Players can turn off messages about themselves.
function Rewards.announce(player: Player, message: string)
	local session = Sessions.all[player]
	if session and session.data.hushed == 0 and #news < CHAT_MOST then
		table.insert(news, message)
	end
end

local function addBoost(session: Sessions.Session, minutes: number)
	session.data.boostUntil = math.max(os.time(), session.data.boostUntil) + minutes * 60
end

-- Gives a pet, or a spare if it's already yours. Returns what to tell the player.
function Rewards.givePet(player: Player, session: Sessions.Session, id: string): string
	local pet = Pets.find(id)
	if not pet then
		return ""
	end
	local data = session.data
	local key = Pets.key(pet)
	if data.owned[key] then
		data.spares[id] = (data.spares[id] or 0) + 1
		return `Another {pet.name}! {data.spares[id]} of {Pets.RadiantCost} spares for a Radiant one`
	end
	local new = not data.found[id]
	local radiant = math.random() < Pets.RadiantChance
	data.owned[key] = true
	data.found[id] = true
	if radiant then
		data.radiant[id] = true
	end
	if #Pets.out(data.pet) < Pets.MaxOut then
		data.pet = Pets.call(data.pet, id)
	end
	if new then
		-- Everyone nearby sees it, drawn in src/client/Finds.luau
		player:SetAttribute("NewPet", `{id},{Workspace:GetServerTimeNow()}`)
	end
	-- The Under stays a secret for everyone who hasn't found it.
	if pet.group ~= "Under" and (radiant or pet.rarity == "Epic" or pet.rarity == "Mythic" or pet.rarity == "Limited") then
		Rewards.announce(player, `{player.DisplayName} found {pet.name}, {if radiant then "a Radiant" else "a"} {pet.rarity} {pet.animal}!`)
	end
	return `{if radiant then "RADIANT! " else ""}You got {pet.name} the {pet.animal}! +{math.floor(Pets.boost(id, 1, radiant) * 100 + 0.5)}% training`
end

-- earned means it's for playing, so the Ryo and key upgrades count.
function Rewards.give(player: Player, session: Sessions.Session, prize: Prizes.Day, earned: boolean?): string
	local data = session.data
	local color, message = GOLD, `+{Prizes.name(prize)}`
	if prize.pet then
		message = Rewards.givePet(player, session, prize.pet :: string)
		color = (Pets.find(prize.pet :: string) :: Pets.Pet).accent
	elseif earned and prize.cash then
		message = `+{Stats.format(Sessions.earnCash(player, prize.cash :: number))} Ryo`
	elseif earned and prize.keys then
		local keys = Sessions.earnKeys(player, prize.keys :: number)
		message = `+{keys} {if keys == 1 then "key" else "keys"}`
	elseif prize.cash then
		data.cash += prize.cash :: number
	elseif prize.keys then
		data.keys += prize.keys :: number
	elseif prize.boost then
		addBoost(session, prize.boost :: number)
	end
	Sessions.publish(player)
	Sessions.notify(player, message, color)
	return message
end

-- An aura you win, and put on
function Rewards.style(player: Player, session: Sessions.Session, id: string)
	local data = session.data
	if data.owned[id] then
		return
	end
	data.owned[id] = true
	data.style = id
	local item = Items.find(id)
	Sessions.publish(player)
	Sessions.notify(player, `NEW AURA! {if item then item.name else id}`, if item then item.color else GOLD)
end

-- Random prizes ---------------------------------------------------------------

-- Ryo and Robux crates count as paid random items, which Roblox doesn't allow
-- for everyone. Until we know, the answer is no. Those players still have the
-- key crate, which is only ever earned.
function Rewards.checkPolicy(player: Player, _: Sessions.Session)
	player:SetAttribute("MayBuyRandom", false)
	task.spawn(function()
		local ok, policy = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if ok and policy and policy.ArePaidRandomItemsRestricted == false then
			mayBuy[player] = true
			player:SetAttribute("MayBuyRandom", true)
		end
	end)
end

function Rewards.mayBuyRandom(player: Player): boolean
	return mayBuy[player] == true
end

-- Opens a crate that has already been paid for
function Rewards.open(player: Player, session: Sessions.Session, id: string)
	local crate = Prizes.crate(id)
	if not crate then
		return
	end
	local prize, index = Prizes.pick(crate.prizes, math.random())
	local message = Rewards.give(player, session, prize :: any)
	session.data.crates += 1
	Live.count(player, "Crate" .. id)
	crateRemote:FireClient(player, id, index, message)
end

crateRemote.OnServerEvent:Connect(function(player: Player, id: unknown)
	local session = Sessions.all[player]
	local crate = if type(id) == "string" then Prizes.crate(id) else nil
	if not session or not crate or crate.product then
		return
	end
	local data = session.data
	if crate.keys then
		if data.keys < crate.keys then
			Sessions.notify(player, "Earn keys from missions, bosses, the tower and daily lanterns")
			return
		end
		data.keys -= crate.keys
	elseif crate.price then
		if not Rewards.mayBuyRandom(player) then
			Sessions.notify(player, "This crate isn't available where you live. Island Crates are!")
			return
		elseif data.cash < crate.price then
			Sessions.notify(player, "Win aura battles to get more Ryo")
			return
		end
		data.cash -= crate.price
	end
	Rewards.open(player, session, crate.id)
end)

-- Hands over what the wheel landed on. Also runs when someone leaves mid-spin,
-- so a spin is never lost.
function Rewards.finishSpins(player: Player, session: Sessions.Session)
	local prizes = session.spinPrizes
	session.spinPrizes = {}
	for _, prize in prizes do
		Rewards.give(player, session, prize)
	end
end

-- Always answers: with the prize the wheel lands on, or with why it won't turn.
spinRemote.OnServerEvent:Connect(function(player: Player, quick: unknown)
	local session = Sessions.all[player]
	if not session then
		return
	elseif os.clock() < session.spinUntil then
		spinRemote:FireClient(player, nil, "The wheel is still turning")
		return
	end
	local data = session.data
	if data.spinDay < today() then
		data.spinDay = today()
	elseif data.spins > 0 then
		data.spins -= 1
	else
		Sessions.publish(player)
		spinRemote:FireClient(player, nil, "No spins left")
		return
	end
	session.spinUntil = os.clock() + (if quick == true then QUICK_SECONDS else SPIN_AGAIN)
	Sessions.publish(player)
	local prize, index = Prizes.pick(Prizes.Wheel, math.random())
	table.insert(session.spinPrizes, prize)
	spinRemote:FireClient(player, index, nil, quick == true)
	-- The wheel turns first, then you get it.
	task.delay(if quick == true then QUICK_SECONDS else SPIN_SECONDS, function()
		if Sessions.all[player] == session then
			Rewards.finishSpins(player, session)
		end
	end)
end)

-- Coming back -------------------------------------------------------------------

dayRemote.OnServerEvent:Connect(function(player: Player)
	local session = Sessions.all[player]
	if not session or session.data.lastDaily >= today() then
		return
	end
	local data = session.data
	data.lastDaily = today()
	data.streak += 1
	Rewards.give(player, session, Prizes.Days[(data.streak - 1) % #Prizes.Days + 1], true)
end)

-- There is always one egg. You can see who's inside while you wait.
function Rewards.layEgg(session: Sessions.Session, now: number)
	if not Pets.find(session.data.eggPet) then
		session.data.eggDay = now // DAY
		session.data.eggPet = (Prizes.pick(Prizes.Egg, math.random())).pet :: string
	end
end

eggRemote.OnServerEvent:Connect(function(player: Player)
	local session = Sessions.all[player]
	if not session or session.data.eggPet == "" or today() <= session.data.eggDay then
		return
	end
	local id = session.data.eggPet
	session.data.eggPet = ""
	Rewards.layEgg(session, os.time())
	Rewards.give(player, session, { pet = id })
end)

function Rewards.fillJar(session: Sessions.Session, now: number)
	local data = session.data
	local away = if data.lastSeen > 0 then now - data.lastSeen else 0
	if away < Config.JarMinutes * 60 then
		return
	end
	local seconds = math.min(away, Stats.jarHours(session.passes.BigJar == true, data.top) * 3600)
	local function fill(rate: number, have: number): number
		return math.floor(math.min(seconds * rate * Config.JarRate, math.max(Config.JarSmallest, have)))
	end
	if data.awake == 1 or data.afk == 1 then
		data.jarAura = math.max(data.jarAura, fill(Config.AuraPerSecond, data.aura))
	end
	data.jarStrength = math.max(data.jarStrength, fill(Config.AfkPerSecond, data.strength))
	data.jarStamina = math.max(data.jarStamina, fill(Config.AfkPerSecond, data.stamina))
	data.jarSeconds = seconds
end

jarRemote.OnServerEvent:Connect(function(player: Player)
	local session = Sessions.all[player]
	if not session or session.data.jarSeconds == 0 then
		return
	end
	local data = session.data
	-- What the window showed is what you get.
	data.aura += data.jarAura
	data.strength += data.jarStrength
	data.stamina += data.jarStamina
	data.jarAura, data.jarStrength, data.jarStamina, data.jarSeconds = 0, 0, 0, 0
	Sessions.publish(player)
end)

-- Fusing and the Index ------------------------------------------------------------

local function takePet(session: Sessions.Session, id: string)
	local data = session.data
	if (data.spares[id] or 0) > 0 then
		data.spares[id] -= 1 -- a spare goes first, and you keep your own
		return
	end
	data.owned["pet_" .. id] = nil
	data.radiant[id] = nil
	data.petXp[id] = nil
	data.pet = Pets.sendHome(data.pet, id)
end

fuseRemote.OnServerEvent:Connect(function(player: Player, makes: unknown)
	local session = Sessions.all[player]
	if not session or Combat.fighterOf(player) then
		return
	end
	for _, recipe in Pets.Recipes do
		if recipe.makes == makes then
			local owned = session.data.owned
			if not owned["pet_" .. recipe.light] or not owned["pet_" .. recipe.shadow] then
				Sessions.notify(player, "You need both spirits to fuse them")
				return
			end
			takePet(session, recipe.light)
			takePet(session, recipe.shadow)
			Sessions.notify(player, Rewards.givePet(player, session, recipe.makes), PINK)
			session.data.pet = Pets.call(session.data.pet, recipe.makes)
			Sessions.publish(player)
		end
	end
end)

radiantRemote.OnServerEvent:Connect(function(player: Player, id: unknown)
	local session = Sessions.all[player]
	local pet = if type(id) == "string" then Pets.find(id) else nil
	if not session or not pet then
		return
	end
	local data = session.data
	if not data.owned[Pets.key(pet)] or data.radiant[pet.id] or (data.spares[pet.id] or 0) < Pets.RadiantCost then
		return
	end
	data.spares[pet.id] -= Pets.RadiantCost
	data.radiant[pet.id] = true
	player:SetAttribute("NewPet", `{pet.id},{Workspace:GetServerTimeNow()}`)
	Sessions.notify(player, `{pet.name} is RADIANT! +{math.floor(Pets.RadiantBoost * 100 + 0.5)}% more training`, GOLD)
	if pet.group ~= "Under" then
		Rewards.announce(player, `{player.DisplayName} made a Radiant {pet.name}!`)
	end
	Sessions.publish(player)
end)

pageRemote.OnServerEvent:Connect(function(player: Player, id: unknown)
	local session = Sessions.all[player]
	for _, group in Pets.Groups do
		if session and group.id == id and not group.weekly and not session.data.prizes[group.id] then
			for _, pet in Pets.of(group.id) do
				-- The one you can only get with Robux doesn't count.
				if not session.data.found[pet.id] and not pet.pass then
					return
				end
			end
			session.data.prizes[group.id] = true
			Rewards.give(player, session, { keys = 3 }, true)
			Rewards.give(player, session, { cash = group.prize }, true)
			if not group.rebirths then
				Rewards.announce(player, `{player.DisplayName} finished the {group.name} page of the Index!`)
			end
		end
	end
end)

-- What a boss drops for one player. Everyone who helped gets their own roll.
function Rewards.drop(player: Player, session: Sessions.Session, element: string)
	local data = session.data
	local wins = (data.bossWins[element] or 0) + 1
	data.bossWins[element] = wins
	local list = Pets.of(element)
	local prize: Pets.Pet? = nil
	for _, pet in list do
		if pet.rarity == "Mythic" and not data.found[pet.id] and wins >= Prizes.MythicMeter then
			prize = pet
		end
	end
	local better = if Sessions.event == "Boss" then 1.5 else 1
	local roll = math.random() * 100
	for i = #list, 1, -1 do -- the rarest first
		local pet = list[i]
		roll -= Prizes.Drops[pet.rarity] * (if pet.rarity == "Common" then 1 else better)
		if not prize and roll < 0 then
			prize = pet
		end
	end
	local meter = (data.meters[element] or 0) + 1
	if not prize and meter >= Prizes.DropMeter then
		-- One you don't have yet, if there is one
		local wanted: Pets.Pet? = nil
		for _, pet in list do
			if pet.rarity ~= "Mythic" and (not wanted or data.found[wanted.id]) then
				wanted = pet
			end
		end
		prize = wanted
	end
	if prize then
		data.meters[element] = 0
		Sessions.notify(player, Rewards.givePet(player, session, prize.id), prize.accent)
	else
		data.meters[element] = meter
		Sessions.notify(player, `No spirit this time. {Prizes.DropMeter - meter} more {if Prizes.DropMeter - meter == 1 then "win" else "wins"} and one is certain!`)
	end
	Sessions.publish(player)
end

-- Settings: messages about you in chat, Kairo's reminders, and being challenged
hushRemote.OnServerEvent:Connect(function(player: Player, what: unknown, on: unknown)
	local session = Sessions.all[player]
	if session then
		if what == "Tips" then
			session.data.quiet = 1 - session.data.quiet
		elseif what == "Duels" then
			session.data.noDuels = 1 - session.data.noDuels
		elseif what == "Trades" then
			session.data.noTrades = 1 - session.data.noTrades
		elseif what == "Sound" then
			session.data.muted = if on == true then 0 else 1
		elseif what == "Vfx" then
			session.data.noVfx = if on == true then 0 else 1
		else
			session.data.hushed = 1 - session.data.hushed
		end
		Sessions.publish(player)
	end
end)

-- Pets from before the Index existed count as found.
function Rewards.catchUp(session: Sessions.Session)
	for _, pet in Pets.List do
		if session.data.owned[Pets.key(pet)] then
			session.data.found[pet.id] = true
		end
	end
end

function Rewards.start()
	Players.PlayerRemoving:Connect(function(player)
		mayBuy[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(CHAT_GAP)
			local message = table.remove(news, 1)
			if message then
				announceRemote:FireAllClients(message)
			end
		end
	end)
end

return Rewards
