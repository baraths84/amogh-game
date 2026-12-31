--!strict
-- The last thing the server said about this player. Read it, never change it.
export type Item = { id: number, kind: string, level: number, slot: number?, pays: number? }
export type State = {
	money: number, speed: number, strength: number, backpack: number, rebirths: number, baseLevel: number,
	best: number, races: number, wins: number, items: { Item }, pendingEggs: number, claimed:{[string]:boolean}, shells: {{id:number, ready:number, locked:boolean?, rarity:string}}, journey:number, instantUsed:number, dailyDate:number, dailyEggs:number, holding: { string }, found: { [string]: boolean },
	tips: { [string]: boolean }, speedFactor: number, speedShown: number, runSpeed: number, capacity: number, income: number, bonus: number,
	trainer: number, huss: number, egg: number, prizeDay: number, prizes: number, games: { [string]: number },
	wheelDay: number, spins: number, blocks: { string }, maySpin: boolean,
	passes: { [string]: boolean }, plot: number, friendBoost: number,
	skins: { [string]: boolean }, skin: string, trails: { [string]: boolean }, trail: string, peak: number,
	auras: { [string]: boolean }, aura: string, gift: number, gamesPaid: { day: number, times: number },
	stock: { day: number, bought: { [string]: number } },
	boosts: { [string]: number }, helmets: number, boostsAt: number, -- seconds left at that moment
}

local State = {}
State.now = nil :: State?
local listeners: { (State) -> () } = {}

function State.watch(f: (State) -> ())
	table.insert(listeners, f)
	if State.now then
		f(State.now)
	end
end

function State.set(new: State)
	new.boostsAt = os.clock()
	State.now = new
	for _, f in listeners do
		f(new)
	end
end

return State
