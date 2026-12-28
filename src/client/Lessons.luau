--!strict
-- When you unlock a power, Kairo tells you how to use it and waits while you try
-- it. Then he names the next one to work toward. One lesson at a time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Skills = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Skills"))
local Speech = require(script.Parent.Speech)
local Guide = require(script.Parent.Guide)
local Kairo = require(script.Parent.Kairo)

local MANY = 3 -- this many at once get one message, not a lesson each
local TRY_SECONDS = 25 -- moves on if you don't want to try it now
local PRAISE = { "That's it!", "Look at you go!", "Perfect!" }

local player = Players.LocalPlayer
local Lessons = {}
local waiting: { Skills.Skill } = {}
local teaching = false
local status: string? = nil

local function stat(name: string): number
	return player:GetAttribute(name) :: number? or 0
end

local function busy(): boolean
	return Guide.touring() or player:GetAttribute("Arena") ~= nil or player:GetAttribute("Station") ~= nil
end

function Lessons.how(skill: Skills.Skill): string
	return if UserInputService.TouchEnabled then skill.touch else skill.key
end

-- A hint at the next power: what it's like, never how much aura it takes. He
-- keeps quiet about powers until the Spirit Tree has given you your first jump.
local function hint(): string?
	local skill = Skills.next(stat("Aura"))
	return if skill and stat("Aura") >= Config.DoubleJumpAura then skill.tease else nil
end

local function teach(skill: Skills.Skill)
	local before = player:GetAttribute(skill.used)
	local how = Lessons.how(skill)
	status = `{skill.name}: {how}`
	Kairo.say(`{skill.lesson} {how}.`)
	local giveUp = os.clock() + TRY_SECONDS
	local used = false
	while not used and os.clock() < giveUp and not busy() do
		task.wait(0.1)
		local now = player:GetAttribute(skill.used)
		used = now ~= nil and now ~= before
	end
	status = nil
	if #waiting > 0 or busy() then
		return -- straight on to the next one, or out of your way
	end
	task.wait(if used then 1.2 else 0)
	local praise = if used then PRAISE[math.random(#PRAISE)] else "Try it whenever you like."
	local done = Skills.next(stat("Aura")) == nil
	local more = if done then "That's every aura power I know." else hint()
	Speech.wait(Kairo.say(if more then `{praise} {more}` else praise) + 0.5)
end

local function work()
	if teaching then
		return
	end
	teaching = true
	task.spawn(function()
		while #waiting > 0 do
			if busy() then
				task.wait(0.5)
			else
				teach(table.remove(waiting, 1) :: Skills.Skill)
			end
		end
		teaching = false
	end)
end

-- The line to show under the notices while a lesson is on
function Lessons.status(): string?
	return if busy() then nil else status
end

function Lessons.start()
	local aura, rebirths = nil :: number?, stat("Top")
	local function check()
		if not player:GetAttribute("Loaded") then
			return
		end
		local nowAura, nowRebirths = stat("Aura"), stat("Top")
		if aura then
			for _, skill in Skills.List do
				local new = Skills.has(skill, nowAura, nowRebirths) and not Skills.has(skill, aura, rebirths)
				-- The tour teaches the aura form itself.
				if new and not (skill.id == "Form" and Guide.touring()) then
					table.insert(waiting, skill)
				end
			end
		end
		aura, rebirths = nowAura, nowRebirths
		if #waiting >= MANY then
			local count = #waiting
			table.clear(waiting)
			if not busy() then
				Kairo.say(`{count} new powers! Tap the gear, then GUIDE, to see how to use them.`)
			end
		elseif #waiting > 0 then
			work()
		end
	end
	player:GetAttributeChangedSignal("Loaded"):Connect(check)
	player:GetAttributeChangedSignal("Aura"):Connect(check)
	player:GetAttributeChangedSignal("Top"):Connect(check)
	check()
end

return Lessons
