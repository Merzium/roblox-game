--!strict
-- Den-for-den Wildling trades. Nothing moves until commit, which re-checks every rule and goes through
-- TradeJournal, so neither a player leaving nor a server crash can copy or lose a Wildling.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Profiles = require(script.Parent.Parent.Profiles)
local Replicator = require(script.Parent.Parent.Replicator)
local TradeJournal = require(script.Parent.Parent.TradeJournal)
local QuestsService = require(script.Parent.QuestsService)

type Profile = Profiles.Profile
type Side = { player: Player, uids: { string }, ready: boolean }
type Session = { sides: { Side }, locksAt: number?, countdown: thread?, committing: boolean? }

local REQUEST_SECONDS = 20
local TradeService = { actions = {} }
local actions = TradeService.actions :: { [string]: any }
local requests: { [Player]: { [Player]: number } } = {} -- [target][from] = expires at; negative once declined, so it cannot pop up again at once
local sessions: { [Player]: Session } = {}

local function sidesOf(session: Session, player: Player): (Side, Side)
	local a, b = session.sides[1], session.sides[2]
	if a.player == player then
		return a, b
	end
	return b, a
end

local function tradable(profile: Profile, uid: string): boolean
	local c = profile.creatures[uid]
	return c ~= nil and not c.locked and not profile.away[uid] and not Profiles.slotOf(profile, uid)
end

local function push(session: Session)
	for _, side in session.sides do
		local mine, other = sidesOf(session, side.player)
		-- The public view: it hides what the owner does not know yet either (a baby's mutation).
		local public, theirs = Replicator.value(other.player, "creatures") or {}, {}
		for _, uid in other.uids do
			table.insert(theirs, public[uid])
		end
		Replicator.trade(side.player, {
			with = { id = other.player.UserId, name = other.player.DisplayName },
			mine = mine.uids,
			theirs = theirs,
			myReady = mine.ready,
			theirReady = other.ready,
			locksAt = session.locksAt,
		})
	end
end

-- From the accept on nobody can feed, evolve or move what the other side agreed to.
local function freeze(session: Session, on: boolean?)
	for _, side in session.sides do
		for _, uid in side.uids do
			TradeJournal.frozen[uid] = on :: any
		end
	end
end

local function stopCountdown(session: Session)
	if session.countdown then
		task.cancel(session.countdown)
		freeze(session, nil)
	end
	session.countdown, session.locksAt = nil, nil
end

local function close(session: Session, kind: string, key: string)
	for _, side in session.sides do
		if sessions[side.player] == session then -- already gone when the player left mid-commit
			sessions[side.player] = nil
			Replicator.trade(side.player, nil)
			Replicator.notify(side.player, kind, key)
		end
	end
end

-- nil when the swap is legal right now, otherwise the reason.
local function problem(session: Session): string?
	for _, side in session.sides do
		local mine, other = sidesOf(session, side.player)
		local profile, otherProfile = Profiles.get(side.player), Profiles.get(other.player)
		if not profile or not otherProfile then
			return "err_not_found"
		end
		for _, uid in mine.uids do
			if not tradable(profile, uid) or otherProfile.creatures[uid] then
				return "err_trade_changed"
			end
		end
		if #other.uids > #mine.uids and Profiles.denCount(profile) - #mine.uids + #other.uids > Profiles.denCapacity(profile) then
			return "err_trade_den"
		end
	end
	return nil
end

local function live(side: Side): Profile?
	return if sessions[side.player] then Profiles.get(side.player) else nil
end

-- Runs fn for both sides at once, true when both returned true. Yields.
local function both(session: Session, fn: (Player) -> boolean): boolean
	local done, good = 0, true
	for _, side in session.sides do
		task.spawn(function()
			local ok, result = pcall(fn, side.player)
			good = good and ok and result
			done += 1
		end)
	end
	while done < #session.sides do
		task.wait()
	end
	return good
end

-- Step 2 of the journal. Keeps asking while the DataStore is unclear; nil when both players are gone,
-- because then their next load settles the trade.
local function decide(session: Session, id: string, record: TradeJournal.Record): TradeJournal.Record?
	local wait = 1
	while true do
		local outcome = TradeJournal.decide(id, record)
		if outcome or not (live(session.sides[1]) or live(session.sides[2])) then
			return outcome
		end
		task.wait(wait)
		wait = math.min(wait * 2, 15)
	end
end

-- Yields. Returns the error key, or nil when the trade went through.
local function journaled(session: Session): string?
	local a, b = session.sides[1], session.sides[2]
	local pa, pb = live(a), live(b)
	local err = problem(session)
	if err or not pa or not pb then
		return err or "err_not_found"
	end
	local id = Profiles.newUid()
	local function gives(profile: Profile, side: Side): { any }
		local out = {}
		for _, uid in side.uids do
			table.insert(out, profile.creatures[uid])
		end
		return out
	end
	local record: TradeJournal.Record = { a = a.player.UserId, b = b.player.UserId, aGives = gives(pa, a), bGives = gives(pb, b) }
	table.insert(pa.pending, id)
	table.insert(pb.pending, id)
	local outcome: TradeJournal.Record? = record
	if not (Profiles.inMemory(a.player) or Profiles.inMemory(b.player)) then
		local marked = both(session, Profiles.save)
		-- Nothing is committed yet: a pending id without a record means "cancelled".
		if not marked or not live(a) or not live(b) then
			err = "err_trade_failed"
		else
			err = problem(session)
		end
		outcome = if err then TradeJournal.CANCELLED else decide(session, id, record)
	end
	if not outcome then
		return "err_trade_failed"
	end
	for _, side in session.sides do -- whoever left settles on their next load
		local profile = live(side)
		if profile then
			TradeJournal.settle(profile, side.player.UserId, id, outcome)
			Replicator.touch(side.player, "creatures")
		end
	end
	if outcome.cancelled then
		return err or "err_trade_failed"
	end
	task.spawn(function()
		local stored = both(session, Profiles.save)
		if stored then
			TradeJournal.forget(id)
		end
		print(`[Trade] {id}: {record.a} gave {table.concat(a.uids, ",")} | {record.b} gave {table.concat(b.uids, ",")} | stored={stored}`)
	end)
	return nil
end

local function commit(session: Session)
	session.countdown, session.committing = nil, true
	local ran, err = pcall(journaled, session)
	freeze(session, nil)
	if not ran then
		warn(`[Trade] {err}`)
		err = "err_trade_failed"
	end
	if not err then
		for _, side in session.sides do
			if live(side) then
				QuestsService.bump(side.player, "trades")
			end
		end
	end
	close(session, if err then "bad" else "good", err or "toast_trade_done")
end

-- Reasons why `player` cannot start a trade; the caller decides whose problem it is.
local function unable(player: Player, other: boolean): string?
	local profile = Profiles.get(player)
	if not profile then
		return "err_not_found"
	elseif sessions[player] then
		return if other then "err_trade_busy" else "err_busy"
	elseif profile.stats.playtime < Balance.TRADE_MIN_PLAYTIME then
		return if other then "err_trade_new_other" else "err_trade_new"
	elseif profile.settings.trades ~= "on" then
		return if other then "err_trades_off_other" else "err_trades_off"
	end
	return nil
end

local function open(a: Player, b: Player)
	local session: Session = { sides = { { player = a, uids = {}, ready = false }, { player = b, uids = {}, ready = false } } }
	for _, player in { a, b } do
		sessions[player] = session
		requests[player] = nil
	end
	push(session)
end

local function pending(target: Player, from: Player): boolean
	local at = requests[target] and requests[target][from]
	return at ~= nil and at > os.clock()
end

function actions.TradeRequest(player: Player, _: Profile, target: Player): (boolean, any)
	if target == player then
		return false, "err_self"
	end
	local err = unable(player, false) or unable(target, true)
	if err then
		return false, err
	elseif math.abs(requests[target] and requests[target][player] or 0) > os.clock() then
		return false, "err_trade_pending"
	elseif pending(player, target) then -- both asked: no need for another click
		open(player, target)
		return true, { opened = true }
	end
	requests[target] = requests[target] or {}
	requests[target][player] = os.clock() + REQUEST_SECONDS
	Replicator.notify(target, "info", "toast_trade_request", { name = player.DisplayName, userId = player.UserId, seconds = REQUEST_SECONDS })
	return true, { opened = false }
end

function actions.TradeRespond(player: Player, _: Profile, from: Player, accept: boolean): (boolean, any)
	if not pending(player, from) then
		return false, "err_expired"
	end
	requests[player][from] = if accept then nil else -requests[player][from]
	if not accept then
		Replicator.notify(from, "info", "toast_trade_declined", { name = player.DisplayName })
		return true, nil
	end
	local err = unable(player, false) or unable(from, true)
	if err then
		return false, err
	end
	open(from, player)
	return true, nil
end

function actions.TradeOffer(player: Player, profile: Profile, uid: string, add: boolean): (boolean, any)
	local session = sessions[player]
	if not session then
		return false, "err_not_found"
	elseif session.committing then
		return false, "err_busy"
	end
	local mine = sidesOf(session, player)
	local at = table.find(mine.uids, uid)
	if add then
		if at then
			return false, "err_bad_request"
		elseif #mine.uids >= Balance.TRADE_MAX then
			return false, "err_trade_max"
		elseif not tradable(profile, uid) then
			return false, "err_trade_item"
		end
	elseif not at then
		return false, "err_not_found"
	end
	stopCountdown(session) -- before the list changes, or the removed one stays frozen
	if at then
		table.remove(mine.uids, at)
	else
		table.insert(mine.uids, uid)
	end
	session.sides[1].ready, session.sides[2].ready = false, false
	push(session)
	return true, nil
end

function actions.TradeReady(player: Player, _: Profile, ready: boolean): (boolean, any)
	local session = sessions[player]
	if not session then
		return false, "err_not_found"
	elseif session.committing then
		return false, "err_busy"
	end
	local mine, other = sidesOf(session, player)
	if ready == mine.ready then
		return true, nil
	elseif ready then
		if #mine.uids + #other.uids == 0 then
			return false, "err_trade_empty"
		end
		local err = problem(session)
		if err then
			return false, err
		end
	end
	mine.ready = ready
	stopCountdown(session)
	if mine.ready and other.ready then
		session.locksAt = workspace:GetServerTimeNow() + Balance.TRADE_COUNTDOWN
		session.countdown = task.delay(Balance.TRADE_COUNTDOWN, commit, session)
		freeze(session, true)
	end
	push(session)
	return true, nil
end

local function cancel(player: Player): boolean
	local session = sessions[player]
	if session then
		stopCountdown(session)
		close(session, "info", "toast_trade_cancelled")
	end
	return session ~= nil
end

function actions.TradeCancel(player: Player): (boolean, any)
	if sessions[player] and sessions[player].committing then
		return false, "err_busy"
	end
	if cancel(player) then
		return true, nil
	end
	return false, "err_not_found"
end

function TradeService.onLeave(player: Player)
	if sessions[player] and sessions[player].committing then
		sessions[player] = nil -- the commit goes on without them
	else
		cancel(player)
	end
	requests[player] = nil
	for _, from in requests do
		from[player] = nil
	end
end

return TradeService
