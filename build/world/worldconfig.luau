-- The numbers of src/shared/Config/World.luau, read by running that very file with Lune's datatypes.
local fs, luau, roblox = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local World = luau.load(fs.readFile("src/shared/Config/World.luau"), { debugName = "Config/World", environment = { Vector3 = roblox.Vector3, CFrame = roblox.CFrame } })()
local out = { ISLANDS = World.ISLANDS, LOBBY_SPAWN = World.LOBBY_SPAWN, islandCFrame = World.islandCFrame, AREA_Z = World.AREA_Z, Biomes = {} }
for id, b in World.Biomes do out.Biomes[id] = b.center end
return out
