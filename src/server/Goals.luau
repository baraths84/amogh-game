--!strict
-- Pays for each goal in src/shared/Goals.luau as you finish it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local List = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Goals"))
local Guardian = require(script.Parent.Guardian)
local Sessions = require(script.Parent.Sessions)
local Spirits = require(script.Parent.Spirits)

local GOLD = Color3.fromRGB(255, 215, 70)
local BOSS_AGAIN = 270 -- a boss stays up for three minutes. If it wins, you get a rest
local GAP = 3 -- seconds between two prizes, so each can be seen

local Goals = {}

-- Runs twice a second for everyone, once the tutorial is over
function Goals.update(player: Player, session: Sessions.Session)
	local data = session.data
	local goal = List.now(data.goal)
	if not goal or data.tutorial ~= 1 then
		return
	end
	if goal.wild and Workspace:GetAttribute("Wild") == nil then
		Spirits.showWild() -- nobody waits around for one
	end
	if goal.boss and os.clock() >= session.nextBoss and Workspace:GetAttribute("GuardianUntil") == nil then
		session.nextBoss = os.clock() + BOSS_AGAIN
		Guardian.wakeNow()
	end
	if List.have(data.goal, data) < goal.need or os.clock() < session.nextGoal then
		return
	end
	session.nextGoal = os.clock() + GAP
	data.goal += 1
	local prizes = {}
	if goal.cash then
		table.insert(prizes, `+{Sessions.earnCash(player, goal.cash)} Ryo`)
	end
	if goal.keys then
		local keys = Sessions.earnKeys(player, goal.keys)
		table.insert(prizes, if keys == 1 then "+1 key" else `+{keys} keys`)
	end
	Sessions.notify(player, `GOAL DONE! {table.concat(prizes, " and ")}`, GOLD)
	Sessions.publish(player)
end

return Goals
