--!strict
-- Server -> client. State goes out one top-level key at a time, coalesced at 10 Hz.
--   Replicator.touch(player, "coins")            after changing a key
--   Replicator.derive("income", fn)              supplies a key that is computed, not stored: fn(player, profile) -> value
--   Replicator.observe("upgrades", fn)           runs fn(player, profile) whenever that key goes out (and on the first snapshot)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

type Profile = any
local RATE = 0.1
local PRIVATE = { purchases = true, version = true, lastSeen = true, kudosLog = true, pending = true }
-- A change in the key on the left also changes the derived keys on the right.
local ALSO: { [string]: { string } } = { upgrades = { "income" }, creatures = { "income" }, slots = { "income" }, codex = { "income" } }

local Replicator = {}
local derived: { [string]: (Player, Profile) -> any } = {}
local observers: { [string]: { (Player, Profile) -> () } } = {}
local dirty: { [Player]: { [string]: boolean } } = {}
local profiles: { [Player]: Profile } = {}

local function remote(name: string): RemoteEvent
	return ((ReplicatedStorage :: any)[Net.FOLDER] :: any)[name]
end

local function send(player: Player, profile: Profile, key: string)
	remote("State"):FireClient(player, key, Replicator.value(player, key))
	for _, fn in observers[key] or {} do
		local ok, err = pcall(fn, player, profile)
		if not ok then
			warn(`[Replicator] observer of {key}: {err}`)
		end
	end
end

function Replicator.derive(key: string, fn: (Player, Profile) -> any)
	derived[key] = fn
end

function Replicator.observe(key: string, fn: (Player, Profile) -> ())
	observers[key] = observers[key] or {}
	table.insert(observers[key], fn)
end

-- Current public value of a key, derived or stored.
function Replicator.value(player: Player, key: string): any
	local profile = profiles[player]
	if not profile then
		return nil
	elseif not derived[key] then
		return profile[key]
	end
	local ok, value = pcall(derived[key], player, profile)
	if not ok then
		warn(`[Replicator] derive {key}: {value}`)
		return nil
	end
	return value
end

function Replicator.touch(player: Player, key: string)
	local set = dirty[player]
	if set then
		set[key] = true
		for _, other in ALSO[key] or {} do
			set[other] = true
		end
	end
end

-- Values can be read (Replicator.value) once attached; nothing is sent before the snapshot.
function Replicator.attach(player: Player, profile: Profile)
	profiles[player] = profile
end

function Replicator.snapshot(player: Player)
	local profile = profiles[player]
	dirty[player] = {}
	for key in profile do
		if not PRIVATE[key] and not derived[key] then
			send(player, profile, key)
		end
	end
	for key in derived do
		send(player, profile, key)
	end
end

function Replicator.detach(player: Player)
	profiles[player], dirty[player] = nil, nil
end

function Replicator.start()
	task.spawn(function()
		while true do
			task.wait(RATE)
			for player, keys in table.clone(dirty) do
				if next(keys) and dirty[player] then
					dirty[player] = {}
					for key in keys do
						send(player, profiles[player], key)
					end
				end
			end
		end
	end)
end

---------------------------------------------------------------- cues
-- kind: info | good | bad | alarm | rare. `key` is a Locale key.
function Replicator.notify(player: Player, kind: string, key: string, args: { [string]: any }?)
	remote("Notify"):FireClient(player, kind, key, args)
end

function Replicator.fx(player: Player, name: string, payload: { [string]: any }?)
	remote("Fx"):FireClient(player, name, payload or {})
end

function Replicator.fxAll(name: string, payload: { [string]: any }?)
	remote("Fx"):FireAllClients(name, payload or {})
end

function Replicator.notifyAll(kind: string, key: string, args: { [string]: any }?)
	for _, player in Players:GetPlayers() do
		Replicator.notify(player, kind, key, args)
	end
end

function Replicator.trade(player: Player, session: { [string]: any }?)
	remote("Trade"):FireClient(player, session)
end

-- nil state = no event. Pass `player` to bring one late joiner up to date.
function Replicator.eventState(state: { [string]: any }?, player: Player?)
	if player then
		remote("Event"):FireClient(player, state)
	else
		remote("Event"):FireAllClients(state)
	end
end

return Replicator
