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
local function claim(id, step)
	assert(K.has(A, "GoalClaim"), id .. " is done but cannot be claimed")
	local coins = pr(A).coins
	K.press(A, "GoalClaim")
	H.eq(pr(A).quests.tutorial, step, id .. " claimed")
	assert(pr(A).coins > coins, id .. " pays")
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
local function gatherNearest(p)
	local Fruit, Where = K.mod(p, "Fx/Fruit"), K.mod(p, "Fx/Where")
	local best, d = nil, math.huge
	for _, n in tags:GetTagged("ResourceNode") do
		local far = (here(n) - K.at(p)).Magnitude
		local zone = K.client(p, Where.zone, here(n))
		if far < d and pr(p).biomes[World.areaAt(zone, here(n))] and K.client(p, Fruit.ready, n) then best, d = n, far end
	end
	K.walk(p, here(best), 7)
	local before = pr(p).stats.gathered
	K.use(p, best)
	assert(pr(p).stats.gathered > before, "nothing gathered from " .. best:GetFullName())
	return best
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

H.test("a new player starts on their island, protected, with a Wildling and a goal", function()
	near(K.at(A), here(island(A).SpawnPad), 6, "spawn")
	Guide = K.mod(A, "Controllers/GuideController")
	Events = K.mod(A, "Controllers/EventController")
	H.eq(A:GetAttribute("Protected"), true)
	H.eq(slot(A, 1):GetAttribute("Species"), "Mossbun")
	assert(K.has(A, "GoalText") and K.text(A, "GoalText") ~= "", "no goal on screen")
	assert(K.mod(A, "Controllers/CreatureController").getModel(A:GetAttribute("Island"), 1), "the Wildling is not drawn")
	K.clean()
end)
H.test("tutorial 1: feed", function()
	K.walk(A, arrow("t_feed", here(slot(A, 1))), 7)
	K.use(A, slot(A, 1))
	K.press(A, "Feed_berry")
	H.eq(pr(A).stats.fed, 5)
	K.readAll(A)
	K.shut(A)
	claim("t_feed", 2)
end)
H.test("tutorial 2: collect", function()
	K.walk(A, arrow("t_collect", here(island(A).CollectPad)), 2)
	H.step(4)
	H.eq(pr(A).stats.collected >= 1, true, "the pad did not pay")
	claim("t_collect", 3)
end)
H.test("tutorial 3: find an egg in the woods and put it in a nest", function()
	walkIn(A, tagged("Portal", "To", "forest", arrow("t_plant, portal")))
	K.walk(A, arrow("t_plant, egg"), 3)
	H.step(0.5)
	local uid = first(pr(A).seeds)
	assert(uid, "no egg picked")
	K.readAll(A)
	walkIn(A, tagged("Portal", "To", "lobby", arrow("t_plant, way out")))
	K.walk(A, arrow("t_plant, nest", here(slot(A, 2))), 7)
	K.use(A, slot(A, 2))
	K.readAll(A)
	K.press(A, "Go_" .. uid)
	K.shut(A)
	H.eq(slot(A, 2):GetAttribute("Uid"), uid)
	claim("t_plant", 4)
end)
H.test("tutorial 4: through the portal to the forest and gather", function()
	local portal = tagged("Portal", "To", "forest")
	arrow("t_gather, portal", here(portal))
	walkIn(A, portal)
	H.eq(K.client(A, K.mod(A, "Fx/Where").zone, K.at(A)), "forest")
	for _ = 1, 12 do
		if pr(A).stats.gathered >= 10 then break end
		local target = arrow("t_gather, bush")
		near(here(gatherNearest(A)), target, 6, "the arrow and the nearest ripe plant")
	end
	claim("t_gather", 5)
end)
H.test("tutorial 5: back home and raise an adult", function()
	walkIn(A, tagged("Portal", "To", "lobby", arrow("t_adult, way out")))
	K.walk(A, arrow("t_adult, nest", here(slot(A, 1)), 25), 7)
	K.use(A, slot(A, 1))
	for _ = 1, 10 do
		if pr(A).stats.adults >= 1 or not K.enabled(K.find(A, "Feed_berry")) then break end
		K.press(A, "Feed_berry")
	end
	K.readAll(A)
	K.shut(A)
	local waited = 0
	while pr(A).stats.adults < 1 and waited < 240 do H.step(5, 0.5) waited += 5 end
	print(`       adult after {waited} s of waiting; amber sap {pr(A).items.amberSap or 0}/3, coins {math.floor(pr(A).coins)}/250`)
	K.shut(A)
	claim("t_adult", 6)
end)
H.test("tutorial 6: get what the evolution costs and evolve", function()
	arrow("t_evolve")
	local trips = 0
	while (pr(A).items.amberSap or 0) < 3 or pr(A).coins < 250 do
		trips += 1
		assert(trips < 40, "the materials never came")
		if (pr(A).items.amberSap or 0) < 3 then
			if K.client(A, K.mod(A, "Fx/Where").zone, K.at(A)) ~= "forest" then K.walk(A, here(tagged("Portal", "To", "forest")), 1) H.step(1) end
			if K.server("Profiles").capacity(pr(A)) - 4 < (pr(A).items.berry or 0) + (pr(A).items.glowcap or 0) + (pr(A).items.honeymelon or 0) then
				K.press(A, "Open_shop") K.press(A, "Tab_sell") K.press(A, "SellAll_berry") K.shut(A)
			end
			gatherNearest(A)
		else
			K.press(A, "Open_shop")
			K.press(A, "Tab_sell")
			for _, food in { "berry", "glowcap", "honeymelon" } do
				if (pr(A).items[food] or 0) > 0 and pr(A).coins < 250 then K.press(A, "SellAll_" .. food) end
			end
			K.readAll(A)
			K.shut(A)
			H.step(20)
			if pr(A).coins < 250 and pr(A).pot >= 1 then
				K.press(A, "Open_map") K.press(A, "Tab_worlds") K.press(A, "Go_home") K.shut(A)
				K.walk(A, here(island(A).CollectPad), 2)
				H.step(2)
			end
		end
	end
	K.shut(A)
	K.press(A, "Open_map")
	K.press(A, "Tab_worlds")
	K.press(A, "Go_home")
	K.shut(A)
	near(K.at(A), here(island(A).SpawnPad), 8, "home by map")
	K.walk(A, arrow("t_evolve, nest", here(slot(A, 1)), 25), 7)
	local which = if slot(A, 1):GetAttribute("Stage") == 3 then 1 else 2
	K.use(A, slot(A, which))
	K.press(A, "Evolve")
	H.step(1)
	K.readAll(A)
	K.shut(A)
	H.eq(slot(A, which):GetAttribute("Stage"), 4)
	claim("t_evolve", 7)
	H.step(1)
	H.eq(Guide.target, nil, "the arrow leaves with the tutorial")
	print(`       tutorial finished {math.floor(H.now - started)} s after joining, {trips} extra stops for materials`)
	K.clean()
end)

H.test("an upgrade is bought at the board and the island changes", function()
	K.skip("coins for upgrades", A, function(p) p.coins = 1e5 end, "coins")
	K.walk(A, here(island(A).UpgradeBoard), 6)
	K.use(A, island(A).UpgradeBoard)
	K.readAll(A)
	H.eq(#island(A).Nests:GetChildren(), 4)
	local tree = #island(A).WorldTree:GetDescendants()
	K.press(A, "Buy_slots")
	for _ = 1, 10 do K.press(A, "Buy_tree") H.step(0.3) end
	K.shut(A)
	H.eq(#island(A).Nests:GetChildren(), 5, "nests on the island")
	H.eq(pr(A).upgrades.tree, 10)
	assert(#island(A).WorldTree:GetDescendants() > tree, "the World Tree did not grow")
end)
H.test("the desert opens, its plants and rune work, and the forest rune too", function()
	K.skip("6000 coins and 4 discoveries for the desert", A, function(p) p.coins, p.stats.discovered = 6000 + p.coins, 4 end, "coins", "stats")
	K.press(A, "Open_map")
	K.readAll(A)
	K.press(A, "Area_desert")
	H.eq(pr(A).biomes.desert, true)
	H.step(1)
	K.press(A, "Area_desert")
	K.shut(A)
	near(K.at(A) * V3.new(1, 0, 1), V3.new(1100, 0, 0), 330, "desert")
	K.follow(A)
	gatherNearest(A)
	-- the sun rune lies behind both walls: open them on foot
	K.skip("coins for the two desert areas", A, function(p) p.coins += 115000 end, "coins")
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
	for _, id in { "nest", "bag", "codex", "quests", "market", "cosmetics", "robux", "upgrades", "map", "players", "boards", "altar", "settings" } do
		K.client(A, UI.open, id, { slot = 1 })
		H.step(0.4)
		assert(K.has(A, "Window"), id)
		assert(K.readAll(A) > 0)
		for _, d in K.clients[A].gui:GetDescendants() do
			if string.sub(d.Name, 1, 4) == "Tab_" and K.has(A, d.Name) then K.press(A, d.Name) K.readAll(A) break end
		end
		K.shut(A)
	end
	local Quests = H.require(H.game.ReplicatedStorage.Shared.Config.Quests)
	for _, group in { "daily", "weekly" } do
		local list = pr(A).quests[group].list
		H.eq(#list, if group == "daily" then 3 else 2)
		for _, row in list do
			for _, q in Quests[group] do
				if q.id == row.id then K.skip("progress of quest " .. q.id, A, function(p) p.stats[q.stat] = math.max(p.stats[q.stat], row.base + q.goal) end, "stats") end
			end
			K.press(A, "Open_quests")
			if group == "weekly" then K.press(A, "Tab_weekly") end
			local coins = pr(A).coins
			K.press(A, "Claim_" .. row.id)
			H.eq(row.claimed, true)
			assert(pr(A).coins > coins, row.id)
			K.shut(A)
		end
	end
	if pr(A).stats.gathered < 50 then K.skip("50 gathered for the first achievement", A, function(p) p.stats.gathered = 50 end, "stats") end
	K.press(A, "Open_quests")
	K.press(A, "Tab_achievements")
	local gems = pr(A).gems
	K.press(A, "Claim_a_gather")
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
local function lift(target) -- Bo holds the prompt until the Wildling is up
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
H.test("the second theft is delivered: echo seed, coins, and the victim is paid when it walks home", function()
	H.step(425, 0.5) -- real cooldown of the same thief on the same victim
	local seeds, coins, owned = count(pr(B).seeds), pr(B).coins, count(pr(A).creatures)
	travelMap(A, "Go_desert") -- an owner standing there would tag by touch
	travelMap(B, "Visit_1")
	lift(slot(A, 1))
	local _, spent = K.walk(B, here(island(B).Gate), 3)
	H.step(0.5)
	print(`       ran home in {math.floor(spent)} s of the 75 s allowed`)
	H.eq(B:GetAttribute("Carrying"), "")
	H.eq(count(pr(B).seeds), seeds + 1, "echo seed")
	local _, echo = next(pr(B).seeds)
	H.eq(echo.species, "Mossbun") H.eq(echo.wild, true)
	assert(pr(B).coins > coins, "bounty")
	H.eq(count(pr(A).creatures), owned, "the owner still has it")
	K.shut(B)
	travelMap(A, "Go_home")
	K.walk(A, here(slot(A, 1)), 7)
	K.use(A, slot(A, 1))
	assert(K.has(A, "AwayTime"), "the nest does not say when it returns")
	K.readAll(A)
	K.shut(A)
	coins = pr(A).coins
	H.step(185, 0.5)
	H.eq(slot(A, 1):GetAttribute("Status"), "home")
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
		K.use(p, slot(p, 1))
		K.press(p, "ToDen")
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
	local coins, points, shards = pr(A).coins, pr(A).stats.eventPoints, pr(A).items.starShard or 0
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
	assert(pr(A).coins > coins and (pr(A).items.starShard or 0) > shards, id .. " did not pay")
	H.step(2)
	H.eq(next(Events.targets()), nil)
	K.shut(A)
	K.clean()
end
H.test("event: seed rain", function() event("seedrain", { reach = 3, hits = 1, goal = 6 }) end)
H.test("event: meteors", function() event("meteor", { reach = 12, hits = 4, goal = 8 }) end)
H.test("event: wisp invasion", function() event("invasion", { reach = 12, hits = 1, goal = 6 }) end)
H.test("event: the giant, calmed with food", function()
	K.skip("food for the giant", A, function(p) p.items = { honeymelon = 40 } end, "items")
	event("boss", { reach = 30, hits = 10, goal = 10, toTheEnd = true })
end)

H.test("two hours later on another server: everything is there, plus offline earnings", function()
	travelMap(A, "Go_home")
	local was = pr(A)
	local coins, owned, index = was.coins, {}, 0
	for uid, c in was.creatures do owned[uid] = `{c.species}|{c.form}` end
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
	for uid, c in now.creatures do H.eq(`{c.species}|{c.form}`, owned[uid], "Wildling") index += 1 end
	H.eq(index, count(owned))
	H.eq(now.quests.tutorial, 7)
	H.eq(now.upgrades.tree, 10)
	H.eq(now.biomes.desert, true)
	H.eq(now.runes.forest and now.runes.desert, true)
	H.eq(#island(A).Nests:GetChildren(), 5, "nests")
	H.step(1)
	H.eq(K.mod(A, "Controllers/GuideController").target, nil)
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
