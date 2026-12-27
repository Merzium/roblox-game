-- The sculpted models: every file in assets/meshes rebuilds with the EditableMesh API, stays inside the budgets and says the
-- same limbs as the game expects; and the game falls back to Parts where Roblox refuses meshes.
local H = require("./harness")
local fs, serde = require("@lune/fs"), require("@lune/serde")
local MAX_TOTAL, MAX_PIECES = 130000, 26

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
	H.step(400, 1 / 30)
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

H.test("map props are covered by their mesh, and only their moving limbs move", function()
	H.boot({ meshes = true })
	local R, New = H.roblox, H.env.Instance.new
	local p = H.addPlayer(1, "Ana")
	local prop = New("Model")
	local root, fallback = New("Part"), New("Model")
	root.Name, root.CFrame, root.Parent = "Root", R.CFrame.new(20, 0, 0), prop
	fallback.Name, fallback.Parent = "Fallback", prop
	prop.PrimaryPart = root
	prop:SetAttribute("Mesh", "SpireLamp")
	prop:SetAttribute("MeshScale", 2)
	prop:AddTag("MeshProp")
	prop.Parent = H.env.workspace
	local MeshProps
	H.asClient(p, function()
		MeshProps = H.require(H.game:GetService("ReplicatedStorage").ClientSource.Fx.MeshProps)
		MeshProps.pass()
	end)
	H.step(2, 1 / 30)
	H.asClient(p, function() MeshProps.pass() MeshProps.move(0) end)
	local model = assert(H.env.workspace:FindFirstChild("Sculpted", true), "no mesh")
	assert(not prop:FindFirstChild("Fallback"), "both are drawn")
	local before = {}
	for _, part in model:GetChildren() do before[part] = part.CFrame end
	H.asClient(p, function() MeshProps.move(1) end)
	local moved, still = 0, 0
	for part, cf in before do
		if part.CFrame == cf then still += 1 else moved += 1 end
		assert((part.CFrame.Position - cf.Position).Magnitude < 3, "flew away")
	end
	assert(moved > 0 and still > 0, `{moved} moved, {still} still`)
	-- the part that anchors it streams out while its containers stay, and later comes back
	root.Parent = nil
	H.asClient(p, function() MeshProps.pass() MeshProps.move(2) end)
	H.eq(H.env.workspace:FindFirstChild("Sculpted", true), nil, "the mesh stays behind") H.eq(fallback.Parent, prop)
	root.Parent = prop
	prop.PrimaryPart = root
	H.asClient(p, function() MeshProps.pass() end)
	assert(H.env.workspace:FindFirstChild("Sculpted", true), "invisible after coming back") H.eq(fallback.Parent, nil)
	-- the same when the whole prop goes and returns
	prop.Parent = nil
	H.asClient(p, function() MeshProps.pass() end)
	prop.Parent = H.env.workspace
	H.asClient(p, function() MeshProps.pass() end)
	assert(H.env.workspace:FindFirstChild("Sculpted", true), "invisible after coming back whole")
end)

H.test("a sanctuary theme also paints the sculpted tree, and gives the colours back", function()
	H.boot({ meshes = true })
	local R, New = H.roblox, H.env.Instance.new
	local p = H.addPlayer(1, "Ana")
	local islands, island, prop, root, fallback = New("Folder"), New("Model"), New("Model"), New("Part"), New("Model")
	islands.Name, root.Name, fallback.Name = "Islands", "Root", "Fallback"
	root.CFrame = R.CFrame.new(20, 0, 0)
	root.Parent, fallback.Parent, prop.PrimaryPart = prop, prop, root
	prop:SetAttribute("Mesh", "WorldTree3")
	prop:AddTag("MeshProp")
	prop.Parent, island.Parent, islands.Parent = island, islands, H.env.workspace
	local MeshProps
	local function pass() H.asClient(p, function() MeshProps.pass() end) H.step(3, 1 / 30) end
	H.asClient(p, function() MeshProps = H.require(H.game:GetService("ReplicatedStorage").ClientSource.Fx.MeshProps) end)
	pass() pass()
	local function colors()
		local out = {}
		for _, part in H.env.workspace.SculptedProps.Sculpted:GetChildren() do if part:GetAttribute("Role") then table.insert(out, part:GetAttribute("Role") .. part.Color:ToHex()) end end
		table.sort(out)
		return table.concat(out, " ")
	end
	local built = colors()
	island:SetAttribute("Theme", "theme_sakura")
	pass()
	assert(colors() ~= built, "the theme painted nothing")
	island:SetAttribute("Theme", "")
	pass()
	H.eq(colors(), built)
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
