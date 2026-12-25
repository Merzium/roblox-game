--!strict
-- Owns player data: load with a session lock, save, and the only doors for coins, gems, items and seeds.
-- Record in the DataStore: { data = Profile, lock = { jobId, time }? }
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Config.Balance)
local Items = require(Shared.Config.Items)
local Products = require(Shared.Config.Products)
local Species = require(Shared.Config.Species)
local Economy = require(Shared.Logic.Economy)
local Locale = require(Shared.Locale)
local Replicator = require(script.Parent.Replicator)
local Schema = require(script.Parent.ProfileSchema)
local TradeJournal = require(script.Parent.TradeJournal)

export type Profile = Schema.Profile
type Session = { profile: Profile, player: Player, memory: boolean, saving: boolean, ticked: number }

local STORE = "Profiles_v1"
local LOCK_STALE = 300 -- autosave refreshes the lock well before this
local LOCK_TRIES, LOCK_WAIT = 8, 5 -- a normal server hop frees the lock within seconds
local TRIES = 5
local PLAYTIME_TICK = 5

local Profiles = {
	SEED_CAP = 50,
	-- Called with (player, currency, delta, source, balance) after every coin or gem movement.
	onEconomy = {} :: { (Player, string, number, string, number) -> () },
}

local sessions: { [Player]: Session } = {}
local busy: { [number]: boolean } = {} -- userIds with a load or a final save still running
local store: any = nil

local function keyOf(userId: number): string
	return "p_" .. userId
end

local function update(key: string, transform: (any) -> any): (boolean, any)
	return pcall(function()
		store = store or DataStoreService:GetDataStore(STORE)
		return store:UpdateAsync(key, transform)
	end)
end

local function kick(player: Player, key: string)
	Locale.setLanguage(player.LocaleId)
	player:Kick(Locale.t(key))
end

---------------------------------------------------------------- load / save
-- Returns status ("ok" | "locked" | "newer" | "failed") and the stored data.
local function acquire(userId: number): (string, any)
	local failures, locked = 0, 0
	while true do
		local status, data = "ok", nil
		local ok, err = update(keyOf(userId), function(old)
			-- UpdateAsync may run this more than once: reset the outcome each time.
			status, data = "ok", if old then old.data else nil
			local lock = old and old.lock
			if lock and lock.jobId ~= game.JobId and os.time() - (tonumber(lock.time) or 0) < LOCK_STALE then
				status = "locked"
				return nil
			elseif data and (tonumber(data.version) or 0) > Schema.VERSION then
				status = "newer"
				return nil
			end
			return { data = data, lock = { jobId = game.JobId, time = os.time() } }
		end)
		if not ok then
			failures += 1
			if failures >= (if RunService:IsStudio() then 1 else TRIES) then
				warn(`[Profiles] load {userId}: {err}`)
				return "failed", nil
			end
			task.wait(2 ^ (failures - 1))
		elseif status == "locked" and locked < LOCK_TRIES then
			locked += 1
			task.wait(LOCK_WAIT)
		else
			return status, data
		end
	end
end

local function tickPlaytime(session: Session)
	local now = os.clock()
	session.profile.stats.playtime += now - session.ticked
	session.ticked = now
end

local function write(session: Session, release: boolean): boolean
	if session.memory then
		return true
	end
	while session.saving do -- keeps two writes of one player in order
		task.wait()
	end
	session.saving = true
	local saved, lost = false, false
	for try = 1, TRIES do
		local ok, err = update(keyOf(session.player.UserId), function(old)
			lost = not (old and old.lock and old.lock.jobId == game.JobId)
			if lost then
				return nil -- another server took over: its data is newer than ours
			end
			tickPlaytime(session)
			local data = table.clone(session.profile) :: any
			data.passes = nil
			return { data = data, lock = if release then nil else { jobId = game.JobId, time = os.time() } }
		end)
		saved = ok and not lost
		if ok then
			break
		end
		warn(`[Profiles] save {session.player.UserId} try {try}: {err}`)
		if try < TRIES then
			task.wait(2 ^ (try - 1))
		end
	end
	session.saving = false
	if lost and sessions[session.player] == session then
		sessions[session.player] = nil
		kick(session.player, "kick_locked")
	end
	return saved
end

-- The last write of a session. A rejoin on this server waits for it.
local function writeFinal(session: Session)
	local userId = session.player.UserId
	busy[userId] = true
	write(session, true)
	busy[userId] = nil
end

-- Yields. nil means the player was kicked or left, and nothing will ever be saved for this session.
-- One load per user at a time: a late one of a player who left would free the lock of their next session.
function Profiles.load(player: Player, isHere: () -> boolean): Profile?
	local userId = player.UserId
	while busy[userId] do
		task.wait(0.1)
	end
	busy[userId] = true
	local status, data = acquire(userId)
	local memory = status == "failed" and RunService:IsStudio()
	if memory then
		warn("[Profiles] Studio without DataStore access: progress is kept in memory only")
	elseif status ~= "ok" then
		busy[userId] = nil
		kick(player, "kick_" .. status)
		return nil
	end
	local profile = if data then Schema.sanitize(data) else Schema.new()
	local session = { profile = profile, player = player, memory = memory, saving = false, ticked = os.clock() }
	local settled = TradeJournal.settleAll(profile, userId)
	if not settled or not isHere() then -- unreadable trade, or left while loading: give the lock back
		if isHere() then
			kick(player, "kick_failed")
		end
		writeFinal(session)
		return nil
	end
	busy[userId] = nil
	sessions[player] = session
	return profile
end

function Profiles.get(player: Player): Profile?
	local session = sessions[player]
	return if session then session.profile else nil
end

-- True in Studio without DataStore access: nothing is stored, so nothing can be journaled.
function Profiles.inMemory(player: Player): boolean
	local session = sessions[player]
	return session ~= nil and session.memory
end

-- true only when the data is safely stored.
function Profiles.save(player: Player): boolean
	local session = sessions[player]
	if not session then
		return false
	end
	session.profile.lastSeen = os.time()
	return write(session, false)
end

-- Final save. From here on Profiles.get returns nil, so late requests cannot touch stale data.
function Profiles.release(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	session.profile.lastSeen = os.time() -- not in writeFinal: a load that was given up has not paid the offline time
	writeFinal(session)
end

function Profiles.isBusy(): boolean
	return next(busy) ~= nil
end

function Profiles.start()
	task.spawn(function()
		while true do
			task.wait(PLAYTIME_TICK)
			for _, session in sessions do
				tickPlaytime(session)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Balance.SAVE_INTERVAL)
			for player in table.clone(sessions) do
				task.spawn(Profiles.save, player)
			end
		end
	end)
end

---------------------------------------------------------------- money and things
local function valid(n: any): boolean
	return type(n) == "number" and n == n and n > 0 and n < math.huge
end

local function moved(player: Player, profile: Profile, currency: string, delta: number, source: string)
	Replicator.touch(player, currency)
	for _, fn in Profiles.onEconomy do
		task.spawn(fn, player, currency, delta, source, (profile :: any)[currency])
	end
end

-- currency: "coins" (default) or "gems"
function Profiles.earn(player: Player, amount: number, source: string, currency: ("coins" | "gems")?): boolean
	local profile, key = Profiles.get(player), currency or "coins"
	if not profile or not valid(amount) then
		return false
	end
	local wallet = profile :: any
	wallet[key] = math.min(Schema.MAX_COINS, wallet[key] + amount)
	if key == "coins" then
		profile.stats.lifetimeCoins = math.min(Schema.MAX_COINS, profile.stats.lifetimeCoins + amount)
	end
	moved(player, profile, key, amount, source)
	return true
end

function Profiles.spend(player: Player, amount: number, sink: string, currency: ("coins" | "gems")?): boolean
	local profile, key = Profiles.get(player), currency or "coins"
	if not profile or not (amount == 0 or valid(amount)) then
		return false
	end
	local wallet, cost = profile :: any, math.floor(amount)
	if wallet[key] < cost then
		return false
	end
	if cost > 0 then
		wallet[key] -= cost
		moved(player, profile, key, -cost, sink)
	end
	return true
end

function Profiles.capacity(profile: Profile): number
	return Economy.upgradeValue("backpack", profile.upgrades.backpack)
end

-- Returns how many fitted. `ignoreCapacity` is for things already paid for.
function Profiles.addItem(player: Player, id: string, n: number, ignoreCapacity: boolean?): number
	local profile = Profiles.get(player)
	if not profile or not Items.byId[id] or not valid(n) then
		return 0
	end
	local room = if ignoreCapacity then n else Profiles.capacity(profile) - Economy.itemCount(profile.items)
	local added = math.floor(math.clamp(n, 0, math.max(room, 0)))
	if added > 0 then
		profile.items[id] = (profile.items[id] or 0) + added
		Replicator.touch(player, "items")
	end
	return added
end

-- Bought items go first when used, and cannot be sold: Robux must not turn into coins and then into random eggs' mutations.
function Profiles.takeItem(player: Player, id: string, n: number, selling: boolean?): boolean
	local profile = Profiles.get(player)
	if not profile or not valid(n) or n % 1 ~= 0 then
		return false
	end
	local gifted = profile.gifted[id] or 0
	if (profile.items[id] or 0) - (if selling then gifted else 0) < n then
		return false
	elseif gifted > 0 and not selling then
		profile.gifted[id] = if gifted > n then gifted - n else nil
		Replicator.touch(player, "gifted")
	end
	local left = profile.items[id] - n
	profile.items[id] = if left > 0 then left else nil
	Replicator.touch(player, "items")
	return true
end

function Profiles.newUid(): string
	return HttpService:GenerateGUID(false)
end

function Profiles.seedCount(profile: Profile): number
	local n = 0
	for _ in profile.seeds do
		n += 1
	end
	return n
end

-- Crafted eggs have flat stats; pass `stats` and wild = true for found ones. nil when the bag is full.
function Profiles.addSeed(player: Player, species: string, stats: any, wild: boolean?): string?
	local profile = Profiles.get(player)
	if not profile or not Species.byId[species] or Profiles.seedCount(profile) >= Profiles.SEED_CAP then
		return nil
	end
	local uid, base = Profiles.newUid(), Balance.STAT_BASE
	profile.seeds[uid] = { uid = uid, species = species, stats = stats or { vigor = base, heart = base, guile = base }, wild = wild == true }
	Replicator.touch(player, "seeds")
	return uid
end

---------------------------------------------------------------- den
function Profiles.slotOf(profile: Profile, uid: string): string?
	for slot, u in profile.slots do
		if u == uid then
			return slot
		end
	end
	return nil
end

function Profiles.denCount(profile: Profile): number
	local n = 0
	for _ in profile.creatures do
		n += 1
	end
	for _ in profile.slots do
		n -= 1
	end
	return n
end

function Profiles.denCapacity(profile: Profile): number
	return Economy.upgradeValue("den", profile.upgrades.den)
		+ (if profile.passes.vip then Products.VIP_DEN else 0)
		+ (if profile.passes.den then Products.DEN_PASS else 0)
end

return Profiles
