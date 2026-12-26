-- Render-only composition: map + eight islands with trees (out/world/all.rbxm) and an asset line-up (out/world/lineup.rbxm).
local fs, roblox, process = require("@lune/fs"), require("@lune/roblox"), require("@lune/process")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local mapPath, assetPath = process.args[1] or "assets/Map.rbxm", process.args[2] or "assets/ServerAssets.rbxm"
local map = roblox.deserializeModel(fs.readFile(mapPath))[1]
local assets = roblox.deserializeModel(fs.readFile(assetPath))[1]
local function put(src, cf, parent, drop)
	local c = src:Clone()
	local inv = c.PrimaryPart.CFrame:Inverse()
	for _, d in c:GetDescendants() do if d:IsA("BasePart") then d.CFrame = cf * inv * d.CFrame end end
	if drop then for _, n in drop do local x = c:FindFirstChild(n) if x then x:Destroy() end end end
	c.Parent = parent
	return c
end
local islands = roblox.Instance.new("Folder")
islands.Name = "Islands"
islands.Parent = map
local decorIds = { "decor_lantern", "decor_fountain", "decor_mushring", "decor_crystal", "decor_statue", "decor_windmill", "decor_brazier", "decor_obelisk", "decor_portal" }
for i = 1, 8 do
	local a = (i - 0.5) / 8 * math.pi * 2
	local pos = Vector3.new(math.sin(a) * 330, 0, math.cos(a) * 330)
	local isl = put(assets.IslandTemplate, CFrame.lookAt(pos, Vector3.new(0, 0, 0)), islands, if i ~= 5 then { "Shield" } else nil)
	put(assets["WorldTree" .. (i - 1) % 5 + 1], isl.TreeSpot.CFrame, isl)
	if i % 2 == 1 then for k = 1, 6 do local id = decorIds[(k + i - 2) % #decorIds + 1] put(assets.Decor[id], isl.Decor["Decor" .. k].CFrame, isl) end end
	isl.Name = "Island" .. i
end
fs.writeFile("out/world/all.rbxm", roblox.serializeModel({ map }))
local line = roblox.Instance.new("Model")
line.Name = "Lineup"
for t = 1, 5 do put(assets["WorldTree" .. t], CFrame.new(({ -75, -55, -22, 24, 90 })[t], 0, 0), line) end
for k, id in decorIds do put(assets.Decor[id], CFrame.new(-80 + k * 16, 0, -45), line) end
fs.writeFile("out/world/lineup.rbxm", roblox.serializeModel({ line }))
