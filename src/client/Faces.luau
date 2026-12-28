--!strict
-- What everyone in the story of the Under looks like
local People = require(script.Parent.People)

local rgb = Color3.fromRGB

local Faces: { [string]: People.Look } = {
	kairo = { skin = rgb(222, 178, 142), hair = rgb(38, 32, 58), eyes = rgb(64, 206, 200), top = rgb(38, 44, 96), trim = rgb(64, 206, 200), legs = rgb(32, 32, 62), shoes = rgb(26, 26, 40), style = "Topknot", outfit = "Ninja", shorts = false, scale = 1 },
	mira = { skin = rgb(222, 178, 142), hair = rgb(196, 190, 204), eyes = rgb(255, 206, 140), top = rgb(120, 70, 96), trim = rgb(255, 206, 140), legs = rgb(70, 48, 74), shoes = rgb(48, 38, 52), style = "Bun", outfit = "Ninja", shorts = false, scale = 0.94 },
	taro = { skin = rgb(190, 138, 100), hair = rgb(74, 50, 36), eyes = rgb(126, 236, 180), top = rgb(58, 104, 90), trim = rgb(222, 196, 140), legs = rgb(66, 62, 58), shoes = rgb(60, 44, 36), style = "Afro", outfit = "Jacket", shorts = true, scale = 0.98 },
	oren = { skin = rgb(150, 102, 70), hair = rgb(34, 28, 28), eyes = rgb(255, 150, 130), top = rgb(66, 34, 44), trim = rgb(206, 80, 70), legs = rgb(34, 30, 40), shoes = rgb(26, 22, 30), style = "Topknot", outfit = "Ninja", shorts = false, scale = 1.12 },
	ines = { skin = rgb(244, 208, 178), hair = rgb(60, 110, 170), eyes = rgb(110, 172, 220), top = rgb(44, 74, 110), trim = rgb(150, 220, 255), legs = rgb(36, 52, 78), shoes = rgb(200, 198, 190), style = "Short", outfit = "Vest", shorts = true, scale = 0.96 },
	suri = { skin = rgb(222, 178, 142), hair = rgb(236, 226, 244), eyes = rgb(190, 160, 255), top = rgb(92, 66, 140), trim = rgb(255, 214, 150), legs = rgb(50, 40, 80), shoes = rgb(36, 30, 54), style = "Long", outfit = "Ninja", shorts = false, scale = 0.98 },
}

return Faces
