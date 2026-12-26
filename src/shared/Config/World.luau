--!strict
-- Shared geometry contract between the world builder (build/) and the game code.
local ISLANDS = 8
local RADIUS = 330

export type Area = { id: string, biome: string, after: string?, cost: number }

local World = {
	ISLANDS = ISLANDS,
	ISLAND_RADIUS = RADIUS,
	PLOT_RADIUS = 118, -- on the own plot nobody can snatch what you carry, and it can be put down
	PLOT_BACK = 25,
	LOBBY_SPAWN = Vector3.new(0, 4, 60),
	-- Land centers, ground top at the given Y.
	Biomes = {
		forest = { center = Vector3.new(0, 0, -1100), cost = 0, discoveries = 0 },
		desert = { center = Vector3.new(1100, 0, 0), cost = 50000, discoveries = 6 },
		frost = { center = Vector3.new(-1100, 0, 0), cost = 10000000, discoveries = 10 },
		arena = { center = Vector3.new(0, 60, 1100), cost = 0, discoveries = 0 },
		secret = { center = Vector3.new(900, 180, -1000), cost = 0, discoveries = 0, rebirths = 1 },
	} :: { [string]: { center: Vector3, cost: number, discoveries: number, rebirths: number? } },
	BiomeOrder = { "forest", "desert", "frost", "arena", "secret" },
	-- The three biomes run from their portal (+Z) to the back in three areas, closed by a wall across the land at these Z.
	AREA_Z = { 62, -32 },
	-- The first area of a biome is the biome itself: it opens with it.
	Areas = {
		{ id = "forest", biome = "forest", cost = 0 },
		{ id = "forest2", biome = "forest", after = "forest", cost = 500 },
		{ id = "forest3", biome = "forest", after = "forest2", cost = 6000 },
		{ id = "desert", biome = "desert", cost = 0 },
		{ id = "desert2", biome = "desert", after = "desert", cost = 300000 },
		{ id = "desert3", biome = "desert", after = "desert2", cost = 1500000 },
		{ id = "frost", biome = "frost", cost = 0 },
		{ id = "frost2", biome = "frost", after = "frost", cost = 25000000 },
		{ id = "frost3", biome = "frost", after = "frost2", cost = 80000000 },
	} :: { Area },
	areaById = {} :: { [string]: Area },
}
for _, area in World.Areas do
	World.areaById[area.id] = area
end

-- Land a point belongs to: a biome, or "lobby" for everything around the plaza.
function World.zoneAt(position: Vector3): string
	for id, biome in World.Biomes do
		if ((biome.center - position) * Vector3.new(1, 0, 1)).Magnitude < RADIUS then
			return id
		end
	end
	return "lobby"
end

-- Area of a point inside a biome; the biome itself when it has no areas.
function World.areaAt(biome: string, position: Vector3): string
	if not World.areaById[biome] then
		return biome
	end
	local z = position.Z - World.Biomes[biome].center.Z
	return if z > World.AREA_Z[1] then biome elseif z > World.AREA_Z[2] then biome .. "2" else biome .. "3"
end

-- Is a point on (or right by) the plot of this pivot? The centre is a little behind the pivot: the lands grow to the back.
function World.onPlot(pivot: CFrame, position: Vector3, scale: number?): boolean
	local centre = pivot * Vector3.new(0, 0, World.PLOT_BACK)
	return ((centre - position) * Vector3.new(1, 0, 1)).Magnitude < World.PLOT_RADIUS * (scale or 1)
end

-- Island i sits on a ring around the lobby and faces it (-Z of the CFrame looks at the lobby).
function World.islandCFrame(i: number): CFrame
	local a = (i - 0.5) / ISLANDS * math.pi * 2
	local pos = Vector3.new(math.sin(a) * RADIUS, 0, math.cos(a) * RADIUS)
	return CFrame.lookAt(pos, Vector3.new(0, 0, 0))
end

return World
