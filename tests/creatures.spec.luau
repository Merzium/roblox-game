-- Wildling assets, CreatureModel and the client controller.
local H = require("./harness")
H.boot()
local fs, roblox = require("@lune/fs"), require("@lune/roblox")
local assets = H.game:GetService("ReplicatedStorage").Assets
H.import(roblox.deserializeModel(fs.readFile("assets/Creatures.rbxm"))[1], assets)
local Shared = H.game:GetService("ReplicatedStorage").Shared
local Species, Forms, Mutations = H.require(Shared.Config.Species), H.require(Shared.Config.Forms), H.require(Shared.Config.Mutations)
local CreatureModel = H.require(Shared.Visual.CreatureModel)
local V3, CF = roblox.Vector3, roblox.CFrame

local LIMBS, ROLES = {}, { Primary = true, Secondary = true, Accent = true, Eye = true, Glow = true }
for _, l in string.split("Body Head ArmL ArmR LegFL LegFR LegBL LegBR EarL EarR WingL WingR Tail Extra", " ") do LIMBS[l] = true end
local CLASSES = { Part = true, WedgePart = true, CornerWedgePart = true }

H.test("all 24 templates follow the contract", function()
	H.eq(#assets.Creatures:GetChildren(), #Species.list)
	for _, s in Species.list do
		local m = assert(assets.Creatures:FindFirstChild(s.id), s.id)
		local root = assert(m.PrimaryPart, s.id .. " has no PrimaryPart")
		H.eq(root.Name, "Root")
		H.eq(root.Transparency, 1)
		local stages, low, high, bodyMid = {}, 1e9, 0, 0
		for _, p in m:GetChildren() do
			assert(CLASSES[p.ClassName], `{s.id}: {p.ClassName}`)
			assert(p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch, s.id .. " physics flags")
			if p ~= root then
				local limb, stage = p:GetAttribute("Limb"), p:GetAttribute("MinStage")
				assert(LIMBS[limb], `{s.id}: limb {limb}`)
				assert(ROLES[p:GetAttribute("Role")], s.id .. " role")
				assert(m:GetAttribute("Pivot_" .. limb), `{s.id}: no pivot for {limb}`)
				assert(stage >= 1 and stage <= 4)
				stages[stage] = (stages[stage] or 0) + 1
				if stage < 4 and limb ~= "Extra" then
					low, high = math.min(low, p.Position.Y - p.Size.Y / 2), math.max(high, p.Position.Y + p.Size.Y / 2)
				end
				if p.Name == "Pupil" then bodyMid += p.Position.Z end
			end
		end
		assert(#m:GetChildren() <= 60, s.id .. " over 60 parts")
		assert(stages[1] and stages[4], s.id .. " needs baby and evolved parts")
		assert(stages[2] or stages[3], s.id .. " does not change while growing")
		assert(low > -0.35, `{s.id} sinks into the ground ({low})`)
		assert(high > 3.3 and high < 7.8, `{s.id} adult height {high}`)
		assert(bodyMid < 0, s.id .. " must face -Z")
	end
end)

H.test("every species x stage x form x mutation builds within budget", function()
	local built = 0
	for _, s in Species.list do
		for stage = 1, 4 do
			for _, f in Forms.list do
				if stage == 4 or f.id == "base" then
					for _, mu in Mutations.list do
						local m = CreatureModel.build(s.id, stage, f.id, mu.id)
						local n = #m:GetChildren()
						assert(n > 15 and n <= 61, `{s.id} {stage}: {n} parts`)
						H.eq(m.PrimaryPart.Name, "Root")
						H.eq(m:GetAttribute("Stage"), stage)
						assert(m:GetAttribute("Height") > 0.8)
						for _, p in m:GetChildren() do
							assert(p == m.PrimaryPart or p:GetAttribute("MinStage") <= stage)
						end
						m:Destroy()
						built += 1
					end
				end
			end
		end
	end
	H.eq(built, #Species.list * (3 + #Forms.list) * #Mutations.list)
end)

local function primary(form, mutation)
	local m = CreatureModel.build("Mossbun", 4, form, mutation)
	for _, p in m:GetChildren() do
		if p:GetAttribute("Role") == "Primary" then return p.Color end
	end
	error("no primary part")
end
H.test("forms and mutations are clearly different, giant is bigger", function()
	local seen = {}
	for _, look in { { "base", "none" }, { "verdant", "none" }, { "solar", "none" }, { "glacial", "none" }, { "mystic", "none" }, { "base", "golden" }, { "base", "storm" }, { "base", "starlit" } } do
		local c = primary(look[1], look[2])
		for name, o in seen do
			local d = math.abs(c.R - o.R) + math.abs(c.G - o.G) + math.abs(c.B - o.B)
			assert(d > 0.2, `{look[1]}/{look[2]} looks like {name} ({d})`)
		end
		seen[look[1] .. "/" .. look[2]] = c
	end
	local hues, count = {}, 0
	for _, p in CreatureModel.build("Mossbun", 4, "prismatic", "none"):GetChildren() do
		local hue = math.floor(p.Color:ToHSV() * 8)
		if p:GetAttribute("Role") == "Primary" and not hues[hue] then
			hues[hue], count = true, count + 1
		end
	end
	assert(count >= 4, "prismatic is a gradient")
	local a, b = CreatureModel.build("Pebblit", 3, "base", "none"), CreatureModel.build("Pebblit", 3, "base", "giant")
	assert(math.abs(b:GetAttribute("Height") / a:GetAttribute("Height") - 1.35) < 0.01)
	H.eq(CreatureModel.build("Pebblit", 3, "nope", "nope"):GetAttribute("Form"), "base")
end)

---------------------------------------------------------------- controller
local workspace = H.game:GetService("Workspace")
local function new(class, name, parent)
	local i = H.env.Instance.new(class)
	i.Name = name
	i.Parent = parent
	return i
end
local islands = new("Folder", "Islands", workspace)
local function makeIsland(i, x)
	local island = new("Model", "Island" .. i, islands)
	local slots = new("Folder", "Slots", island)
	for s = 1, 12 do
		local slot = new("Part", "Slot" .. s, slots)
		slot.CFrame = CF.new(x + s * 6, 3, 0)
		slot:SetAttribute("Uid", "")
	end
	return slots
end
local slots = makeIsland(1, 0)
local function fill(slot, species, stage, form, mutation)
	for k, v in { Species = species, Stage = stage, Form = form or "base", Mutation = mutation or "none", Progress = 0, Status = "home", Uid = species .. slot.Name } do
		slot:SetAttribute(k, v)
	end
end
local player = H.addPlayer(1, "Ana")
H.moveTo(player, V3.new(10, 3, -12))
local camera = workspace.CurrentCamera
camera.CFrame = CF.new(20, 10, -20)
local Controller
H.asClient(player, function()
	Controller = H.require(H.game:GetService("ReplicatedStorage").ClientSource.Controllers.CreatureController)
	Controller.start()
	Controller.start() -- idempotent
end)
local function get(i, s) return Controller.getModel(i, s) end
local function alive() return #workspace.Wildlings:GetChildren() end

H.test("slots appear, grow, evolve, leave and come back", function()
	fill(slots.Slot1, "Mossbun", 1)
	fill(slots.Slot2, "Emberwyrm", 3)
	H.step(1.5, 1 / 30)
	H.eq(alive(), 2)
	local baby = get(1, 1)
	H.eq(baby:GetAttribute("Stage"), 1)
	assert((baby.PrimaryPart.Position - slots.Slot1.Position).Magnitude < 1, "stands on its nest")
	slots.Slot1:SetAttribute("Stage", 2)
	H.step(1, 1 / 30)
	assert(get(1, 1) ~= baby and get(1, 1):GetAttribute("Stage") == 2)
	H.eq(alive(), 2)
	-- evolution: the old body spins first, then the new one replaces it
	slots.Slot2:SetAttribute("Stage", 4)
	slots.Slot2:SetAttribute("Form", "glacial")
	H.step(0.5, 1 / 30)
	H.eq(get(1, 2):GetAttribute("Stage"), 3)
	Controller.play(1, 2, "evolve")
	H.step(1, 1 / 30)
	H.eq(get(1, 2):GetAttribute("Stage"), 4)
	H.eq(get(1, 2):GetAttribute("Form"), "glacial")
	slots.Slot1:SetAttribute("Status", "held")
	H.step(0.2, 1 / 30)
	assert(get(1, 1))
	slots.Slot1:SetAttribute("Status", "away")
	H.step(0.2, 1 / 30)
	H.eq(get(1, 1), nil)
	slots.Slot1:SetAttribute("Status", "home")
	H.step(0.2, 1 / 30)
	assert(get(1, 1))
end)
H.test("after every pop the parts return to their exact size and place", function()
	fill(slots.Slot3, "Pengleam", 3)
	H.step(0.2, 1 / 30)
	for _, a in { "eat", "happy", "evolve", "shake" } do
		Controller.play(1, 3, a)
		H.step(2.3, 1 / 30)
	end
	local want = CreatureModel.build("Pengleam", 3, "base", "none"):GetChildren()
	for i, p in get(1, 3):GetChildren() do
		assert((p.Size - want[i].Size).Magnitude < 1e-3, p.Name)
		local off = (p.Position - slots.Slot3.Position - want[i].Position).Magnitude
		assert(off < (if p:GetAttribute("Limb") == "Body" then 0.3 else 1.8), `{p.Name} drifted {off}`)
	end
end)
H.test("all 24 species animate without errors", function()
	for i, s in Species.list do
		fill(slots["Slot" .. ((i - 1) % 12 + 1)], s.id, i % 4 + 1, "mystic", "storm")
		if i % 12 == 0 then H.step(3, 1 / 20) end
	end
	H.eq(alive(), 12)
end)
H.test("distance: frozen far away, removed when out of range", function()
	camera.CFrame = CF.new(220, 10, 0)
	H.step(0.5, 1 / 30)
	local head = get(1, 1):GetChildren()[5]
	local before = head.CFrame
	H.step(1, 1 / 30)
	H.eq(head.CFrame, before)
	camera.CFrame = CF.new(900, 10, 0)
	H.step(0.2, 1 / 30)
	H.eq(alive(), 0)
	camera.CFrame = CF.new(20, 10, -20)
	H.step(1, 1 / 30)
	H.eq(alive(), 12)
end)
H.test("carried Wildlings follow the thief and vanish after", function()
	local thief = H.addPlayer(2, "Leo")
	H.moveTo(thief, V3.new(30, 3, -10))
	thief:SetAttribute("Carrying", "Primordia|4|prismatic|giant")
	H.step(1, 1 / 30)
	H.eq(alive(), 13)
	H.moveTo(thief, V3.new(50, 3, -10))
	H.step(0.1, 1 / 30)
	local found
	for _, m in workspace.Wildlings:GetChildren() do
		if m:GetAttribute("Species") == "Primordia" and m:GetAttribute("Mutation") == "giant" then found = m end
	end
	assert(math.abs(found.PrimaryPart.Position.X - 50) < 1.5)
	H.removePlayer(thief)
	H.step(0.1, 1 / 30)
	H.eq(alive(), 12)
end)
H.test("islands that stream out or reset leave nothing behind", function()
	local old = slots.Slot1
	islands.Island1:Destroy()
	H.step(1.5, 1 / 30)
	H.eq(alive(), 0)
	H.eq(#H.signal(old, "AttributeChanged").list, 0)
	slots = makeIsland(1, 0)
	fill(slots.Slot4, "Nebulynx", 2)
	H.step(1.5, 1 / 30)
	H.eq(alive(), 1)
	fill(slots.Slot5, "NotASpecies", 2)
	H.step(1, 1 / 30)
	H.eq(alive(), 1)
	assert(#H.warnings > 0, "unknown species is reported")
	Controller.play(8, 12, "happy") -- empty slot: no error
	for _, s in slots:GetChildren() do s:SetAttribute("Uid", "") end
	H.step(0.2, 1 / 30)
	H.eq(alive(), 0)
end)
H.finish()
