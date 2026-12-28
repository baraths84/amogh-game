--!strict
-- Every day of the week has its own theme. Days change at midnight UTC.
export type Day = { id: string, title: string, line: string, short: string, color: Color3 }

local rgb = Color3.fromRGB
local Days = {}

-- Sunday first
Days.List = {
	{ id = "Boss", title = "BOSS SUNDAY", line = "Bosses wake twice as often and drop more spirits!", short = "more bosses and spirits", color = rgb(255, 110, 90) },
	{ id = "Spirit", title = "SPIRIT MONDAY", line = "Wild spirits turn up twice as often!", short = "2x wild spirits", color = rgb(150, 230, 160) },
	{ id = "Strength", title = "TITAN TUESDAY", line = "Everyone gains 2x strength today!", short = "2x strength", color = rgb(255, 120, 96) },
	{ id = "Ryo", title = "WEALTHY WEDNESDAY", line = "Everything you do pays 2x Ryo!", short = "2x Ryo", color = rgb(255, 214, 90) },
	{ id = "Stamina", title = "TRACK THURSDAY", line = "Everyone gains 2x stamina today!", short = "2x stamina", color = rgb(110, 200, 255) },
	{ id = "Disaster", title = "STORM FRIDAY", line = "Disasters come twice as often, and pay more!", short = "2x disasters", color = rgb(190, 160, 255) },
	{ id = "Aura", title = "AURA SATURDAY", line = "Everyone earns 2x aura today!", short = "2x aura", color = rgb(255, 176, 74) },
} :: { Day }

-- time is in seconds, like os.time()
function Days.index(time: number): number
	return (time // 86400 + 4) % 7 + 1
end

function Days.find(id: string?): Day?
	for _, day in Days.List do
		if day.id == id then
			return day
		end
	end
	return nil
end

return Days
