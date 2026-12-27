-- Builds every world asset: lune run build/world [zone ...]   (no arguments = everything, then validate)
local process, fs, roblox = require("@lune/process"), require("@lune/fs"), require("@lune/roblox")
local B = require("./lib/brick")
local Coplanar = require("./world/coplanar")
local only = process.args
local map = B.model(nil, "Map", "Folder")
local t0 = os.clock()
for _, zone in { "lobby", "forest", "desert", "frost", "arena", "secret", "sky" } do
	if #only == 0 or table.find(only, zone) then
		require("./world/" .. zone)(map)
	end
end
local assets = B.model(nil, "Assets", "Folder")
require("./world/islandtemplate")(assets)
require("./world/assets")(assets)
local function save(path, root) fs.writeFile(path, roblox.serializeModel({ root })) end

if #only > 0 then -- preview of some zones: no fixes, no checks
	save("out/world/assets.rbxm", assets)
	save("out/world/part.rbxm", map)
	print("out/world/part.rbxm", string.format("%.1fs", os.clock() - t0))
	return
end

for _, group in { map:GetChildren(), assets:GetChildren() } do
	for _, z in group do
		local first, left = Coplanar.fix(Coplanar.parts(z))
		print(string.format("%-15s %4d shared faces separated, %d left", z.Name, first - #left, #left))
		assert(#left == 0, z.Name .. " still has shared faces")
	end
end
local errors, info = require("./world/validate")(map, assets)
for _, line in info do print(line) end
for name in require("./lib/props").missing do print(name .. " is not sculpted yet: stand-in and box collider only") end
for k, line in errors do if k <= 40 then print("FAIL " .. line) end end
if #errors > 0 then
	save("out/world/part.rbxm", map)
	print(#errors .. " problems: assets not written, see out/world/part.rbxm")
	process.exit(1)
end
save("assets/Map.rbxm", map)
save("assets/ServerAssets.rbxm", assets)
save("assets/Lighting.rbxm", require("./world/lighting")())
print("ok", string.format("%.1fs", os.clock() - t0))
