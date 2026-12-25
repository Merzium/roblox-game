--!strict
-- Makes a trade atomic across two profiles, whatever crashes in between.
--   1. both profiles are saved with the trade id in `pending` (creatures unchanged)
--   2. one record with both sides is written: THE commit point
--   3. each profile takes its side and drops the id from `pending`; both live in one key, so that is atomic
-- A profile found with a pending id reads the record: committed -> take the side, none -> cancelled.
-- `decide` is first-writer-wins, so a slow server can never commit what a reload already cancelled.
local DataStoreService = game:GetService("DataStoreService")

local Schema = require(script.Parent.ProfileSchema)

export type Record = { cancelled: boolean?, a: number?, b: number?, aGives: { any }?, bGives: { any }? }

local STORE = "Trades_v1"
local RETRIES = 4
local TradeJournal = {
	CANCELLED = { cancelled = true } :: Record,
	frozen = {} :: { [string]: boolean }, -- uids of trades both sides accepted; the Dispatcher refuses requests on them
}

local function store(): any
	return DataStoreService:GetDataStore(STORE)
end

-- Yields. Writes `wanted` unless something is already decided. nil = unknown (DataStore error), ask again.
function TradeJournal.decide(id: string, wanted: Record): Record?
	local outcome: Record? = nil
	local ok, err = pcall(function()
		store():UpdateAsync(id, function(old: any): any
			outcome = old or wanted
			return if old then nil else wanted
		end)
	end)
	if not ok then
		warn(`[TradeJournal] {id}: {err}`)
		return nil
	end
	return outcome
end

-- Only once neither saved profile has the id in `pending` any more.
-- shortcut: records of trades that crashed half way are kept forever (a few hundred bytes each), sweep them if they ever add up
function TradeJournal.forget(id: string)
	pcall(function()
		store():RemoveAsync(id)
	end)
end

-- Settles one pending id in memory. Does nothing the second time.
function TradeJournal.settle(profile: Schema.Profile, userId: number, id: string, record: Record)
	local at = table.find(profile.pending, id)
	if not at then
		return
	end
	table.remove(profile.pending, at)
	if record.cancelled then
		return
	end
	local mine = record.a == userId
	for _, c in (if mine then record.aGives else record.bGives) or {} do
		profile.creatures[c.uid] = nil
		for slot, uid in profile.slots do
			if uid == c.uid then
				profile.slots[slot] = nil
			end
		end
	end
	for _, c in (if mine then record.bGives else record.aGives) or {} do
		profile.creatures[c.uid] = Schema.creature(c.uid, c)
	end
end

-- On load. Yields; false when the DataStore cannot tell how a trade ended: do not play that profile.
function TradeJournal.settleAll(profile: Schema.Profile, userId: number): boolean
	for _, id in table.clone(profile.pending) do
		local record = TradeJournal.decide(id, TradeJournal.CANCELLED)
		for try = 1, RETRIES do
			if record then
				break
			end
			task.wait(2 ^ (try - 1))
			record = TradeJournal.decide(id, TradeJournal.CANCELLED)
		end
		if not record then
			return false
		end
		TradeJournal.settle(profile, userId, id, record)
	end
	return true
end

return TradeJournal
