-- The sculpted models: every file in assets/meshes rebuilds with the EditableMesh API, stays inside the budgets and says the
-- same limbs as the game expects; and the game falls back to Parts where Roblox refuses meshes.
local H = require("./harness")
local fs, serde = require("@lune/fs"), require("@lune/serde")
local MAX_TOTAL, MAX_PIECES = 95000, 26

local names, total = {}, 0
for _, file in fs.readDir("assets/meshes") do
	table.insert(names, (string.gsub(file, "%.json$", "")))
end
table.sort(names)

local function library()
	H.boot({ meshes = true })
	return H.require(H.game:GetService("ReplicatedStorage").Shared.Visual.MeshLibrary)
end

H.test("every sculpted model rebuilds", function()
	local Library = library()
	local ready = {}
	Library.onReady(function(name) ready[name] = true end)
	for _, name in names do
		assert(Library.template(name) == nil, "not built yet")
	end
	H.step(60, 1 / 30)
	assert(Library.available, table.concat(H.warnings, "\n"))
	for _, name in names do
		local data = Library.data(name)
		local model = assert(Library.template(name), name .. " never finished")
		assert(ready[name], name)
		local triangles = 0
		for _, part in model:GetChildren() do
			if part.Name ~= "Root" then
				triangles += H.raw[part].mesh.count
				assert(model:GetAttribute("Pivot_" .. part:GetAttribute("Limb")), `{name}: limb {part:GetAttribute("Limb")} has no pivot`)
			end
		end
		H.eq(triangles, data.tris, name)
		assert(#data.pieces <= MAX_PIECES, `{name}: {#data.pieces} pieces`)
		total += triangles
	end
	print(`       {#names} models, {total} triangles`)
	assert(total <= MAX_TOTAL, `{total} triangles in all`)
end)

H.test("a copy keeps its place and grows", function()
	local Library = library()
	Library.template(names[1])
	H.step(3, 1 / 30)
	local data = Library.data(names[1])
	local copy = Library.place(names[1], H.roblox.CFrame.new(10, 0, 0), 2, workspace)
	local first = data.pieces[1]
	for _, part in copy:GetChildren() do
		if part.Name == first.name and math.abs(part.Size.X - first.size[1] * 2) < 0.01 then
			assert((part.CFrame.Position - H.roblox.Vector3.new(10 + first.pos[1] * 2, first.pos[2] * 2, first.pos[3] * 2)).Magnitude < 0.01, "moved")
			return
		end
	end
	error("piece not found")
end)

H.test("without permission for meshes nothing breaks", function()
	H.noMeshes = true
	local Library = library()
	Library.template(names[1])
	H.step(1)
	H.noMeshes = false
	assert(not Library.available and Library.template(names[1]) == nil)
	H.eq(#H.warnings, 1, "one warning, not one per model")
end)

H.test("sculpted entities match the species list", function()
	H.boot({ meshes = true })
	local Species = H.require(H.game:GetService("ReplicatedStorage").Shared.Config.Species)
	local missing = {}
	for _, s in Species.list do
		if not fs.isFile(`assets/meshes/{s.id}.json`) then table.insert(missing, s.id) end
	end
	print(`       {#Species.list - #missing} of {#Species.list} entities sculpted` .. if #missing > 0 then ", missing: " .. table.concat(missing, " ") else "")
	for _, s in Species.list do
		if not table.find(missing, s.id) then
			local data = serde.decode("json", fs.readFile(`assets/meshes/{s.id}.json`))
			assert(data.base.Primary and data.base.Secondary and data.base.Accent and data.base.Glow, s.id .. " needs P, S, A and G")
			local tall = data.box[2][2] - data.box[1][2]
			assert(tall > 3 and tall < 11, `{s.id} is {tall} studs tall`)
		end
	end
end)
H.finish()
