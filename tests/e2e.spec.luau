-- The whole game as a new player lives it, on the built place, with the real server and two real clients
-- (Ana: Spanish, desktop. Bo: English, small phone). Only waiting is skipped, through K.skip, and it is listed at the end.
local K = require("./e2e_kit")
local H = K.H
local V3, V2 = H.roblox.Vector3, H.roblox.Vector2
K.boot()
local ws, tags = H.env.workspace, H.game:GetService("CollectionService")
local A = K.join(1, "Ana")
local B, Guide, Events
local World = H.require(H.game.ReplicatedStorage.Shared.Config.World)
local Quests = H.require(H.game.ReplicatedStorage.Shared.Config.Quests)
local Tempers = H.require(H.game.ReplicatedStorage.Shared.Config.Tempers)

local function island(p) return ws.Islands["Island" .. p:GetAttribute("Island")] end
local function slot(p, i) return island(p).Slots["Slot" .. i] end
local function tagged(tag, attribute, value, near)
	local best, d = nil, math.huge
	for _, i in tags:GetTagged(tag) do
		local at = (if i:IsA("Model") then i:GetPivot() else i.CFrame).Position
		if i:GetAttribute(attribute) == value and (not near or (at - near).Magnitude < d) then best, d = i, if near then (at - near).Magnitude else 0 end
	end
	return assert(best, `no {tag} {value} in the map`)
end
local function here(i) return (if i:IsA("Model") then i:GetPivot() else i.CFrame).Position end
local function near(a, b, d, what) assert(a and (a - b).Magnitude <= d, `{what}: {a} is not {b}`) end
local function pr(p) return K.profile(p) end
local function first(t) return (next(t)) end
local function count(t) local n = 0 for _ in t do n += 1 end return n end
-- The toast is on screen right now (compares the fixed start of its text).
local function sees(p, key)
	local row = K.client(p, function() return H.require(H.game.ReplicatedStorage.Shared.Locale.Server) end)[key]
	local text = string.match(row.es, "^[^{]*")
	for _, d in K.clients[p].gui:GetDescendants() do
		if d.Name == "Message" and (if text ~= "" then string.find(d.Text, text, 1, true) else true) then return true end
	end
	return false
end
-- Tutorial helpers: the arrow must exist, and following it must lead to the place where the step is done.
local function arrow(what, at, slack)
	H.step(0.7)
	assert(Guide.target, what .. ": no arrow")
	if at then near(Guide.target, at, slack or 1, what .. ": the arrow points elsewhere") end
	if (Guide.target - K.at(A)).Magnitude > 12 then
		local root, beam = K.mod(A, "Fx/Emit").root(), nil
		for _, c in root:GetChildren() do beam = beam or (if c:IsA("Beam") then c else nil) end
		assert(beam, what .. ": the arrow is not drawn")
	end
	return Guide.target
end
-- The step before `id` is over: it was paid by itself, there is nothing to claim. nil = the tutorial is finished.
local paid = 0
local function onto(id)
	H.step(0.5)
	local step = Quests.tutorial[pr(A).quests.tutorial]
	H.eq(step and step.id, id, "step of the tutorial")
	local done = 0
	for _, m in H.remoteLog[A] do if m.name == "Fx" and m.args[1] == "QuestDone" then done += 1 end end
	H.eq(done, paid + 1, "payments") paid = done
	assert(not K.has(A, "GoalClaim"), "a button to claim what is already paid")
	K.readAll(A)
end
local function walkIn(p, portal) -- walks into a portal and waits for the trip
	local from = K.at(p)
	K.walk(p, here(portal), 1)
	H.step(0.6)
	assert((K.at(p) - from).Magnitude > 200, "the portal did not take the player anywhere")
	H.step(0.5)
	K.follow(p)
end
-- Walks to the nearest object it may take, holds the prompt and has it in the hands.
local function pickNearest(p, wanted)
	local Drops = K.mod(p, "Controllers/DropController")
	for _ = 1, 75 do -- by chance everything in an area may have to be won for a minute
		local best, d, at = nil, math.huge, K.at(p)
		for _, node in H.game.ReplicatedStorage.Drops:GetChildren() do
			local spot, area = node:GetAttribute("Position"), node:GetAttribute("Area")
			local open = area == "lobby" or pr(p).biomes[area] == true
			local far = (spot - at).Magnitude
			local free = node:GetAttribute("Temper") == "" or node:GetAttribute("Won") == p.UserId -- the others have to be won first
			if open and free and far < math.min(d, 330) and node:GetAttribute("Expires") - ws:GetServerTimeNow() > far / 12 + 3 and (not wanted or wanted(node)) then best, d = node, far end
		end
		if not best then
			H.step(2)
			continue
		end
		local id, spot = best.Name, best:GetAttribute("Position")
		K.walk(p, spot, 4)
		H.step(0.5)
		for _, row in K.client(p, Drops.near, K.at(p), 22) do
			if row.drop.id == id and K.prompt(p, row.part, true) then
				local before = pr(p).stats.picked
				K.use(p, row.part)
				if pr(p).stats.picked > before then return spot end
			end
		end
	end
	error("nothing could be picked")
end
-- Follows the arrow, through the portals too, until it points at one of `list` (instances with a Position); returns that one.
local function followArrow(what, list, wanted)
	for _ = 1, 40 do
		local to = arrow(what)
		for _, node in list do
			if node.Parent and (node:GetAttribute("Position") - to).Magnitude < 8 and wanted(node) then return node end
		end
		local portal
		for _, one in tags:GetTagged("Portal") do if (here(one) - to).Magnitude < 14 then portal = one end end
		if portal then walkIn(A, portal) elseif (to - K.at(A)).Magnitude > 20 and K.path(K.at(A), to, 14) then K.walk(A, to, 14) else H.step(1) end
	end
	error(what .. ": the arrow leads nowhere")
end
-- Wins an entity that does not let itself be taken, the way a child would. false = it left or went out of reach.
local function tame(p, node)
	local kind = node:GetAttribute("Temper")
	local function won() return node.Parent and node:GetAttribute("Won") == p.UserId end
	for _ = 1, 30 do
		if won() then return true elseif not node.Parent then return false end
		local at = node:GetAttribute("Position")
		if kind == "sealed" then
			K.walk(p, at, 16)
			for i = 1, node:GetAttribute("Stones") do
				if won() or not node.Parent then break end
				K.walk(p, Tempers.stone(at, i, node:GetAttribute("Stones"), node:GetAttribute("Phase")), 2)
			end
		elseif kind == "restless" then
			K.walk(p, at, 5)
		else -- it looks around: closer while its eye is shut, still while it is open
			K.walk(p, at, Tempers.watching.sees + 3)
			for _ = 1, 400 do
				if won() or not node.Parent or node:GetAttribute("Position") ~= at then break end
				local open, left = Tempers.looking(ws:GetServerTimeNow(), node:GetAttribute("Phase"), node:GetAttribute("Tier"))
				if not open and left > 0.7 then
					local from = K.at(p)
					local way = (at - from) * V3.new(1, 0, 1)
					if way.Magnitude > 4 then K.walk(p, from + way.Unit * math.min(6, way.Magnitude - 3), 1) end
				else
					H.step(0.2)
				end
			end
		end
		H.step(0.5)
	end
	return won()
end
local function emptyHands(p) -- a jump that no walk could make
	local at = K.at(p)
	K.put(p, at + V3.new(0, 300, 0))
	H.step(0.6)
	K.put(p, at)
	H.step(0.6)
	H.eq(p:GetAttribute("Carrying"), "")
end
local function freeSlot(p)
	for i = 1, 24 do
		if island(p).Nests:FindFirstChild("Nest" .. i) and slot(p, i):GetAttribute("Uid") == "" then return i end
	end
	return nil
end
local function bringHome(p)
	local i = assert(freeSlot(p), "no free pedestal")
	K.walk(p, here(slot(p, i)), 6)
	H.step(0.4)
	assert(p:GetAttribute("Carrying") ~= "", "lost on the way home")
	K.use(p, slot(p, i))
	assert(slot(p, i):GetAttribute("Uid") ~= "", "not placed")
	return i
end
local started = H.now

H.test("the place holds the whole game: every script of src and the settings the code relies on", function()
	local P, n = K.place(), 0
	local function same(a, b, path)
		for _, k in b:GetChildren() do
			if H.raw[k].source then
				local twin = assert(a:FindFirstChild(k.Name), path .. "/" .. k.Name .. " is not in the place")
				assert((twin :: any).Source == H.raw[k].source, k.Name .. " differs")
				n += 1
			end
			if #k:GetChildren() > 0 then same(assert(a:FindFirstChild(k.Name), k.Name), k, path .. "/" .. k.Name) end
		end
	end
	same(P:GetService("ServerScriptService").Server, H.game:GetService("ServerScriptService").Server, "Server")
	same(P:GetService("ReplicatedStorage").Shared, H.game:GetService("ReplicatedStorage").Shared, "Shared")
	same(P:GetService("StarterPlayer").StarterPlayerScripts.Client, K.clients[A].source, "Client")
	assert(n > 90, "scripts " .. n)
	H.eq(P:GetService("Workspace").StreamingEnabled, true)
end)

H.test("a new player starts on their island, protected, with an object and a goal", function()
	near(K.at(A), here(island(A).SpawnPad), 6, "spawn")
	Guide = K.mod(A, "Controllers/GuideController")
	Events = K.mod(A, "Controllers/EventController")
	H.eq(A:GetAttribute("Protected"), true)
	H.eq(slot(A, 1):GetAttribute("Species"), "Rootshade")
	assert(K.has(A, "GoalText") and K.text(A, "GoalText") ~= "", "no goal on screen")
	assert(K.mod(A, "Controllers/CreatureController").getModel(A:GetAttribute("Island"), 1), "the object is not drawn")
	K.clean()
end)
H.test("tutorial 1: the arrow leads to the entity waiting at the door, and it is picked up", function()
	local target = arrow("t_pick")
	H.eq(K.client(A, K.mod(A, "Fx/Where").zone, target), "home")
	near(pickNearest(A), target, 25, "the arrow and the nearest object")
	assert(A:GetAttribute("Carrying") ~= "", "hands empty")
	assert(K.has(A, "FoundCard"), "nothing says what it is")
	onto("t_place")
end)
H.test("tutorial 2: carried home and put on a pedestal, it earns", function()
	H.step(0.7)
	local income = K.mod(A, "Store").get("income")
	H.eq(bringHome(A), 2)
	assert(K.mod(A, "Store").get("income") > income, "it earns nothing")
	onto("t_collect")
end)
H.test("tutorial 3: collect", function()
	K.walk(A, arrow("t_collect", here(island(A).CollectPad)), 2)
	H.step(4)
	H.eq(pr(A).stats.collected >= 1, true, "the pad did not pay")
	onto("t_level")
end)
H.test("tutorial 4: level up at the pedestal", function()
	K.walk(A, arrow("t_level", here(slot(A, 1))), 6)
	H.step(0.4)
	K.use(A, slot(A, 1))
	H.eq(slot(A, 1):GetAttribute("Level"), 2)
	onto("t_dash")
	print(`       first object placed, collected and levelled up {math.floor(H.now - started)} s after joining`)
end)
H.test("tutorial 5: the first power, already learned, with its button", function()
	assert(A:GetAttribute("Level") >= 2, "Dash is not learned yet")
	H.step(0.7) H.eq(Guide.target, nil, "there is nowhere to go for this one")
	K.walk(A, here(island(A).SpawnPad), 2) -- against a wall it does nothing
	H.signal(assert(K.find(A, "Power_dash"), "no button"), "InputBegan"):Fire({ UserInputType = H.env.Enum.UserInputType.MouseButton1 }) -- it acts on touch, not on release
	H.step(1) K.follow(A)
	H.eq(pr(A).stats.powers, 1)
	onto("t_chest")
end)
H.test("tutorial 6: the arrow leads to a chest, and it is opened", function()
	for _ = 1, 5 do
		local chest = followArrow("t_chest", H.game.ReplicatedStorage.Secrets:GetChildren(), function() return true end)
		K.walk(A, chest:GetAttribute("Position"), 5)
		H.step(0.6)
		local spot
		for prompt, owner in K.prompts do
			local parent = H.raw[prompt].parent
			if owner == A and parent and prompt.Enabled ~= false and (parent.WorldPosition - chest:GetAttribute("Position")).Magnitude < 5 then spot = parent end
		end
		assert(spot, "no prompt on the chest")
		K.use(A, spot)
		if pr(A).stats.chests > 0 then break end
	end
	H.eq(pr(A).stats.chests, 1)
	onto("t_tame")
end)
H.test("tutorial 7: the arrow leads to an entity with a temper, and it is won", function()
	local tries, kind = 0, nil
	while pr(A).stats.tamed == 0 do
		tries += 1 assert(tries <= 8, "it cannot be won")
		local node = followArrow("t_tame", H.game.ReplicatedStorage.Drops:GetChildren(), function(d) return d:GetAttribute("Temper") ~= "" end)
		kind = node:GetAttribute("Temper")
		tame(A, node)
	end
	print(`       won a {kind} one at try {tries}, {math.floor(H.now - started)} s after joining`)
	onto("t_land")
end)
H.test("tutorial 8: the first piece of land, at the board", function()
	if World.zoneAt(K.at(A)) ~= "home" then
		pickNearest(A, function(node) return node:GetAttribute("Won") == A.UserId end)
		K.put(A, here(island(A).SpawnPad) + V3.new(0, 3, 0)) -- the way back is walked in other tests
		H.step(1)
	end
	local waited = 0
	while pr(A).coins < 500 and waited < 240 do
		K.walk(A, here(island(A).CollectPad), 2)
		H.step(10, 0.5) waited += 10
	end
	print(`       {waited} s of waiting for the land with an income of {string.format("%.1f", K.mod(A, "Store").get("income"))}/s`)
	K.walk(A, arrow("t_land", here(island(A).UpgradeBoard)), 6)
	H.step(0.4)
	K.use(A, island(A).UpgradeBoard)
	K.readAll(A)
	H.eq(#island(A).Nests:GetChildren(), 6)
	K.press(A, "BuyLand1")
	K.shut(A)
	H.step(0.5)
	H.eq(#island(A).Nests:GetChildren(), 10, "pedestals")
	onto(nil)
	H.eq(pr(A).quests.tutorial, #Quests.tutorial + 1)
	H.step(3)
	assert(pr(A).task.id ~= "", "no job after the tutorial")
	assert(K.has(A, "GoalText") and K.text(A, "GoalText") ~= "", "the job is not on screen")
	print(`       tutorial finished {math.floor(H.now - started)} s after joining`)
	K.clean()
end)

H.test("an upgrade is bought at the board and the island changes", function()
	K.skip("coins for upgrades", A, function(p) p.coins = 1e5 end, "coins")
	K.walk(A, here(island(A).UpgradeBoard), 6)
	K.use(A, island(A).UpgradeBoard)
	K.readAll(A)
	local lands = #island(A).Lands:GetChildren()
	K.press(A, "BuyLand2")
	K.press(A, "Tab_capacity")
	K.press(A, "Buy_hands")
	K.press(A, "Tab_production")
	for _ = 1, 10 do K.press(A, "Buy_tree") H.step(0.3) end
	K.shut(A)
	H.step(0.5)
	H.eq(#island(A).Nests:GetChildren(), 14, "pedestals on the plot")
	H.eq(#island(A).Lands:GetChildren(), lands + 1, "the new land is there")
	H.eq(pr(A).upgrades.tree, 10)
	assert(island(A).WorldTree:FindFirstChild("WorldTree2"), "the World Tree did not grow")
	K.ground = nil -- new land, new ground
end)
H.test("the desert opens, its objects and rune work, and the forest rune too", function()
	K.skip("50000 coins and 6 discoveries for the desert", A, function(p) p.coins, p.stats.discovered = 50000 + p.coins, 6 end, "coins", "stats")
	K.press(A, "Open_map")
	K.readAll(A)
	K.press(A, "Area_desert")
	H.eq(pr(A).biomes.desert, true)
	H.step(4) -- the name of the new land takes the screen, then the map comes back
	K.press(A, "Area_desert")
	K.shut(A)
	near(K.at(A) * V3.new(1, 0, 1), V3.new(1100, 0, 0), 330, "desert")
	K.follow(A)
	pickNearest(A)
	K.press(A, "Open_map") K.press(A, "Tab_worlds") K.press(A, "Go_home") K.shut(A)
	assert(sees(A, "err_carry_walk"), "nothing explains that what you carry goes home on foot")
	emptyHands(A)
	K.put(A, World.Biomes.desert.center + V3.new(0, 4, 100))
	-- the sun rune lies behind both walls: open them on foot
	K.skip("coins for the two desert areas", A, function(p) p.coins += 1800000 end, "coins")
	for i, id in { "desert2", "desert3" } do
		K.walk(A, World.Biomes.desert.center + V3.new(0, 0, World.AREA_Z[i] + 9), 6)
		H.step(0.6)
		local wall = K.client(A, K.mod(A, "Fx/AreaWalls").near, K.at(A), 22)[1]
		assert(wall and wall.area.id == id, "no wall before " .. id)
		K.use(A, wall.at)
		H.eq(pr(A).biomes[id], true)
		H.step(1.2)
		K.ground = nil -- the kit remembers solid parts; this wall is gone
	end
	for _, id in { "desert", "forest" } do
		if id == "forest" then
			H.step(3)
			K.press(A, "Open_map") K.press(A, "Tab_worlds") K.press(A, "Go_forest") K.shut(A)
			K.follow(A)
		end
		local rune = tagged("Rune", "RuneId", id)
		K.walk(A, here(rune), 5)
		K.use(A, rune)
		H.eq(pr(A).runes[id], true, id .. " rune")
	end
	H.eq(pr(A).biomes.secret, nil)
	K.clean()
end)
H.test("every panel and tab opens in play, and quests and achievements pay when claimed", function()
	local UI = K.mod(A, "UI")
	for _, id in { "nest", "bag", "codex", "quests", "shop", "cosmetics", "robux", "upgrades", "map", "players", "boards", "rebirth", "settings" } do
		K.client(A, UI.open, id, { slot = 1 })
		H.step(0.4)
		assert(K.has(A, "Window"), id)
		assert(K.readAll(A) > 0)
		for _, d in K.clients[A].gui:GetDescendants() do
			if string.sub(d.Name, 1, 4) == "Tab_" and K.has(A, d.Name) then K.press(A, d.Name) K.readAll(A) break end
		end
		K.shut(A)
	end
	local gems = pr(A).gems -- the gift of the day waits in the panel of quests
	K.press(A, "Open_quests") K.press(A, "Tab_gift") K.press(A, "Choose_gems") K.readAll(A) K.shut(A)
	assert(pr(A).gems > gems and pr(A).gift > 0, "the gift")
	for _, group in { "daily", "weekly" } do
		local list = pr(A).quests[group].list
		H.eq(#list, if group == "daily" then 3 else 2)
		for _, row in list do
			for _, q in Quests[group] do
				if q.id == row.id then K.skip("progress of quest " .. q.id, A, function(p) p.stats[q.stat] = math.max(p.stats[q.stat], row.base + q.goal) end, "stats") end
			end
			K.press(A, "Open_quests")
			K.press(A, "Tab_" .. group)
			local coins = pr(A).coins
			K.press(A, "Claim_" .. row.id)
			H.eq(row.claimed, true)
			assert(pr(A).coins > coins, row.id)
			K.shut(A)
		end
	end
	if pr(A).stats.picked < 25 then K.skip("25 picked for the first achievement", A, function(p) p.stats.picked = 25 end, "stats") end
	K.press(A, "Open_quests")
	K.press(A, "Tab_achievements")
	local gems = pr(A).gems
	K.press(A, "Claim_a_pick")
	assert(pr(A).gems > gems, "achievement")
	K.shut(A)
	K.clean()
end)

local function travelMap(p, button)
	K.shut(p)
	H.step(3)
	K.press(p, "Open_map")
	K.press(p, if string.sub(button, 1, 3) == "Go_" then "Tab_worlds" else "Tab_players")
	K.readAll(p)
	K.press(p, button)
	K.shut(p)
	K.follow(p)
	H.step(0.5)
end
local function lift(target) -- Bo holds the prompt until the object is up
	K.walk(B, here(target), 7)
	H.step(0.5)
	K.use(B, target)
	H.step(1.5)
	assert(B:GetAttribute("Carrying") ~= "", "not carrying: " .. tostring(target:GetAttribute("Status")))
end
H.test("a second player visits; a new player cannot be robbed; the first theft ends with a tag", function()
	B = K.join(2, "Bo", { locale = "en-us", size = V2.new(667, 375) })
	travelMap(B, "Visit_1")
	near(K.at(B), here(island(A).Gate), 12, "visit")
	K.walk(B, here(slot(A, 1)), 7)
	H.step(0.5)
	H.eq(K.prompt(B, slot(A, 1), true), nil, "steal prompt on a protected player")
	for _, p in { A, B } do K.skip("30 min of play time before stealing and trading", p, function(x) x.stats.playtime = 1800 end, "stats") end
	travelMap(A, "Go_home")
	H.step(100, 0.5) -- the join shield of both
	lift(slot(A, 1))
	H.eq(slot(A, 1):GetAttribute("Status"), "away")
	assert(K.has(A, "AlarmText"), "no alarm for the owner")
	assert(K.has(B, "CarryTime"), "no timer for the thief")
	K.readAll(A) K.readAll(B)
	K.walk(A, K.at(B), 7.5)
	if B:GetAttribute("Carrying") ~= "" then K.press(A, "Tag") end
	H.eq(B:GetAttribute("Carrying"), "")
	H.eq(slot(A, 1):GetAttribute("Status"), "home")
	H.eq(pr(A).stats.defended >= 1, true)
	K.clean()
end)
H.test("the second theft is delivered: an echo, coins, and the victim is paid when it comes back", function()
	H.step(425, 0.5) -- real cooldown of the same thief on the same victim
	local objects, coins, owned = count(pr(B).creatures), pr(B).coins, count(pr(A).creatures)
	local at, Species = nil, H.require(H.game.ReplicatedStorage.Shared.Config.Species) -- a kind Bo does not have yet
	for i = 2, 6 do
		local row = Species.byId[slot(A, i):GetAttribute("Species")]
		if row and row.id ~= "Rootshade" and (row.rarity == "Common" or row.rarity == "Uncommon") then at = i end
	end
	assert(at, "nothing to steal")
	local species = slot(A, at):GetAttribute("Species")
	travelMap(A, "Go_desert") -- an owner standing there would tag by touch
	travelMap(B, "Visit_1")
	lift(slot(A, at))
	local _, spent = K.walk(B, here(island(B).Gate), 3)
	H.step(0.5)
	print(`       ran home in {math.floor(spent)} s of the 75 s allowed`)
	H.eq(B:GetAttribute("Carrying"), "")
	H.eq(count(pr(B).creatures), objects + 1, "echo")
	local echo
	for _, o in pr(B).creatures do echo = if o.echo then o else echo end
	assert(echo, "no echo")
	H.eq(echo.species, species) H.eq(echo.level, 1)
	assert(pr(B).coins > coins, "bounty")
	H.eq(count(pr(A).creatures), owned, "the owner still has it")
	K.shut(B)
	travelMap(A, "Go_home")
	K.walk(A, here(slot(A, at)), 7)
	K.use(A, slot(A, at))
	assert(K.has(A, "AwayTime"), "the nest does not say when it returns")
	K.readAll(A)
	K.shut(A)
	coins = pr(A).coins
	H.step(185, 0.5)
	H.eq(slot(A, at):GetAttribute("Status"), "home")
	assert(pr(A).coins > coins, "compensation")
	K.clean()
end)
H.test("a raised shield stops the thief", function()
	H.step(20, 0.5)
	local index = A:GetAttribute("Island")
	K.press(A, "Shield")
	assert(ws.Islands["Island" .. index]:GetAttribute("ShieldUntil") > H.epoch + H.now + 50, "no shield")
	H.step(2)
	local dome = 1
	for _, d in island(A).Shield:GetDescendants() do if d:IsA("BasePart") then dome = math.min(dome, d.Transparency) end end
	assert(dome < 0.95, "the dome is not seen")
	travelMap(B, "Visit_1")
	K.walk(B, here(slot(A, 1)), 7)
	H.step(0.5)
	H.eq(K.prompt(B, slot(A, 1), true), nil, "steal prompt through a shield")
	K.clean()
end)
H.test("a trade between two players, done with the buttons", function()
	travelMap(B, "Go_home")
	local uids = {}
	for _, p in { A, B } do
		K.walk(p, here(slot(p, 1)), 7)
		uids[p] = slot(p, 1):GetAttribute("Uid")
		H.step(0.4)
		K.use(p, slot(p, 1), nil, true)
		K.press(p, "ToStorage")
		K.shut(p)
	end
	K.press(A, "Open_map") K.press(A, "Tab_players") K.press(A, "Trade_2")
	K.shut(A)
	K.press(B, "TradeYes")
	assert(K.has(A, "TradeReady") and K.has(B, "TradeReady"), "the trade window did not open for both")
	K.press(A, "Pick_" .. uids[A])
	K.press(B, "Pick_" .. uids[B])
	K.readAll(A) K.readAll(B)
	K.press(A, "TradeReady")
	K.press(B, "TradeReady")
	H.step(8)
	assert(pr(A).creatures[uids[B]] and pr(B).creatures[uids[A]], "not swapped")
	assert(not pr(A).creatures[uids[A]] and not pr(B).creatures[uids[B]], "copied")
	assert(not K.has(A, "TradeReady"), "the window stays open")
	K.shut(A) K.shut(B)
	K.clean()
end)

local function event(id, play)
	while K.mod(A, "Store").get("event") do H.step(5, 0.5) end
	H.asServer(function() assert(K.server("Services/EventService").begin(id), id .. " did not start") end)
	H.step(1)
	assert(K.has(A, "EventTitle"), "no banner")
	K.readAll(A) K.readAll(B)
	H.step(2)
	K.press(A, "EventGo")
	K.follow(A)
	H.step(22)
	local coins, points = pr(A).coins, pr(A).stats.eventPoints
	for _ = 1, 60 do
		if not K.mod(A, "Store").get("event") then break end
		local best, d = nil, math.huge
		for _, t in Events.targets() do
			local far = (t.position - K.at(A)).Magnitude
			if far < d then best, d = t, far end
		end
		if best then
			K.walk(A, best.position, play.reach)
			H.step(0.2)
			for _ = 1, play.hits do
				local prompt = if best.part.Parent then K.prompt(A, best.part, true) else nil
				if not prompt then break end
				H.signal(prompt, "Triggered"):Fire(A)
				H.step(0.35)
			end
		elseif play.pick then
			local Drops = K.server("Services/DropService")
			pickNearest(A, function(node) local d = Drops.get(node.Name) return d ~= nil and d.event == id end)
			emptyHands(A)
		else
			H.step(1)
		end
		if not play.toTheEnd and pr(A).stats.eventPoints - points >= play.goal then break end
	end
	K.readAll(A)
	assert(pr(A).stats.eventPoints - points >= play.goal, `{id}: only {pr(A).stats.eventPoints - points} hits`)
	for _ = 1, 40 do
		if not K.mod(A, "Store").get("event") then break end
		H.step(5, 0.5)
	end
	H.eq(K.mod(A, "Store").get("event"), nil, "event over")
	assert(pr(A).coins > coins, id .. " did not pay")
	H.step(2)
	H.eq(next(Events.targets()), nil)
	K.shut(A)
	K.clean()
end
H.test("event: rain of objects on the plaza", function() event("rain", { pick = true, goal = 2 }) end)
H.test("event: meteors", function() event("meteor", { reach = 12, hits = 4, goal = 8 }) end)
H.test("event: wisp invasion", function() event("invasion", { reach = 12, hits = 1, goal = 6 }) end)
H.test("event: the giant leaves its hoard", function()
	event("boss", { reach = 30, hits = 10, goal = 10, toTheEnd = true })
end)

H.test("two hours later on another server: everything is there, plus offline earnings", function()
	travelMap(A, "Go_home")
	local was = pr(A)
	local coins, owned, index = was.coins, {}, 0
	for uid, c in was.creatures do owned[uid] = `{c.species}|{c.level}` end
	assert(next(was.slots), "somebody must be working")
	H.removePlayer(A)
	H.removePlayer(B)
	H.step(3)
	K.clean()
	H.now += 7200
	K.boot({ keepStores = true, jobId = "job-2" })
	ws, tags = H.env.workspace, H.game:GetService("CollectionService")
	A = K.join(1, "Ana")
	local now = pr(A)
	assert(now ~= was, "a fresh copy")
	assert(now.coins > coins, `offline earnings: {coins} -> {now.coins}`)
	assert(sees(A, "toast_welcome_back"), "no welcome back message")
	for uid, c in now.creatures do H.eq(`{c.species}|{c.level}`, owned[uid], "object") index += 1 end
	H.eq(index, count(owned))
	H.eq(now.quests.tutorial, #Quests.tutorial + 1)
	H.eq(now.upgrades.tree, 10)
	H.eq(now.biomes.desert, true)
	H.eq(now.runes.forest and now.runes.desert, true)
	H.eq(#island(A).Nests:GetChildren(), 14, "pedestals")
	H.step(1)
	assert(now.task.id ~= "" and K.text(A, "GoalText") ~= "", "the job goes on")
	K.readAll(A)
	K.clean()
end)
H.test("no missing, half translated or raw text in Spanish or English in all of the above", function()
	H.eq(K.badTexts(), "")
	print(`       {count(K.keys)} different texts were shown`)
	assert(count(K.keys) > 150)
end)
local list = {}
for _, why in K.skipped do list[why] = true end
print("  skipped waiting:")
for why in list do print("    " .. why) end
H.finish()
