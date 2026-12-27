--!strict
-- Every number that changes how the game feels lives here.

-- How meditating looks at each rank
export type Meditation = {
	arms: "Knees" | "Prayer" | "Open",
	hover: number, -- studs off the ground
	rings: number,
	orbs: number,
	lightning: number,
	wings: boolean, -- energy wings and a pillar of light
}
export type AuraTier = { name: string, min: number, color: Color3, rate: number, meditation: Meditation }

local Config = {
	-- Strength: hold click (or the TRAIN button) in the Strength Yard.
	StrengthPerRep = 1,
	RepInterval = 0.25, -- seconds between reps while holding
	MaxRepsPerSecond = 5, -- the server ignores anything faster

	-- Stamina: keep moving on the Stamina Track.
	StaminaWalking = 3, -- per second
	StaminaSprinting = 4.5, -- per second

	-- Aura: stand still anywhere to meditate. The Aura Plaza is faster.
	AuraPerSecond = 1,
	AuraPlazaBonus = 2,
	MeditateAfter = 1, -- seconds of standing still
	MeditateAfterRep = 1.5, -- seconds since your last strength rep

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
		{
			name = "No Aura",
			min = 0,
			color = Color3.fromRGB(200, 205, 215),
			rate = 0,
			meditation = { arms = "Knees", hover = 0, rings = 1, orbs = 0, lightning = 0, wings = false },
		},
		{
			name = "Spark",
			min = 25,
			color = Color3.fromRGB(120, 210, 255),
			rate = 8,
			meditation = { arms = "Knees", hover = 0.8, rings = 1, orbs = 2, lightning = 0, wings = false },
		},
		{
			name = "Glow",
			min = 100,
			color = Color3.fromRGB(90, 255, 160),
			rate = 14,
			meditation = { arms = "Prayer", hover = 1.6, rings = 2, orbs = 4, lightning = 0, wings = false },
		},
		{
			name = "Blaze",
			min = 400,
			color = Color3.fromRGB(255, 150, 50),
			rate = 22,
			meditation = { arms = "Prayer", hover = 2.6, rings = 3, orbs = 6, lightning = 0, wings = false },
		},
		{
			name = "Storm",
			min = 1500,
			color = Color3.fromRGB(180, 100, 255),
			rate = 32,
			meditation = { arms = "Open", hover = 3.8, rings = 3, orbs = 8, lightning = 3, wings = false },
		},
		{
			name = "Legend",
			min = 6000,
			color = Color3.fromRGB(255, 215, 70),
			rate = 45,
			meditation = { arms = "Open", hover = 5.2, rings = 2, orbs = 12, lightning = 4, wings = true },
		},
	} :: { AuraTier },
}

return Config
