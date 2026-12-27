--!strict
-- Races against the clock: touch the altar, then every ring in order. Medal times in seconds, { bronze, silver, gold }.
export type Trial = { id: string, times: { number }, coins: number, minutes: number }

local list: { Trial } = {
	{ id = "forest", times = { 60, 44, 32 }, coins = 400, minutes = 3 },
	{ id = "desert", times = { 65, 48, 35 }, coins = 20000, minutes = 3 },
	{ id = "frost", times = { 70, 52, 38 }, coins = 2000000, minutes = 3 },
}
local byId: { [string]: Trial } = {}
for _, t in list do
	byId[t.id] = t
end

return {
	list = list,
	byId = byId,
	COUNTDOWN = 3,
	RING_REACH = 9, -- studs from the centre of a ring
	GEMS = { 5, 10, 20 }, -- once per medal and trial
	REPEAT = 480, -- seconds until a trial pays its coins again; medals and best times always count
}
