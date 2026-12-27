-- A minimal world that follows docs/CONTRACTS.md, for the specs of the gameplay services.
local H = require("./harness")
local V3, CF = H.roblox.Vector3, H.roblox.CFrame

local new = H.env.Instance.new
local function part(name, parent, at, attributes, tag)
	local p = new("Part")
	p.Name, p.Anchored, p.CFrame = name, true, if typeof(at) == "CFrame" then at else CF.new(at)
	for k, v in attributes or {} do p:SetAttribute(k, v) end
	if tag then p:AddTag(tag) end
	p.Parent = parent
	return p
end
local function group(class, name, parent)
	local g = new(class)
	g.Name = name
	g.Parent = parent
	return g
end
-- Returns the helpers, for the specs that need more things in the map.
local function buildWorld()
	local World = H.require(H.game:GetService("ReplicatedStorage").Shared.Config.World)
	local assets = H.game:GetService("ServerStorage").Assets
	local t = group("Model", "IslandTemplate", assets)
	t.PrimaryPart = part("Origin", t, V3.new(0, 0, 0))
	local folders = {}
	for _, name in { "Slots", "Nests", "Decor", "Lands", "Fences", "Alarms" } do folders[name] = group("Folder", name, t) end
	for i = 1, 24 do
		local at = V3.new((i - 12.5) * 6, 2, 10)
		part("Slot" .. i, folders.Slots, at)
		part("Pad", group("Model", "Nest" .. i, folders.Nests), at)
	end
	for name, n in { Lands = 4, Fences = 3, Alarms = 3 } do
		for i = 1, n do part("Piece", group("Model", string.sub(name, 1, -2) .. i, folders[name]), V3.new(i * 5, 0, 60)) end
	end
	for i = 1, 6 do part("Decor" .. i, folders.Decor, V3.new(i * 4, 0, 30)) end
	for name, at in { TreeSpot = V3.new(0, 0, 35), Gate = V3.new(0, 4, -44), CollectPad = V3.new(-20, 0, -20), SpawnPad = V3.new(0, 1, -10), Shield = V3.new(0, 0, 0) } do
		part(name, t, at)
	end
	group("TextLabel", "Label", group("SurfaceGui", "Gui", part("NameSign", t, V3.new(0, 10, -40))))
	for i = 1, 5 do
		local tree = group("Model", "WorldTree" .. i, assets)
		tree.PrimaryPart = part("Trunk", tree, V3.new(0, 0, 0))
		tree:SetAttribute("Tier", i)
	end
	part("Base", group("Model", "decor_lantern", group("Folder", "Decor", assets)), V3.new(0, 0, 0))

	local map = group("Folder", "Map", H.game:GetService("Workspace"))
	local function drops(center, zs, n)
		for _, z in zs do
			for i = 1, n do group("Attachment", "Spot", part("DropSpots", map, center + V3.new(-60 + i * 6, 0, z))):AddTag("DropSpot") end
		end
	end
	drops(V3.new(0, 0, 0), { 0 }, 20)
	drops(World.Biomes.secret.center, { 20 }, 10)
	for _, id in { "forest", "desert", "frost" } do
		drops(World.Biomes[id].center, { 110, 0, -90 }, 8)
		part("Rune", map, World.Biomes[id].center + V3.new(0, 0, 100), { RuneId = id }, "Rune")
		part("Return", map, World.Biomes[id].center + V3.new(0, 6, 40), { To = "lobby" }, "Portal")
	end
	part("Boss", map, World.Biomes.arena.center, nil, "BossSpot")
	for zone, center in { lobby = V3.new(0, 3, 0), forest = World.Biomes.forest.center + V3.new(0, 0, 115), arena = World.Biomes.arena.center } do
		for i = 1, 24 do
			part("Spot", map, center + V3.new(math.cos(i / 12 * math.pi) * 50, 3, math.sin(i / 12 * math.pi) * 50), { Zone = zone }, "EventSpot")
		end
	end
	return map, part, group
end
return buildWorld
