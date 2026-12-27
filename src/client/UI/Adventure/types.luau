--!strict
-- What the motion lane hands to the interface. All times are server times (Workspace:GetServerTimeNow()). The interface counts
-- by itself between calls, so call again only when something changes: passing the same table every frame is wasted work.

-- UI.challenge(state?)  the entity you are near and have not won; nil hides the banner.
export type Challenge = {
	temper: string, -- "restless" | "sealed" | "watching"
	species: string, -- Config/Species id
	mutation: string?, -- nil = "none"
	tier: number, -- 1..4, attribute Tier
	total: number?, -- restless: hops at the start (Tempers.restless.hops[tier]); sealed: Stones. Nothing for watching
	done: number?, -- restless: hops already made; sealed: stones lit. Nothing for watching
	lit: number?, -- sealed: the Lit bit mask, so that each dot is its own stone
	ends: number?, -- sealed: SealEnd (nil or 0 = nobody started it)
	phase: number?, -- watching: attribute Phase; the eye opens and closes by itself with Tempers.looking
	won: boolean?, -- true = it is yours to pick up for a few seconds: the banner says so
}

-- UI.trial(state?)  the race you are in; nil hides it. The result card stays until it is tapped or a few seconds pass.
export type Trial = {
	id: string, -- Config/Trials id
	ring: number, -- next ring, 1-based (attribute TrialRing; 0 = countdown)
	rings: number,
	start: number, -- attribute TrialStart: when the clock starts; before it the interface counts 3-2-1
	result: TrialResult?, -- Fx TrialDone / TrialLost: stops the clock and shows the card
}
export type TrialResult = {
	time: number?, -- seconds; nil = did not finish
	medal: number, -- 0 none, 1 bronze, 2 silver, 3 gold
	best: number?, -- best time so far, this one included
	first: boolean?, -- first time with this medal
}

-- UI.reward{...}  something was won: a card pops for a moment and its amounts fly to their counters. Cards queue.
export type Reward = {
	kind: string, -- "chest" | "memory" | "task" | "gift"
	id: string?, -- chest id (old, gilded, ancient) or memory zone (lobby, forest, desert, frost)
	coins: number?,
	gems: number?,
	xp: number?,
	found: number?, -- memory: how many of its zone
	total: number?,
}

-- UI.powerPressed(fn) -> disconnect       fn(id) when the button of "dash" | "sense" | "veil" is pressed (mouse, touch).
--                                         Keys (Q, F, V) and movement belong to the motion lane.
-- UI.powerCooldown(id, seconds)           starts the sweep on that button; 0 clears it.
-- Shown by the interface alone, nothing to call: XP, chain, task card, KeeperLevel (level, power, rank), TaskDone.
return {}
