-- Helper of render.mjs: prints the visible parts of an .rbxm / .rbxl as JSON.
local fs, process, roblox, serde, stdio = require("@lune/fs"), require("@lune/process"), require("@lune/roblox"), require("@lune/serde"), require("@lune/stdio")
local path, filter = process.args[1], process.args[2]
local roots = if string.find(path, "%.rbxl") then { roblox.deserializePlace(fs.readFile(path)) } else roblox.deserializeModel(fs.readFile(path))
if filter and filter ~= "" then
	local names = string.split(filter, ".")
	local cur
	for _, r in roots do if r.Name == names[1] then cur = r end end
	for i = 2, #names do cur = assert(cur, names[i - 1]):FindFirstChild(names[i]) end
	roots = { assert(cur, "filter path not found") }
end
local out = {}
local function add(p)
	if not p:IsA("BasePart") or p.Transparency >= 0.98 then return end
	local kind = "Block"
	if p.ClassName == "WedgePart" then kind = "Wedge"
	elseif p.ClassName == "CornerWedgePart" then kind = "Corner"
	elseif p.ClassName == "Part" then
		local s = p.Shape.Name
		kind = if s == "Wedge" then "Wedge" elseif s == "CornerWedge" then "Corner" else s
	end
	local mesh = p:FindFirstChildOfClass("SpecialMesh")
	local size = p.Size
	if mesh and mesh.MeshType.Name == "Sphere" then kind = "Block" end
	table.insert(out, { k = kind, s = { size.X, size.Y, size.Z }, c = { p.CFrame:GetComponents() }, rgb = { p.Color.R, p.Color.G, p.Color.B }, t = p.Transparency, n = p.Material == roblox.Enum.Material.Neon })
end
-- A map prop with a sculpted mesh (tag MeshProp) shows the mesh, not the Parts that stand in for it.
local function walk(i)
	add(i)
	local mesh = i:GetAttribute("Mesh")
	local sculpted = mesh and i:HasTag("MeshProp") and fs.isFile(`assets/meshes/{mesh}.json`)
	if sculpted then
		table.insert(out, { mesh = mesh, k = "Mesh", c = { i.PrimaryPart.CFrame:GetComponents() }, z = i:GetAttribute("MeshScale") or 1 })
	end
	for _, d in i:GetChildren() do
		if not (sculpted and d.Name == "Fallback") then walk(d) end
	end
end
for _, r in roots do walk(r) end
stdio.write(serde.encode("json", out))
