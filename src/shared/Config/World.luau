--!strict
-- Shared geometry contract between the world builder (build/) and the game code.
local ISLANDS = 8
local RADIUS = 330

local World = {
	ISLANDS = ISLANDS,
	ISLAND_RADIUS = RADIUS,
	LOBBY_SPAWN = Vector3.new(0, 4, 60),
	-- Land centers, ground top at the given Y.
	Biomes = {
		forest = { center = Vector3.new(0, 0, -1100), cost = 0, discoveries = 0 },
		desert = { center = Vector3.new(1100, 0, 0), cost = 6000, discoveries = 4 },
		frost = { center = Vector3.new(-1100, 0, 0), cost = 150000, discoveries = 9 },
		arena = { center = Vector3.new(0, 60, 1100), cost = 0, discoveries = 0 },
		secret = { center = Vector3.new(900, 180, -1000), cost = 0, discoveries = 0, runes = 3 },
	} :: { [string]: { center: Vector3, cost: number, discoveries: number, runes: number? } },
	BiomeOrder = { "forest", "desert", "frost", "arena", "secret" },
}

-- Island i sits on a ring around the lobby and faces it (-Z of the CFrame looks at the lobby).
function World.islandCFrame(i: number): CFrame
	local a = (i - 0.5) / ISLANDS * math.pi * 2
	local pos = Vector3.new(math.sin(a) * RADIUS, 0, math.cos(a) * RADIUS)
	return CFrame.lookAt(pos, Vector3.new(0, 0, 0))
end

return World
