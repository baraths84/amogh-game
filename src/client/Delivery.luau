--!strict
-- How a line is acted. The computer voice reads everything the same way, so
-- this bends its pitch and loudness as it goes, using the punctuation:
-- shouts climb, trailing dots sink to a hush, and questions lift at the end.
local Delivery = {}

export type Phrase = { from: number, to: number, mark: string } -- from and to are shares of the line

function Delivery.phrases(message: string): { Phrase }
	local list: { Phrase } = {}
	local start = 1
	while start <= #message do
		local _, stop = string.find(message, "[%.!%?,]+", start)
		local last = stop or #message
		local mark = string.sub(message, last, last)
		if string.sub(message, last - 2, last) == "..." then
			mark = "..."
		end
		table.insert(list, { from = (start - 1) / #message, to = last / #message, mark = mark })
		start = last + 1
	end
	return list
end

-- along is how much of the line has been said, from 0 to 1.
-- Returns the pitch, where 1 is normal, and the loudness.
function Delivery.at(phrases: { Phrase }, along: number, drama: number): (number, number)
	for _, phrase in phrases do
		if along <= phrase.to then
			local t = math.clamp((along - phrase.from) / math.max(0.001, phrase.to - phrase.from), 0, 1)
			local pitch, loud = 0.03 - 0.07 * t, 1 -- a plain sentence settles
			if phrase.mark == "!" then
				pitch, loud = 0.02 + 0.07 * math.sin(t * math.pi * 0.8), 1.15 + 0.2 * t
			elseif phrase.mark == "?" then
				pitch, loud = -0.01 + 0.11 * t * t, 1
			elseif phrase.mark == "..." then
				pitch, loud = -0.02 - 0.09 * t, 0.95 - 0.25 * t
			elseif phrase.mark == "," then
				pitch, loud = 0.05 * t, 1
			end
			return 1 + pitch * drama, loud
		end
	end
	return 1, 1
end

return Delivery
