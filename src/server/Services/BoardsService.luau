--!strict
-- Global leaderboards on OrderedDataStores. Requests are served from a cache, never from the store.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Economy = require(game:GetService("ReplicatedStorage").Shared.Logic.Economy)
local Profiles = require(script.Parent.Parent.Profiles)

type Profile = Profiles.Profile
type Row = { name: string, value: number }
-- board -> score of a player
local BOARDS: { [string]: (Profile) -> number } = {
	coins = function(profile)
		return profile.stats.lifetimeCoins
	end,
	plot = function(profile) -- value of everything on the pedestals
		local sum = 0
		for _, uid in profile.slots do
			sum += Economy.value(profile.creatures[uid])
		end
		return sum
	end,
	best = function(profile) -- value of the best object owned
		local best = 0
		for _, o in profile.creatures do
			best = math.max(best, Economy.value(o))
		end
		return best
	end,
	defended = function(profile)
		return profile.stats.defended
	end,
}
local TOP, READ_EVERY, WRITE_EVERY = 20, 75, 120

local BoardsService = { actions = {} }
local cache: { [string]: { Row } } = { coins = {}, plot = {}, best = {}, defended = {} }
local names: { [number]: string } = {}
local written: { [Player]: { [string]: number } } = {}

local function call(board: string, fn: (OrderedDataStore) -> any): any
	local ok, result = pcall(function()
		return fn(DataStoreService:GetOrderedDataStore("Board_" .. board))
	end)
	if not ok then
		warn(`[Boards] {board}: {result}`)
		return nil
	end
	return result
end

local function write(player: Player, profile: Profile)
	local last = written[player] or {}
	written[player] = last
	for board, score in BOARDS do
		local value = math.floor(score(profile))
		if value > 0 and value ~= last[board] then
			last[board] = value
			call(board, function(store)
				return store:SetAsync(tostring(player.UserId), value)
			end)
		end
	end
end

local function nameOf(userId: number): string
	local player = Players:GetPlayerByUserId(userId)
	if player then
		names[userId] = player.DisplayName
	elseif not names[userId] then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		if not ok then
			return "?"
		end
		names[userId] = name
	end
	return names[userId]
end

local function read(board: string)
	local page = call(board, function(store)
		return store:GetSortedAsync(false, TOP):GetCurrentPage()
	end)
	if page then
		local rows = {}
		for _, entry in page do
			table.insert(rows, { name = nameOf(tonumber(entry.key) or 0), value = entry.value })
		end
		cache[board] = rows
	end
end

function BoardsService.actions.GetBoards(_: Player, _: Profile): (boolean, any)
	return true, cache
end

function BoardsService.onLeave(player: Player, profile: Profile)
	task.spawn(function() -- the final profile save must not wait for the boards
		write(player, profile)
		written[player] = nil
	end)
end

function BoardsService.start()
	task.spawn(function()
		while true do
			for board in BOARDS do
				read(board)
			end
			task.wait(READ_EVERY)
		end
	end)
	while true do
		task.wait(WRITE_EVERY)
		for _, player in Players:GetPlayers() do
			local profile = Profiles.get(player)
			if profile then
				write(player, profile)
			end
		end
	end
end

return BoardsService
