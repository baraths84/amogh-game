--!strict
-- The huss trainer beside the shops: bought and upgraded with game money. Standing on its
-- treadmill trains your huss, so it lasts longer and you get more of them per race.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Sessions = require(script.Parent.Sessions)

local Trainer = {}

function Trainer.buy(session: Sessions.Session)
	local data = session.data
	local price = Economy.trainerPrice(data.trainer)
	if session.race or not price then
		return
	end
	if not Sessions.pay(session, price) then
		Sessions.note(session.player, `You need ${Economy.short(price - data.money)} more`, "bad")
		return
	end
	data.trainer += 1
	session.dirty = true
	Sessions.note(session.player, if data.trainer == 1 then "The huss trainer is yours! Step on the treadmill." else `Huss trainer level {data.trainer}! It trains faster.`, "good")
end

-- One moment on the treadmill
function Trainer.train(session: Sessions.Session, seconds: number)
	local data = session.data
	local needs = Economy.training(data.huss)
	if data.trainer < 1 or not needs then
		return
	end
	data.hussTrained += seconds * Config.Trainer.faster ^ (data.trainer - 1)
	if data.hussTrained >= needs then
		local _, before = Economy.huss(data.huss)
		data.hussTrained = 0
		data.huss += 1
		session.dirty = true
		local long, many = Economy.huss(data.huss)
		Sessions.note(session.player, if many > before then `Your huss is level {data.huss}: now {many} husses per race!` else `Your huss is level {data.huss}: it lasts {string.format("%.1f", long)} seconds!`, "good")
	end
end

function Trainer.start()
	local belt = (Workspace :: any).Map.Trainer.Zone :: BasePart
	local at, size = belt.Position, belt.Size / 2
	task.spawn(function()
		while true do
			local gone = task.wait(0.25)
			for player, session in Sessions.all do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local gap = if root and not session.race then root.Position - at else nil
				local on = gap ~= nil and math.abs(gap.X) < size.X and math.abs(gap.Y) < size.Y and math.abs(gap.Z) < size.Z
				if on then
					Trainer.train(session, math.min(gone, 1))
				end
				-- The screens draw the bar from this
				player:SetAttribute("Trained", if on then session.data.hussTrained else nil)
			end
		end
	end)
end

return Trainer
