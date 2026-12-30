--!strict
-- The huss trainer: a basketball court in front of every base. It's locked until its owner
-- buys it with game money. Standing on your own court trains your huss, also while you do
-- nothing, so it lasts longer and you get more of them per race. Nobody else sees your court, so
-- each player's own screen builds it (TrainerView). Here is only what counts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Plots = require(Shared:WaitForChild("Plots"))
local Sessions = require(script.Parent.Sessions)

local Trainer = {}

-- Where they are, seen from the middle of their court
local function gap(session: Sessions.Session): Vector3?
	local character = session.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root then (Plots.court(session.plot)):PointToObjectSpace(root.Position) else nil
end

function Trainer.buy(session: Sessions.Session)
	local data = session.data
	local price = Economy.trainerPrice(data.trainer)
	local at = gap(session)
	if session.race or not price or not at or at.Magnitude > 45 then
		return
	end
	if not Sessions.pay(session, price) then
		Sessions.note(session.player, `You need ${Economy.short(price - data.money)} more`, "bad")
		return
	end
	data.trainer += 1
	if data.trainer == 1 and data.huss == 0 then -- the first level comes with it, so they notice right away what it's for
		data.huss, data.hussTrained = 1, 0
	end
	session.dirty = true
	if data.trainer > 1 then
		Sessions.note(session.player, `Court level {data.trainer}! It trains your huss {Config.Trainer.faster}x faster, so you can huss longer.`, "good")
	elseif data.tips.court or data.tips.prizes then -- or else Client > Opening tells them, in big words
		Sessions.note(session.player, "The court is yours! It makes your huss last longer. Stand on it to train.", "good")
	end
end

-- One moment on the court
function Trainer.train(session: Sessions.Session, seconds: number)
	local data = session.data
	local needs = Economy.training(data.huss)
	if data.trainer < 1 or not needs then
		return
	end
	if os.clock() < (session.double or 0) then
		seconds *= 2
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

-- The x2 button
function Trainer.double(session: Sessions.Session)
	local now, rules = os.clock(), Config.Double
	if session.player:GetAttribute("Trained") == nil or now < (session.nextDouble or 0) then
		return
	end
	session.double, session.nextDouble = now + rules.seconds, now + rules.seconds + rules.every - 1
end

function Trainer.start()
	task.spawn(function()
		while true do
			local gone = task.wait(0.25)
			for player, session in Sessions.all do
				local at = if session.race or session.data.trainer < 1 then nil else gap(session)
				local edge = Plots.Court + 0.8
				local on = at ~= nil and math.abs(at.X) < edge and math.abs(at.Z) < edge and at.Y > 0 and at.Y < 14
				if on then
					Trainer.train(session, math.min(gone, 1))
				end
				-- The screens draw the bar and the ball from this
				player:SetAttribute("Trained", if on then session.data.hussTrained else nil)
			end
		end
	end)
end

return Trainer
