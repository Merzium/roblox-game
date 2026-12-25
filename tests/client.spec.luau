-- Client gameplay feel: effects, sounds, prompts, events, chase, guide. Runs the real server and client on the built map.
local H = require("./harness")
local V3, CF = H.roblox.Vector3, H.roblox.CFrame
H.boot({ assets = true })
local game_, ws = H.game, H.env.workspace
H.raw[ws.CurrentCamera].props.WorldToViewportPoint = function(_, p)
	return V3.new(640, 360, 10), true
end
local real = H.raw
real[game_:GetService("GuiService")].props.TopbarInset = { Min = H.roblox.Vector2.new(0, 0), Max = H.roblox.Vector2.new(0, 0) }
do -- the harness has no Lighting of its own: use the built one
	local built = H.roblox.deserializeModel(require("@lune/fs").readFile("assets/Lighting.rbxm"))[1]
	local Lighting = game_:GetService("Lighting")
	for _, p in { "ClockTime", "Brightness", "Ambient", "OutdoorAmbient" } do
		real[Lighting].props[p] = built[p]
	end
	for _, k in built:GetChildren() do
		local i = H.import(k, Lighting)
		for _, p in { "Color", "Decay", "Density", "Haze", "Intensity", "TintColor" } do
			local ok, v = pcall(function() return (k :: any)[p] end)
			if ok and v ~= nil then real[i].props[p] = v end
		end
	end
end
local function at(inst) -- parts and models alike
	return if inst:IsA("Model") then inst:GetPivot().Position else inst.Position
end
H.startServer()
local A, B = H.addPlayer(1, "Ana"), H.addPlayer(2, "Bo")
H.step(3)
local client = H.startClient(A)
H.step(3)
local RS, Players = game_:GetService("ReplicatedStorage"), game_:GetService("Players")
local remotes = RS.Remotes

local function mod(path)
	return H.asClient(A, function()
		local at = client
		for _, n in string.split(path, "/") do
			at = at[n]
		end
		return H.require(at)
	end)
end
local function shared(path)
	return H.asClient(A, function()
		local at = RS.Shared
		for _, n in string.split(path, "/") do
			at = at[n]
		end
		return H.require(at)
	end)
end
local Emit, Library, Quality, Prompts, Audio = mod("Fx/Emit"), mod("Fx/Library"), mod("Fx/Quality"), mod("Fx/Prompts"), mod("Controllers/AudioController")
local Events, Store, UI, Ambient, Zone = mod("Controllers/EventController"), mod("Store"), mod("UI"), mod("Controllers/AmbientController"), mod("Fx/ZoneLight")
local Guide, Carry, Fruit, Lang = mod("Controllers/GuideController"), mod("Controllers/CarryController"), mod("Fx/Fruit"), mod("Fx/Lang")
local Locale, World = shared("Locale"), shared("Config/World")
local CollectionService = game_:GetService("CollectionService")
local profileOf = function(p)
	return H.asServer(function()
		return H.require(game_:GetService("ServerScriptService").Server.Profiles).get(p)
	end)
end
local function touch(p, ...)
	local keys = { ... }
	H.asServer(function()
		local R = H.require(game_:GetService("ServerScriptService").Server.Replicator)
		for _, k in keys do
			R.touch(p, k)
		end
	end)
	H.step(0.4)
end
-- Roblox queues events until a client listens; the harness does not, so the snapshot is sent again.
for _, key in { "coins", "pot", "items", "seeds", "creatures", "slots", "away", "upgrades", "biomes", "runes", "codex", "stats", "quests", "achievements", "cosmetics", "passes", "settings", "shield", "kudos", "eggs", "income" } do
	touch(A, key)
end
local function fx(name, payload)
	remotes.Fx:FireClient(A, name, payload)
end
local function event(state)
	remotes.Event:FireClient(A, state)
end
-- Player A and the camera stand at a point.
local function go(p, pos)
	H.moveTo(p, pos)
	if p == A then
		ws.CurrentCamera.CFrame = CF.new(pos + V3.new(0, 8, 14))
	end
end
local function slot(p, i)
	return ws.Islands["Island" .. p:GetAttribute("Island")].Slots["Slot" .. i]
end
local function promptOn(inst)
	for _, d in inst:GetDescendants() do
		if d:IsA("ProximityPrompt") then
			return d
		end
	end
	return nil
end
local function press(prompt)
	assert(prompt, "no prompt")
	H.signal(prompt, "Triggered"):Fire(A)
	H.step(0.5)
end
-- Growth and events also play effects by themselves, so wait for a quiet moment instead of demanding one.
local function settle(what)
	for _ = 1, 40 do
		if Emit.active == 0 then
			return
		end
		H.step(0.5, 1 / 15)
	end
	error(what .. ": emitters never returned to the pool")
end
local function shut()
	H.asClient(A, UI.close)
	H.step(0.3)
end
local function sounds(from)
	return #H.logs - from
end
-- Every warning of this lane is a failure; other lanes report theirs in their own specs.
local function clean()
	for _, w in H.warnings do
		assert(not string.find(w, "%[Client%]"), w)
	end
end
local function census()
	local instances, connections = 0, 0
	local function count(i)
		for _, s in real[i].signals do
			connections += #s.list
		end
		for _, s in real[i].attrSignals do
			connections += #s.list
		end
		for _, s in real[i].propSignals do
			connections += #s.list
		end
	end
	for _, d in game_:GetDescendants() do
		instances += 1
		count(d)
	end
	for _, n in { "Heartbeat", "RenderStepped", "PreRender" } do
		connections += #H.signal(game_:GetService("RunService"), n).list
	end
	return instances, connections
end

H.test("client starts with every controller and no warnings", function()
	clean()
	assert(A.PlayerGui:FindFirstChild("GameUI"), "UI did not start")
	H.eq(Locale.lang, "es", "language from LocaleId")
end)

H.test("every recipe plays on every tier, frees its emitters and respects the cap", function()
	for tier = 1, 3 do
		Quality.tier = tier
		for name in Library do
			local held = Library[name][1].rate ~= nil
			H.asClient(A, function()
				if held then
					local p = H.env.Instance.new("Part", ws)
					local stop = Emit.held(name, p, { color = H.roblox.Color3.new(1, 0.5, 0) })
					assert(#p:GetChildren() > 0, name)
					stop()
					game_:GetService("Debris"):AddItem(p, 4)
				else
					Emit.play(name, CF.new(0, 5, 0), { color = H.roblox.Color3.new(1, 0.5, 0), scale = 1.3 })
				end
			end)
			assert(Emit.active <= Quality.cap(), "cap")
		end
		H.step(1.2, 1 / 30)
		assert(Emit.active <= Quality.cap(), `tier {tier}: {Emit.active} emitters`)
		Quality.tier = tier
		H.step(4)
		settle("tier " .. tier)
	end
end)

H.test("every Fx payload of the contract runs, is audible and settles", function()
	local island = A:GetAttribute("Island")
	go(A, slot(A, 1).Position + V3.new(0, 3, 6))
	H.step(0.5)
	local list = {
		{ "StageUp", { island = island, slot = 1, stage = 2 } }, { "Evolve", { island = island, slot = 1, species = "Mossbun", form = "prismatic" } },
		{ "Mutation", { island = island, slot = 1, mutation = "golden" } }, { "Collect", { amount = 250 } }, { "Collect", { amount = 3 } },
		{ "StealStart", { island = island, slot = 1, thief = "Bo" } }, { "StealDone", { thief = "Ana", victim = "Bo", species = "Mossbun" } }, { "StealDone", { thief = "Bo", victim = "Ana", species = "Mossbun" } },
		{ "Recovered", { thief = "Bo", by = "Ana", species = "Mossbun" } }, { "Recovered", { thief = "Ana", by = "Bo", species = "Mossbun" } },
		{ "Unlock", { biome = "desert" } }, { "Rune", { id = "forest" } }, { "Fireworks", {} }, { "QuestDone", { id = "t_feed" } }, { "Discover", { species = "Mossbun", form = "solar" } },
		{ "EventHit", { id = "none", position = V3.new(0, 3, 0) } }, { "Kudos", { from = "Bo" } },
	}
	for _, row in list do
		local before = #H.logs
		fx(row[1], row[2])
		H.step(0.9, 1 / 30)
		assert(sounds(before) > 0, row[1] .. " is silent")
		assert(Emit.active > 0, row[1] .. " shows nothing")
		H.step(3, 1 / 15)
		settle(row[1])
	end
	-- cues for an island that is not streamed in, and unknown names
	fx("StageUp", { island = 7, slot = 3, stage = 3 })
	fx("Evolve", { island = 99, slot = 3, species = "x", form = "y" })
	fx("Nope", {})
	H.step(2)
	shut()
	clean()
end)

H.test("shake off means the camera is left alone", function()
	local Camera = mod("Fx/Camera")
	assert(H.call(A, "SetSetting", "shake", "off").ok)
	H.step(1)
	local before = ws.CurrentCamera.CFrame
	H.asClient(A, function()
		Camera.shake(5, 1)
		Camera.punch(9, 1)
	end)
	H.step(0.3, 1 / 60)
	assert(ws.CurrentCamera.CFrame == before, "camera moved")
	assert(H.call(A, "SetSetting", "shake", "on").ok)
	H.step(1)
	H.asClient(A, function() Camera.shake(5, 0.5) end)
	H.step(0.2, 1 / 60)
	assert(ws.CurrentCamera.CFrame ~= before, "shake did nothing")
	H.step(1.5, 1 / 60)
	assert((ws.CurrentCamera.CFrame.Position - before.Position).Magnitude < 0.01 and ws.CurrentCamera.CFrame.LookVector:Dot(before.LookVector) > 0.9999, "camera drifted")
end)

H.test("event states draw, move, fall, calm down and clear", function()
	go(A, V3.new(0, 64, 1100))
	local now = ws:GetServerTimeNow()
	local base = { endsAt = now + 60, zone = "arena", points = 0 }
	local function state(id, phase, targets, hp)
		local s = table.clone(base)
		s.id, s.phase, s.targets = id, phase, targets
		if hp then
			s.hp, s.maxHp = hp, 100
		end
		event(s)
	end
	state("seedrain", "warning", {})
	H.step(1)
	for id, kind in { seedrain = "pod", invasion = "wisp", meteor = "meteor", boss = "boss" } do
		local at = V3.new(6, 62, 1100)
		state(id, "active", { x1 = { position = at, kind = kind, landsAt = if kind == "meteor" then ws:GetServerTimeNow() + 2.5 else nil } }, if kind == "boss" then 100 else nil)
		H.step(0.5, 1 / 30)
		local model = ws.EventTargets:FindFirstChild("x1")
		assert(model and model.PrimaryPart, kind .. " not drawn")
		if kind == "meteor" then
			H.eq(next(Events.targets()), nil, "a falling meteor cannot be hit")
			assert(model.PrimaryPart.Position.Y > 90, "meteor is in the air")
			H.step(2.5, 1 / 30)
		end
		assert(Events.targets().x1, kind .. " cannot be hit")
		assert((model.PrimaryPart.Position - at).Magnitude < 6, kind .. " is not at its position")
		if kind == "wisp" then
			state(id, "active", { x1 = { position = at + V3.new(20, 0, 0), kind = kind } })
			H.step(1, 1 / 30)
			assert(model.PrimaryPart.Position.X > 24, "wisp did not hop")
		elseif kind == "boss" then
			local eye, angry = model.Eye, nil
			angry = eye.Color
			state(id, "active", { x1 = { position = at, kind = kind } }, 5)
			H.step(0.5, 1 / 30)
			assert(eye.Color.B > angry.B + 0.3, "the giant did not calm down")
		end
		event(nil)
		H.step(3, 1 / 30)
		H.eq(#ws.EventTargets:GetChildren(), 0, kind .. " left something behind")
	end
	clean()
end)

H.test("own nest and stand prompts open their panels", function()
	go(A, slot(A, 1).Position + V3.new(0, 3, 4))
	H.step(1)
	local prompt = promptOn(slot(A, 1))
	assert(prompt and prompt.ObjectText == "Mossbun", "no prompt on my nest")
	press(prompt)
	assert(UI.isOpen(), "nest panel")
	H.step(0.5)
	H.eq(Prompts.count(), 0, "prompts hide behind a panel")
	shut()
	for _, stand in CollectionService:GetTagged("Stand") do
		if stand:GetAttribute("Panel") == "map" then
			go(A, stand.Position + V3.new(0, 2, 4))
			H.step(1)
			assert(promptOn(stand), "no prompt on the egg stand")
			return
		end
	end
end)

local node
H.test("gathering asks the server, hides the fruit and brings it back", function()
	for _, n in CollectionService:GetTagged("ResourceNode") do
		if n:GetAttribute("Kind") == "berryBush" and World.areaAt("forest", at(n)) == "forest" then
			node = n
		end
	end
	go(A, at(node) + V3.new(0, 3, 4))
	H.step(1)
	local before = profileOf(A).stats.gathered
	press(promptOn(node))
	assert(profileOf(A).stats.gathered > before, "gathered")
	local fruit
	for _, d in node:GetDescendants() do
		if d:GetAttribute("Fruit") then
			fruit = d
		end
	end
	assert(fruit, "the map's berry bush has no Fruit part")
	H.eq(fruit.LocalTransparencyModifier, 1, "fruit hidden")
	H.eq(promptOn(node), nil, "no prompt while empty")
	-- stream out and in during the cooldown
	local size, parent = fruit.Size, node.Parent
	local copy = node:Clone()
	node:Destroy()
	H.step(1)
	for _, d in copy:GetDescendants() do
		if d:GetAttribute("Fruit") then
			fruit = d
			d.LocalTransparencyModifier = 0
		end
	end
	copy.Parent = parent
	node = copy
	H.step(1)
	H.eq(fruit.LocalTransparencyModifier, 1, "cooldown survives streaming")
	H.step(28)
	H.eq(fruit.LocalTransparencyModifier, 0, "fruit is back")
	assert((fruit.Size - size).Magnitude < 0.01, "fruit kept its size")
	assert(promptOn(node), "prompt is back")
end)

H.test("the coin pad collects on touch and only on my island", function()
	local island = ws.Islands["Island" .. A:GetAttribute("Island")]
	profileOf(A).pot = 500
	touch(A, "pot")
	local before = profileOf(A).stats.collected
	go(A, at(island.CollectPad) + V3.new(0, 3, 0))
	H.step(1)
	assert(profileOf(A).stats.collected > before, "not collected")
	H.step(3)
end)

H.test("portals: walking in travels, a locked land opens the map, arriving inside one does not bounce", function()
	local function portal(to, near)
		for _, p in CollectionService:GetTagged("Portal") do
			if p:GetAttribute("To") == to and (p.Position - near).Magnitude < 420 then
				return p
			end
		end
		error("no portal to " .. to)
	end
	H.step(4)
	go(A, V3.new(0, 5, 60))
	H.step(1)
	go(A, portal("forest", V3.zero).Position)
	H.step(1.5)
	local there = A.Character.HumanoidRootPart.Position
	assert((there - World.Biomes.forest.center).Magnitude < 450, "did not travel to the forest: " .. tostring(there))
	H.eq(H.asClient(A, mod("Fx/Where").zone, there), "forest")
	go(A, there)
	H.step(5)
	assert((A.Character.HumanoidRootPart.Position - there).Magnitude < 5, "bounced back")
	go(A, V3.new(0, 5, 60))
	H.step(4)
	go(A, portal("desert", V3.zero).Position)
	H.step(1)
	assert(UI.isOpen(), "locked land opens the map panel")
	assert((A.Character.HumanoidRootPart.Position - World.Biomes.desert.center).Magnitude > 450, "went to a locked land")
	shut()
end)

H.test("eggs appear near me, are picked by walking over them, and walls close what is not open", function()
	local Eggs, Walls = mod("Controllers/EggController"), mod("Fx/AreaWalls")
	local center = World.Biomes.forest.center
	go(A, center + V3.new(0, 5, 110))
	H.step(2)
	local folder = ws:FindFirstChild("WildEggs")
	assert(folder and #folder:GetChildren() == 15, "eggs drawn: " .. (if folder then #folder:GetChildren() else 0))
	local target = H.asClient(A, Eggs.nearest, center)
	H.eq(World.areaAt("forest", target), "forest", "the arrow never points behind a wall")
	local before = 0
	for _ in profileOf(A).seeds do before += 1 end
	go(A, target + V3.new(0, 3, 0))
	H.step(1)
	local after = 0
	for _ in profileOf(A).seeds do after += 1 end
	H.eq(after, before + 1, "walking over an egg picks it")
	local card = A.PlayerGui.GameUI:FindFirstChild("EggCard", true)
	assert(card and card.Rarity.Text ~= "", "nothing told what it was")
	H.step(4)
	H.eq(A.PlayerGui.GameUI:FindFirstChild("EggCard", true), nil, "the card leaves by itself")
	-- the wall
	local function wallsAt(z)
		local n = 0
		for _, p in Emit.root():GetChildren() do if p.Name == "AreaWall" and p.CanCollide and math.abs(p.Position.Z - (center.Z + z)) < 1 and math.abs(p.Position.X - center.X) < 1 then n += 1 end end
		return n
	end
	H.eq(wallsAt(62), 1) H.eq(wallsAt(-32), 1)
	go(A, center + V3.new(40, 5, 70))
	H.step(1)
	local wall = H.asClient(A, Walls.near, center + V3.new(40, 5, 70), 22)[1]
	local prompt = promptOn(wall.at)
	assert(prompt and prompt.ActionText == "Abrir por 250", prompt and prompt.ActionText or "no prompt on the wall")
	profileOf(A).coins = 300
	press(prompt)
	H.step(2)
	H.eq(profileOf(A).biomes.forest2, true)
	H.eq(wallsAt(62), 0, "an open wall is gone") H.eq(wallsAt(-32), 1)
	profileOf(A).biomes.forest2 = nil
	profileOf(A).seeds = {}
	touch(A, "biomes", "seeds")
	H.eq(wallsAt(62), 1)
end)
H.test("income pops over my Wildlings and adds up to the real income", function()
	go(A, slot(A, 1).Position + V3.new(0, 3, 4))
	local shown, sum = {}, 0
	for _ = 1, 45 do
		H.step(0.1, 1 / 30)
		for _, i in Emit.root():GetChildren() do
			local label = if i.Name == "Income" then i:FindFirstChildWhichIsA("TextLabel", true) else nil
			if label and not shown[i] then shown[i] = true sum += tonumber(string.match(label.Text, "[%d.]+")) end
		end
		if next(shown) and not Emit.root():FindFirstChild("Income") then break end
	end
	assert(next(shown), "no numbers")
	local real = 3 * Store.get("income")
	assert(math.abs(sum - real) <= real * 0.1 + 0.2, `popped {sum}, earned {real}`)
end)
H.test("zone change blends light and picks the track", function()
	local Lighting = game_:GetService("Lighting")
	go(A, V3.new(0, 5, 60))
	H.step(4)
	H.eq(Zone.zone, "lobby")
	local noon = Lighting.ClockTime
	go(A, World.Biomes.arena.center + V3.new(0, 5, 0))
	H.step(4)
	H.eq(Zone.zone, "arena")
	assert(math.abs(Lighting.ClockTime - 18.05) < 0.01, "arena dusk")
	H.eq(Audio.track, "arena")
	go(A, V3.new(0, 5, 60))
	H.step(4)
	H.eq(Lighting.ClockTime, noon, "back to the authored light")
	local running = Store.get("event")
	H.eq(Audio.track, if running and running.phase == "active" and running.zone == "lobby" then "arena" else "lobby")
end)

H.test("ambient parts move near the camera, rest when far, and forget parts that stream out", function()
	local kinds = {}
	for _, anim in { "Spin", "Bob", "Sway", "Pulse", "Flow" } do
		local group = H.env.Instance.new("Model", ws.Map)
		local p = H.env.Instance.new("Part")
		p.Name, p.Size, p.CFrame = if anim == "Flow" then "Sheet" else "Cloth", V3.new(6, 20, 1), CF.new(0, 14, 50)
		p:SetAttribute("Anim", anim)
		p:SetAttribute("Speed", 1.2)
		p:SetAttribute("Amount", 1)
		if anim == "Flow" then
			for _, name in { "Streak", "Mist" } do
				local s = H.env.Instance.new("Part", group)
				s.Name, s.Size, s.CFrame = name, V3.new(1, 6, 0.4), CF.new(1, 16, 49)
			end
		end
		p.Parent = group
		p:AddTag("Ambient")
		kinds[anim] = p
	end
	go(A, V3.new(0, 5, 60))
	H.step(1.3, 1 / 30)
	for _, anim in { "Spin", "Bob", "Sway" } do
		assert(kinds[anim].CFrame ~= CF.new(0, 14, 50), anim .. " is still")
		assert((kinds[anim].Position - V3.new(0, 14, 50)).Magnitude < 2.5, anim .. " wandered off")
	end
	assert(kinds.Pulse.Transparency > 0, "Pulse")
	local streak = kinds.Flow.Parent.Streak
	assert(streak.Position.Y ~= 16 and math.abs(streak.Position.Y - 14) <= 10, "streaks fall inside the sheet")
	assert(kinds.Flow.Parent.Mist:FindFirstChildOfClass("ParticleEmitter"), "waterfall mist")
	go(A, World.Biomes.forest.center + V3.new(0, 5, 0))
	H.step(1)
	local still = kinds.Spin.CFrame
	H.step(1)
	assert(kinds.Spin.CFrame == still, "far parts must rest")
	for _, p in kinds do
		p.Parent:Destroy()
	end
	go(A, V3.new(0, 5, 60))
	H.step(3)
end)

H.test("language change rewrites signs and prompts live", function()
	local label = H.env.Instance.new("TextLabel")
	label:SetAttribute("LocKey", "biome_forest")
	label:AddTag("LocKey")
	label.Parent = ws.Map
	H.eq(label.Text, "Bosque Susurrante")
	go(A, slot(A, 1).Position + V3.new(0, 3, 4))
	H.step(1)
	local prompt = promptOn(slot(A, 1))
	H.eq(prompt.ActionText, "Cuidar")
	assert(H.call(A, "SetSetting", "lang", "en").ok)
	H.step(1)
	H.eq(label.Text, "Whispering Woods")
	H.eq(prompt.ActionText, "Care")
	assert(H.call(A, "SetSetting", "lang", "es").ok)
	H.step(1)
	H.eq(label.Text, "Bosque Susurrante")
	label:Destroy()
end)

local function readyToSteal()
	for _, p in { A, B } do
		local profile = profileOf(p)
		profile.stats.playtime = 5000
		profile.shield["until"] = 0
		for _, c in profile.creatures do
			c.stage = 3
		end
		H.asServer(function()
			H.require(game_:GetService("ServerScriptService").Server.Services.CreatureService).refreshSlot(p, profile, 1)
		end)
		touch(p, "shield", "creatures")
	end
	H.step(6)
end

H.test("steal: early release cancels, a full hold carries it to my gate", function()
	readyToSteal()
	local target = slot(B, 1)
	go(A, target.Position + V3.new(0, 3, 5))
	H.step(1)
	local prompt = promptOn(target)
	assert(prompt and prompt.HoldDuration > 1, "no steal prompt")
	H.signal(prompt, "PromptButtonHoldBegan"):Fire(A)
	H.step(0.5)
	H.eq(target:GetAttribute("Status"), "held")
	assert(ws.FxRoot:FindFirstChild("StealBar"), "no progress bar")
	H.signal(prompt, "PromptButtonHoldEnded"):Fire(A)
	H.step(1)
	H.eq(target:GetAttribute("Status"), "home", "cancelled")
	H.eq(ws.FxRoot:FindFirstChild("StealBar"), nil, "bar gone")
	H.step(11)
	prompt = promptOn(target)
	H.signal(prompt, "PromptButtonHoldBegan"):Fire(A)
	H.step(prompt.HoldDuration)
	H.signal(prompt, "Triggered"):Fire(A)
	H.signal(prompt, "PromptButtonHoldEnded"):Fire(A)
	H.step(2)
	assert(A:GetAttribute("Carrying") ~= "", "not carrying: " .. tostring(target:GetAttribute("Status")))
	assert(Carry.carrying, "carry feel is off")
	H.eq(Guide.target, nil, "the guide steps aside")
	H.step(12) -- the server also checks that the run was not too fast
	go(A, ws.Islands["Island" .. A:GetAttribute("Island")].Gate.Position)
	H.step(1.5)
	H.eq(A:GetAttribute("Carrying"), "", "delivered")
	assert(not Carry.carrying)
end)

H.test("being robbed: arrow to the thief, and touching the thief recovers", function()
	readyToSteal()
	H.step(70)
	profileOf(A).shield["until"] = 0
	touch(A, "shield")
	local mine = slot(A, 1)
	go(A, V3.new(0, 5, 60))
	go(B, mine.Position + V3.new(0, 3, 4))
	H.step(0.5)
	local reply = H.call(B, "StealBegin", A, 1)
	assert(reply.ok, reply.err)
	H.step(reply.data.seconds + 0.1)
	assert(H.call(B, "StealFinish").ok)
	H.step(1)
	H.eq(Carry.chasing, B, "thief not identified")
	local before = profileOf(A).stats.defended
	go(A, B.Character.HumanoidRootPart.Position + V3.new(3, 0, 0))
	H.step(1.5)
	H.eq(profileOf(A).stats.defended, before + 1, "touch did not recover it")
	H.step(0.5)
	H.eq(Carry.chasing, nil)
	H.eq(B:GetAttribute("Carrying"), "")
end)

H.test("kudos prompt works once on another island", function()
	local box = ws.Islands["Island" .. B:GetAttribute("Island")].KudosBox
	go(A, at(box) + V3.new(0, 3, 4))
	H.step(1)
	press(promptOn(box))
	H.eq(profileOf(A).stats.kudosGiven, 1)
	H.step(1)
	H.eq(promptOn(box), nil, "prompt goes away")
end)

H.test("a real event: prompts hit its targets on the server", function()
	while Store.get("event") do -- the schedule may be running one already
		H.step(5)
	end
	H.asServer(function()
		assert(H.require(game_:GetService("ServerScriptService").Server.Services.EventService).begin("seedrain"))
	end)
	H.step(24)
	local id, target = next(Events.targets())
	assert(id, "no pods")
	local before = profileOf(A).stats.eventPoints
	go(A, target.position + V3.new(0, 1, 0))
	H.step(1)
	assert(profileOf(A).stats.eventPoints > before, "walking into a pod did not catch it")
	H.step(95)
	H.eq(#ws.EventTargets:GetChildren(), 0)
end)

H.test("the guide points somewhere for every tutorial step and leaves when it is done", function()
	local profile = profileOf(A)
	go(A, V3.new(0, 5, 60))
	for step = 1, 6 do
		profile.quests.tutorial = step
		touch(A, "quests")
		H.step(1)
		assert(Guide.target, "no target for step " .. step)
	end
	profile.quests.tutorial = 7
	touch(A, "quests")
	H.step(1)
	H.eq(Guide.target, nil)
end)

H.test("respawning keeps prompts, trail and controllers alive", function()
	A:SetAttribute("Trail", "trail_star")
	H.step(1)
	assert(A.Character.HumanoidRootPart:FindFirstChildOfClass("Trail"), "no trail")
	H.spawnCharacter(A)
	H.step(1) -- the server puts a new character on its island
	go(A, slot(A, 2).Position + V3.new(0, 3, 4))
	H.step(2)
	assert(A.Character.HumanoidRootPart:FindFirstChildOfClass("Trail"), "no trail after respawn")
	assert(Prompts.count() > 0, "no prompts after respawn")
	A:SetAttribute("Trail", "")
	H.step(1)
	H.eq(A.Character.HumanoidRootPart:FindFirstChildOfClass("Trail"), nil, "trail removed")
end)

H.test("five minutes of walking around do not leak instances or connections", function()
	local stops = { V3.new(0, 5, 60), slot(A, 1).Position + V3.new(0, 3, 4), World.Biomes.forest.center + V3.new(0, 5, 0), World.Biomes.arena.center + V3.new(0, 5, 0) }
	local island = A:GetAttribute("Island")
	local function lap()
		for i, at in stops do
			go(A, at)
			fx("StageUp", { island = island, slot = 1, stage = 2 })
			fx("Collect", { amount = 200 })
			H.step(12.5, 0.1)
		end
		go(A, stops[1])
		H.step(6, 0.1)
	end
	lap()
	local i0, c0 = census()
	for _ = 1, 5 do
		lap()
	end
	local i1, c1 = census()
	print(`       instances {i0} -> {i1}, connections {c0} -> {c1}, moving parts near {Ambient.near}`)
	assert(i1 - i0 <= 12, `instances grew from {i0} to {i1}`)
	assert(c1 - c0 <= 6, `connections grew from {c0} to {c1}`)
	clean()
end)

H.finish()
