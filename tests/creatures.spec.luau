-- Object assets, CreatureModel and the client controller.
local H = require("./harness")
H.boot()
local fs, roblox = require("@lune/fs"), require("@lune/roblox")
local assets = H.game:GetService("ReplicatedStorage").Assets
H.import(roblox.deserializeModel(fs.readFile("assets/Creatures.rbxm"))[1], assets)
local Shared = H.game:GetService("ReplicatedStorage").Shared
local Species, Mutations, Balance = H.require(Shared.Config.Species), H.require(Shared.Config.Mutations), H.require(Shared.Config.Balance)
local CreatureModel = H.require(Shared.Visual.CreatureModel)
local V3, CF = roblox.Vector3, roblox.CFrame

local KINDS = { spin = true, tick = true, sway = true, bob = true, beat = true, glitch = true, gaze = true, blink = true }
local ROLES = { Primary = true, Secondary = true, Accent = true, Eye = true, Glow = true }
local CLASSES = { Part = true, WedgePart = true, CornerWedgePart = true }

H.test("every template follows the contract", function()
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
				assert(ROLES[p:GetAttribute("Role")], s.id .. " role")
				assert(m:GetAttribute("Pivot_" .. limb), `{s.id}: no pivot for {limb}`)
				assert(stage >= 1 and stage <= 4)
				stages[stage] = (stages[stage] or 0) + 1
				if stage < 4 then
					local cf = p.CFrame
					local half = (math.abs(cf.RightVector.Y) * p.Size.X + math.abs(cf.UpVector.Y) * p.Size.Y + math.abs(cf.LookVector.Y) * p.Size.Z) / 2
					low, high = math.min(low, p.Position.Y - half), math.max(high, p.Position.Y + half)
				end
				if p.Name == "Pupil" and limb == "Head" then bodyMid += p.Position.Z end
			end
		end
		local moves, own = 0, {}
		for name, value in m:GetAttributes() do
			if string.sub(name, 1, 5) == "Move_" then
				assert(m:GetAttribute("Pivot_" .. string.sub(name, 6)), `{s.id}: {name} moves nothing`)
				for _, one in string.split(value, ";") do
					local f = string.split(one, ",")
					assert(KINDS[f[1]] and (#f == 1 or (#f >= 5 and #f <= 7)), `{s.id}: {one}`)
					moves += 1
					own[one] = true
				end
			end
		end
		assert(moves >= 1, s.id .. " needs a movement of its own")
		assert(#m:GetChildren() <= 61, `{s.id}: {#m:GetChildren()} parts, over 61`)
		assert(stages[1] and stages[4], s.id .. " needs baby and evolved parts")
		assert(stages[2] or stages[3], s.id .. " does not change while growing")
		assert(low > -0.4, `{s.id} sinks into the ground ({low})`)
		assert(high > 3.3 and high < 8.6, `{s.id} adult height {high}`)
		assert(bodyMid <= 0, s.id .. " must face -Z")
	end
end)

H.test("every species x look x variant builds within budget", function()
	for _, s in Species.list do
		local last = 0
		for stage, level in Balance.STAGE_LEVELS do
			for _, mu in Mutations.list do
				local m = CreatureModel.build(s.id, level, mu.id)
				local n = #m:GetChildren()
				assert(n > 8 and n <= 66, `{s.id} {stage}: {n} parts`)
				H.eq(m.PrimaryPart.Name, "Root")
				H.eq(m:GetAttribute("Stage"), stage)
				for _, p in m:GetChildren() do
					assert(p == m.PrimaryPart or p:GetAttribute("MinStage") <= stage)
				end
				if mu.id == "none" then
					assert(m:GetAttribute("Height") > last, `{s.id}: look {stage} is not taller`)
					last = m:GetAttribute("Height")
				end
				m:Destroy()
			end
		end
	end
end)

H.test("variants are clearly different and the mutant is bigger", function()
	local seen = {}
	for _, mu in Mutations.list do
		local c
		for _, p in CreatureModel.build("Rootshade", 25, mu.id):GetChildren() do
			if p:GetAttribute("Role") == "Primary" then c = p.Color break end
		end
		for name, o in seen do
			local d = math.abs(c.R - o.R) + math.abs(c.G - o.G) + math.abs(c.B - o.B)
			assert(d > 0.2, `{mu.id} looks like {name} ({d})`)
		end
		seen[mu.id] = c
	end
	local hues, count = {}, 0
	for _, p in CreatureModel.build("Rootshade", 25, "rainbow"):GetChildren() do
		local hue = math.floor(p.Color:ToHSV() * 8)
		if p:GetAttribute("Role") == "Primary" and not hues[hue] then
			hues[hue], count = true, count + 1
		end
	end
	assert(count >= 4, "rainbow is a gradient")
	local a, b = CreatureModel.build("Menhir", 12, "none"), CreatureModel.build("Menhir", 12, "mutant")
	assert(b:GetAttribute("Height") / a:GetAttribute("Height") > 1.25)
	H.eq(CreatureModel.build("Menhir", 12, "nope"):GetAttribute("Mutation"), "none")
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
	for s = 1, 24 do
		local slot = new("Part", "Slot" .. s, slots)
		slot.CFrame = CF.new(x + s * 6, 3, 0)
		slot:SetAttribute("Uid", "")
	end
	return slots
end
local slots = makeIsland(1, 0)
local LEVEL = Balance.STAGE_LEVELS
local function fill(slot, species, stage, mutation)
	for k, v in { Species = species, Level = LEVEL[stage], Mutation = mutation or "none", Status = "home", Uid = species .. slot.Name } do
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
local function alive() return #workspace.Objects:GetChildren() end

H.test("slots appear, grow, evolve, leave and come back", function()
	fill(slots.Slot1, "Rootshade", 1)
	fill(slots.Slot2, "Paradox", 3)
	H.step(1.5, 1 / 30)
	H.eq(alive(), 2)
	local baby = get(1, 1)
	H.eq(baby:GetAttribute("Stage"), 1)
	assert((baby.PrimaryPart.Position - slots.Slot1.Position).Magnitude < 1, "stands on its nest")
	slots.Slot1:SetAttribute("Level", 5)
	H.step(1, 1 / 30)
	assert(get(1, 1) ~= baby and get(1, 1):GetAttribute("Stage") == 2)
	H.eq(alive(), 2)
	slots.Slot1:SetAttribute("Level", 6)
	local same = get(1, 1)
	H.step(0.3, 1 / 30)
	H.eq(get(1, 1), same, "a level without a new look keeps the model")
	-- last look: the old body spins first, then the new one replaces it
	slots.Slot2:SetAttribute("Level", 25)
	H.step(0.5, 1 / 30)
	H.eq(get(1, 2):GetAttribute("Stage"), 3)
	Controller.play(1, 2, "evolve")
	H.step(1, 1 / 30)
	H.eq(get(1, 2):GetAttribute("Stage"), 4)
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
	fill(slots.Slot3, "GlassChoir", 3)
	H.step(0.2, 1 / 30)
	for _, a in { "eat", "happy", "evolve", "shake" } do
		Controller.play(1, 3, a)
		H.step(2.3, 1 / 30)
	end
	local want = CreatureModel.build("GlassChoir", 12, "none"):GetChildren()
	for i, p in get(1, 3):GetChildren() do
		assert((p.Size - want[i].Size).Magnitude < 1e-3, p.Name)
		-- its halo never stops turning, so a piece can be a whole width away from where it was built
		local off = (p.Position - slots.Slot3.Position - want[i].Position).Magnitude
		assert(off < (if p:GetAttribute("Limb") == "Body" then 0.3 else 2.4), `{p.Name} drifted {off}`)
	end
end)
H.test("every species animates without errors", function()
	for i, s in Species.list do
		fill(slots["Slot" .. ((i - 1) % 12 + 1)], s.id, i % 4 + 1, "electric")
		if i % 12 == 0 or i == #Species.list then H.step(3, 1 / 20) end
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
H.test("what a player carries follows them, stacks and vanishes after", function()
	local thief = H.addPlayer(2, "Leo")
	H.moveTo(thief, V3.new(30, 3, -10))
	thief:SetAttribute("Carrying", "FirstDream|25|mutant")
	H.step(1, 1 / 30)
	H.eq(alive(), 13)
	thief:SetAttribute("Carrying", "FirstDream|25|mutant;Murmur|1|none")
	H.step(1, 1 / 30)
	H.eq(alive(), 14)
	H.moveTo(thief, V3.new(50, 3, -10))
	H.step(0.1, 1 / 30)
	local found
	for _, m in workspace.Objects:GetChildren() do
		if m:GetAttribute("Species") == "FirstDream" and m:GetAttribute("Mutation") == "mutant" then found = m end
	end
	assert(math.abs(found.PrimaryPart.Position.X - 50) < 1.5)
	thief:SetAttribute("Carrying", "Murmur|1|none") -- the first one was put down
	H.step(0.3, 1 / 30)
	H.eq(alive(), 13)
	H.removePlayer(thief)
	H.step(0.1, 1 / 30)
	H.eq(alive(), 12)
end)
H.test("objects on the map are drawn, spin and go away when picked", function()
	H.asClient(player, function() Controller.addDrop("d1", "Keywarden", "golden", CF.new(15, 0, -15)) end)
	H.step(0.5, 1 / 30)
	H.eq(alive(), 13)
	H.asClient(player, function() Controller.removeDrop("d1") end)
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
	fill(slots.Slot4, "FateLoom", 2)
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
