--!strict
-- Every number that changes how the game feels lives here.

export type AuraTier = { name: string, min: number, color: Color3, rate: number }

local Config = {
	-- Strength: hold click (or the TRAIN button) in the Strength Yard.
	StrengthPerRep = 1,
	RepInterval = 0.25, -- seconds between reps while holding
	MaxRepsPerSecond = 5, -- the server ignores anything faster

	-- Stamina: keep moving on the Stamina Track.
	StaminaWalking = 3, -- per second
	StaminaSprinting = 4.5, -- per second

	-- Aura: stand still in the Aura Temple.
	AuraPerSecond = 1,

	-- Rebirth: resets strength and stamina, keeps aura.
	RebirthMultiplier = 1.5,
	RebirthBaseNeed = 400, -- strength AND stamina needed the first time
	RebirthNeedGrowth = 1.6,

	-- Sprinting
	WalkSpeed = 16,
	SprintSpeed = 26,
	BaseEnergy = 100,
	EnergyDrain = 20, -- per second
	EnergyRegen = 15, -- per second

	AutosaveSeconds = 60,

	AuraTiers = {
		{ name = "No Aura", min = 0, color = Color3.fromRGB(200, 205, 215), rate = 0 },
		{ name = "Spark", min = 25, color = Color3.fromRGB(120, 210, 255), rate = 8 },
		{ name = "Glow", min = 100, color = Color3.fromRGB(90, 255, 160), rate = 14 },
		{ name = "Blaze", min = 400, color = Color3.fromRGB(255, 150, 50), rate = 22 },
		{ name = "Storm", min = 1500, color = Color3.fromRGB(180, 100, 255), rate = 32 },
		{ name = "Legend", min = 6000, color = Color3.fromRGB(255, 215, 70), rate = 45 },
	} :: { AuraTier },
}

return Config
