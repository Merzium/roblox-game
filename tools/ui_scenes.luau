-- Prints one JSON line { name, tree } per scene for tools/ui_render.mjs.
--   lune run tools/ui_scenes <w> <h> <topbarRight> <lang> [filter]
local process, serde, stdio = require("@lune/process"), require("@lune/serde"), require("@lune/stdio")
local F = require("./ui_fixture")
local tree = require("./ui_tree")
local H, R = F.H, F.H.roblox
local w, h, top, lang, filter = tonumber(process.args[1]), tonumber(process.args[2]), tonumber(process.args[3]), process.args[4], process.args[5] or ""

local function scene(name, setup, o)
	local wanted = false
	for _, part in string.split(filter, "|") do wanted = wanted or string.find(name, part) ~= nil end
	if not wanted then return end
	o = o or {}
	o.w, o.h, o.top, o.lang = w, h, top, lang
	F.boot(o)
	setup()
	if #H.errors > 0 then
		stdio.ewrite(name .. "\n" .. table.concat(H.errors, "\n") .. "\n")
		process.exit(1)
	end
	stdio.write(serde.encode("json", { name = name, tree = tree(H, F.gui) }) .. "\n")
end

local function great(rarity) -- first species of a rarity
	for _, s in H.require(H.game.ReplicatedStorage.Shared.Config.Species).list do
		if s.rarity == rarity then return s.id end
	end
end

if filter == "icons" then scene("icons", function()
	F.source = H.game.ReplicatedStorage.ClientSource
	F.gui = H.env.Instance.new("ScreenGui")
	F.client(function()
		local Kit, Icons, Theme = H.require(F.source.UI.Kit), H.require(F.source.UI.Icons), H.require(F.source.UI.Theme)
		local g = Kit.group(F.gui, { Size = R.UDim2.fromScale(1, 1) })
		Kit.grid(g, 13, 100, 6)
		local names = {}
		for n in H.require(F.source.UI.Icons.Shapes) do table.insert(names, n) end
		table.sort(names)
		for i, n in names do
			local b = Kit.box(g, { BackgroundColor3 = if i % 2 == 0 then Theme.navy else Theme.well, LayoutOrder = i, radius = 12 })
			Icons.new(b, n, 72, { Position = R.UDim2.fromOffset(14, 4) })
			Kit.text(b, n, 16, { outlined = true, center = true, Position = R.UDim2.new(0, 0, 1, -20) })
		end
	end)
end, { raw = true }) end -- a sheet to check the drawings, not a screen

if filter == "drawings" then scene("drawings", function() -- every cosmetic drawing, large
	F.source = H.game.ReplicatedStorage.ClientSource
	F.gui = H.env.Instance.new("ScreenGui")
	F.client(function()
		local Kit, Art = H.require(F.source.UI.Kit), H.require(F.source.UI.Art)
		for i, c in H.require(H.game.ReplicatedStorage.Shared.Config.Cosmetics).list do
			local box = Kit.group(F.gui, { Position = R.UDim2.fromOffset((i - 1) % 7 * 195, (i - 1) // 7 * 192), Size = R.UDim2.fromOffset(190, 187), ClipsDescendants = true })
			Art.cosmetic(box, c, 178)
		end
	end)
end) end
if filter == "styleguide" then scene("styleguide", function() -- the visual system on one sheet (1366x1500)
	F.source = H.game.ReplicatedStorage.ClientSource
	F.gui = H.env.Instance.new("ScreenGui")
	F.client(function()
		local Kit, Icons, Parts, Theme = H.require(F.source.UI.Kit), H.require(F.source.UI.Icons), H.require(F.source.UI.Parts), H.require(F.source.UI.Theme)
		local Shared = H.game.ReplicatedStorage.Shared
		local Rarities, Origins = H.require(Shared.Config.Rarities), H.require(Shared.Config.Origins)
		local at, px = R.UDim2.fromOffset, 40
		local page = Kit.box(F.gui, { BackgroundColor3 = Theme.navy:Lerp(Theme.ink, 0.45), Size = R.UDim2.fromScale(1, 1) })
		local function heading(text, y)
			Kit.text(page, text, 30, { title = true, TextColor3 = Theme.gold, Position = at(px, y), Size = at(900, 30) })
		end
		Kit.text(page, "Grow & Steal", 76, { title = true, outlined = true, TextColor3 = Theme.gold, Position = at(130, 24), Size = at(600, 76) })
		Kit.text(page, "Title: Grenze Gotisch Bold", 26, { title = true, Position = at(760, 30), Size = at(560, 26) })
		Kit.text(page, "Numbers and buttons: Titillium Web Black", 22, { outlined = true, Position = at(760, 62), Size = at(560, 22) })
		Kit.text(page, "Text: Titillium Web Bold", 18, { TextColor3 = Theme.soft, Position = at(760, 90), Size = at(560, 18) })
		heading("Colour", 124)
		for i, n in { "ink", "well", "navy", "navyUp", "card", "edge", "bone", "gold", "money", "soft" } do
			local x = px + (i - 1) * 117
			Kit.box(page, { BackgroundColor3 = Theme[n], Position = at(x, 164), Size = at(105, 56), radius = 10, line = 2 })
			Kit.text(page, n, 16, { center = true, TextColor3 = Theme.soft, Position = at(x, 226), Size = at(105, 16) })
		end
		heading("Buttons: normal, hover, pressed, disabled", 262)
		for i, color in { "green", "orange", "blue", "purple", "red", "navy" } do
			local x = px + (i - 1) * 215
			for j, state in { "normal", "hover", "pressed", "disabled" } do
				local b = Kit.button(page, { text = color, color = color, textSize = 22, Position = at(x, 302 + (j - 1) * 66), Size = at(200, 54), onClick = function() end })
				if state == "disabled" then b.setEnabled(false) end
				local hit = b.root or b.frame
				if state == "hover" then H.signal(hit, "MouseEnter"):Fire(0, 0) elseif state == "pressed" then H.signal(hit, "MouseButton1Down"):Fire(0, 0) end
			end
		end
		heading("Rarity cards", 580)
		for i, r in Rarities.list do
			local x, y = px + (i - 1) % 5 * 258, 620 + (i - 1) // 5 * 232
			local c = Kit.card(page, { Position = at(x, y), Size = at(244, 218) })
			Parts.picture(c, great(r.id), { Position = at(8, 8), Size = at(228, 164) })
			Parts.rarity(c, r.id, { Position = at(47, 180), Size = at(150, 28) })
		end
		heading("Origins", 1096)
		for i, o in Origins.list do
			local b = Kit.box(page, { BackgroundColor3 = o.color:Lerp(Theme.ink, 0.72), Position = at(px + (i - 1) * 215, 1138), Size = at(200, 40), radius = 8, line = 2, lineColor = o.color })
			Kit.text(b, H.require(Shared.Locale).t("origin_" .. o.id), 20, { center = true, TextColor3 = o.color:Lerp(Theme.white, 0.35), Position = at(6, 10), Size = at(188, 20) })
		end
		heading("Icons", 1206)
		for i, n in { "coin", "gem", "eclipse", "eye", "flame", "halo", "crown", "chart", "mask", "tree", "home", "shield", "book", "statue", "fountain", "crystal", "firework" } do
			if H.require(F.source.UI.Icons.Shapes)[n] then
				Icons.new(Kit.card(page, { Position = at(px + (i - 1) % 13 * 99, 1248 + (i - 1) // 13 * 99), Size = at(88, 88) }), n, 60, { Position = at(14, 14) })
			end
		end
	end)
	H.step(0.5)
end, { raw = true }) end

-- Panels that differ between a full and a new save: rendered with both.
local PANELS = {
	{ "nest", { slot = 4 } }, { "nest", { slot = 1 }, "variant" }, { "nest", { slot = 2 }, "max" }, { "nest", { slot = 5 }, "away" }, { "nest", { slot = 7 }, "pick" }, { "nest", { slot = 12 }, "locked" },
	{ "bag" }, { "codex" }, { "codex", { tab = "variants" }, "variants" }, { "codex", { tab = "sets" }, "sets" }, { "codex", { tab = "origins" }, "origins" }, { "quests", { tab = "events" }, "events" }, { "boards", { tab = "mine" }, "mine" },
	{ "growth" }, { "growth", { tab = "talents" }, "talents" }, { "growth", { tab = "trials" }, "trials" }, { "codex", { tab = "memories" }, "album" }, { "quests", { tab = "gift" }, "gift_taken" },
	{ "quests" }, { "quests", { tab = "weekly" }, "weekly" }, { "quests", { tab = "achievements" }, "achievements" },
	{ "cosmetics" }, { "robux" }, { "map" }, { "map", { tab = "worlds" }, "worlds" }, { "players" },
	{ "upgrades" }, { "upgrades", { tab = "capacity" }, "capacity" }, { "upgrades", { tab = "production" }, "production" }, { "upgrades", { tab = "defence" }, "defence" }, { "upgrades", { tab = "style" }, "style" },
	{ "boards", { tab = "coins" } }, { "rebirth" }, { "settings" },
}
local function name(p) return p[1] .. if p[3] then "_" .. p[3] else "" end

local BOARDS = { ok = true, data = { coins = {}, plot = {}, best = {}, defended = {} } }
for i, who in { "MaxPlays", "Noa", "xX_Dragon_Tamer_Xx", "Luna", "PixelPaula", "Kiko", "SaraBuilds", "Otto", "Mina", "TheRealRob" } do
	table.insert(BOARDS.data.coins, { name = who, value = math.floor(9.4e7 / i ^ 2.2) })
end

scene("hud", function() end)
scene("hud_new", function() end, { empty = true })
scene("hud_found", function()
	F.player:SetAttribute("Carrying", "Thornmaw|1|golden;Menhir|1|none")
	F.client(function() F.UI.found("BellPenitent", "golden") end)
	H.step(0.6)
end)
for _, r in { "Legendary", "Mythic", "Divine", "Celestial", "Forbidden", "Secret" } do
	scene("reveal_" .. string.lower(r), function()
		F.client(function() F.UI.found(great(r), "none") end)
		H.step(2.4, 1 / 30)
	end)
end
scene("reveal_early", function()
	F.client(function() F.UI.found(great("Secret"), "none") end)
	H.step(1.2, 1 / 30)
end)
scene("place", function()
	F.client(function() F.UI.place("Abismo de Ceniza", R.Color3.fromRGB(150, 90, 90), "Zona abierta") end)
	H.step(1, 1 / 30)
end)
scene("hud_home", function()
	H.moveTo(F.player, workspace.Islands.Island1:GetPivot().Position)
	F.player:SetAttribute("Carrying", "Thornmaw|1|golden")
	H.step(0.6)
end)
scene("hud_claim", function()
	F.current.stats.leveled = 900
	F.set("stats", F.current.stats)
	F.set("quests", { tutorial = 99, tutorialBase = 0, daily = F.current.quests.daily, weekly = F.current.quests.weekly })
	F.set("shield", { ["until"] = H.epoch + H.now + 95, ready = H.epoch + H.now + 400 })
	F.fire("Notify", "good", "toast_event_reward", { coins = 1250 })
	F.fire("Notify", "bad", "err_no_coins")
	H.step(0.4)
end)
for _, p in PANELS do
	scene(name(p), function()
		F.replies.GetBoards = BOARDS
		F.open(p[1], p[2])
		H.step(1)
	end)
end
for _, p in { { "growth" }, { "growth", { tab = "talents" }, "talents" }, { "growth", { tab = "trials" }, "trials" }, { "codex", { tab = "memories" }, "album" }, { "nest", { slot = 1 } }, { "bag" }, { "codex" }, { "quests" }, { "quests", { tab = "achievements" }, "achievements" }, { "cosmetics" }, { "upgrades" }, { "map" }, { "boards", { tab = "coins" } }, { "boards", { tab = "mine" }, "mine" }, { "rebirth" } } do
	scene("new_" .. name(p), function() F.open(p[1], p[2]) H.step(1) end, { empty = true })
end

local function part(parent, partName, position)
	local p = H.env.Instance.new("Part")
	p.Name, p.Position = partName, position
	p.Parent = parent
	return p
end
local function thief()
	part(workspace.Islands.Island1, "Gate", R.Vector3.new(-40, 0, -60))
	F.others[1]:SetAttribute("Carrying", "Thornmaw|11|golden")
	F.fire("Fx", "StealStart", { island = 1, slot = 1, thief = "MaxPlays" })
end
local function event(phase)
	F.fire("Event", { id = if phase == "boss" then "boss" else "meteor", endsAt = H.epoch + H.now + 74, zone = "arena", phase = if phase == "warning" then "warning" else "active", targets = {}, hp = if phase == "boss" then 380 else nil, maxHp = if phase == "boss" then 1000 else nil, points = 12 })
end
scene("alarm_boss", function()
	thief()
	event("boss")
	H.step(0.3)
end)
scene("carry_event", function()
	part(workspace.Islands.Island1, "Gate", R.Vector3.new(-40, 0, -60))
	F.player:SetAttribute("StolenFrom", 1002)
	F.player:SetAttribute("CarryUntil", H.epoch + H.now + 31)
	F.player:SetAttribute("Carrying", "Thornmaw|11|golden")
	event("warning")
	H.step(0.3)
end)
scene("alarm_panel", function()
	F.open("upgrades")
	thief()
	F.client(function() F.UI.toast("good", "toast_trade_done") end)
	H.step(0.3)
end)
scene("trade_request", function()
	F.fire("Notify", "info", "toast_trade_request", { name = "xX_Dragon_Tamer_Xx", userId = 1003, seconds = 20 })
	event("active")
	H.step(0.3)
end)
scene("trade", function()
	local c = F.current.creatures
	F.fire("Trade", { with = { id = 1002, name = "MaxPlays" }, mine = { "d2", "d4" }, theirs = { c.c3, c.c1, c.d5 }, myReady = true, theirReady = false })
	H.step(0.6)
end)
scene("trade_lock", function()
	local c = F.current.creatures
	F.fire("Trade", { with = { id = 1003, name = "xX_Dragon_Tamer_Xx" }, mine = { "d5" }, theirs = { c.c4 }, myReady = true, theirReady = true, locksAt = H.epoch + H.now + 4 })
	H.step(0.6)
end)
scene("confirm", function()
	F.open("bag")
	F.press("Pick_d2")
	F.press("Sell")
end)
scene("hunt", function()
	F.fire("Event", { id = "hunt", endsAt = H.epoch + H.now + 74, zone = "lobby", phase = "active", targets = {}, hp = 9, maxHp = 28, points = 3 })
	F.fire("Fx", "Discover", { species = "Thornmaw", mutation = "none", gems = 10 })
	H.step(0.3)
end)

-- The adventure
local now = function() return H.epoch + H.now end
local function attributes(t) for k, v in t do F.player:SetAttribute(k, v) end end
scene("hud_chain", function()
	F.set("xp", F.xp(17, 0.4))
	F.set("task", { id = "k_rare", base = 13, goal = 4, count = 14, big = true })
	attributes({ Chain = 7, ChainUntil = now() + 29 })
	H.step(1.2)
	F.client(function() F.UI.powerCooldown("dash", 4) F.UI.powerCooldown("veil", 60) end)
	F.fire("Fx", "Xp", { amount = 24, chain = 7 })
	H.step(0.6)
end)
scene("hud_done", function()
	F.fire("Fx", "TaskDone", { id = "k_chest", coins = 34776, gems = 1, xp = 30 })
	H.step(1.3)
end)
local function grow(level, wait, powers, rankUp)
	F.fire("Fx", "KeeperLevel", { level = level, rank = F.client(function() return H.require(H.game.ReplicatedStorage.Shared.Config.Keeper).rank(level) end), rankUp = rankUp or false, powers = powers or {} })
	H.step(wait, 1 / 30)
end
scene("level_up", function() grow(9, 1) end)
for id, level in { dash = 2, leap = 4, sense = 7, glide = 11, veil = 16 } do
	scene("power_" .. id, function() grow(level, 2.6, { id }) end)
end
scene("rank_up", function() grow(16, 4.6, {}, true) end)
scene("quests_gift", function()
	F.set("gift", F.current.gift - 1)
	F.open("quests")
	H.step(1)
end)
for id, state in {
	restless = { temper = "restless", species = "Emberscribe", tier = 3, total = 4, done = 1 },
	sealed = { temper = "sealed", species = "BellPenitent", tier = 4, total = 5, lit = 5, done = 2, ends = 9, mutation = "golden" },
	watching = { temper = "watching", species = "VeilOracle", tier = 2, phase = 0 },
	won = { temper = "restless", species = "Emberscribe", tier = 3, total = 4, done = 4, won = true },
} do
	scene("challenge_" .. id, function()
		if state.ends then state.ends += now() end
		F.client(function() F.UI.challenge(state) end)
		H.step(0.6)
	end)
end
local function race(left, ring, result)
	F.client(function() F.UI.trial({ id = "forest", ring = ring, rings = 9, start = now() - left, result = result }) end)
	H.step(0.7, 1 / 30)
end
scene("trial_countdown", function() race(-2.6, 0) end)
scene("trial_running", function() race(36.8, 4) end)
scene("trial_result", function() race(41, 9) race(41, 9, { time = 41.3, medal = 2, best = 41.3, first = true }) end)
scene("trial_lost", function() race(41, 6) race(41, 6, { medal = 0, best = 44.1 }) end)
for id, reward in {
	chest = { kind = "chest", id = "ancient", coins = 34200, gems = 8, xp = 40 },
	memory = { kind = "memory", id = "forest", gems = 5, xp = 60, found = 4, total = 6 },
	memory_all = { kind = "memory", id = "lobby", gems = 5, xp = 60, found = 5, total = 5 },
} do
	scene("reward_" .. id, function()
		F.client(function() F.UI.reward(reward) end)
		H.step(0.72, 1 / 30)
	end)
end
