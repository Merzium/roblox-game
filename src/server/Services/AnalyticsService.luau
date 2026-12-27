--!strict
-- Balance metrics for the Creator Dashboard: onboarding funnel, coin economy, key custom events.
-- Listens to the other systems; a failing or throttled log call never reaches gameplay.
local Players = game:GetService("Players")
local RobloxAnalytics = game:GetService("AnalyticsService")

local Profiles = require(script.Parent.Parent.Profiles)
local Replicator = require(script.Parent.Parent.Replicator)
local QuestsService = require(script.Parent.QuestsService)

type Profile = Profiles.Profile
type Flow = { currency: string, delta: number, source: string, balance: number }

local FLUSH_EVERY = 60
local FUNNEL = { "picked", "placed", "collected", "leveled", "powers", "chests", "tamed", "expanded", "stolen", "rebirths" } -- step 1 = joined
local STEAL_STATS = { stealAttempts = true, stolen = true, snatched = true, defended = true }

local AnalyticsService = {}
local flows: { [Player]: { [string]: Flow } } = {}
local joinedAt: { [Player]: number } = {}
local biomesSeen: { [Player]: { [string]: boolean } } = {}

local function log(method: string, ...: any)
	local ok, err = pcall((RobloxAnalytics :: any)[method], RobloxAnalytics, ...)
	if not ok then
		warn(`[Analytics] {method}: {err}`)
	end
end

function AnalyticsService.custom(player: Player, event: string, value: number?)
	log("LogCustomEvent", player, event, value or 1)
end

local function flush(player: Player)
	local mine = flows[player]
	flows[player] = nil
	for _, flow in mine or {} do
		local kind = if flow.delta > 0 then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink
		log("LogEconomyEvent", player, kind, flow.currency, math.abs(flow.delta), flow.balance, flow.source)
	end
end

function AnalyticsService.init()
	table.insert(Profiles.onEconomy, function(player, currency, delta, source, balance)
		local mine = flows[player] or {}
		flows[player] = mine
		local key = `{currency}/{source}/{delta > 0}`
		local flow = mine[key] or { currency = currency, delta = 0, source = source, balance = 0 }
		mine[key] = flow
		flow.delta += delta
		flow.balance = balance
	end)
	table.insert(QuestsService.onBump, function(player, stat, before)
		local step = table.find(FUNNEL, stat)
		local profile = Profiles.get(player)
		if step and before == 0 and profile then
			log("LogOnboardingFunnelStepEvent", player, step + 1, "first_" .. stat)
			AnalyticsService.custom(player, "seconds_to_first_" .. stat, math.floor(profile.stats.playtime))
		end
		if STEAL_STATS[stat] then
			AnalyticsService.custom(player, stat)
		end
	end)
	Replicator.observe("biomes", function(player, profile)
		local seen = biomesSeen[player]
		biomesSeen[player] = table.clone(profile.biomes)
		for id in if seen then profile.biomes else {} do
			if not seen[id] then
				AnalyticsService.custom(player, "biome_" .. id, math.floor(profile.stats.playtime))
			end
		end
	end)
end

function AnalyticsService.onLoad(player: Player, profile: Profile)
	joinedAt[player] = os.clock()
	if profile.lastSeen == 0 then
		log("LogOnboardingFunnelStepEvent", player, 1, "joined")
	end
end

function AnalyticsService.onLeave(player: Player)
	flush(player)
	AnalyticsService.custom(player, "session_seconds", math.floor(os.clock() - (joinedAt[player] or os.clock())))
	joinedAt[player], biomesSeen[player] = nil, nil
end

function AnalyticsService.start()
	while true do
		task.wait(FLUSH_EVERY)
		for _, player in Players:GetPlayers() do
			flush(player)
		end
	end
end

return AnalyticsService
