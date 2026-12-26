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

-- Panels that differ between a full and a new save: rendered with both.
local PANELS = {
	{ "nest", { slot = 4 } }, { "nest", { slot = 1 }, "variant" }, { "nest", { slot = 2 }, "max" }, { "nest", { slot = 5 }, "away" }, { "nest", { slot = 7 }, "pick" }, { "nest", { slot = 12 }, "locked" },
	{ "bag" }, { "codex" }, { "codex", { tab = "variants" }, "variants" }, { "codex", { tab = "sets" }, "sets" }, { "codex", { tab = "origins" }, "origins" }, { "quests", { tab = "events" }, "events" }, { "boards", { tab = "mine" }, "mine" },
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
local GREAT = {}
for _, s in H.require(H.game.ReplicatedStorage.Shared.Config.Species).list do GREAT[s.rarity] = GREAT[s.rarity] or s.id end
for _, r in { "Legendary", "Mythic", "Divine", "Celestial", "Forbidden", "Secret" } do
	scene("reveal_" .. string.lower(r), function()
		F.client(function() F.UI.found(GREAT[r], "none") end)
		H.step(2.4, 1 / 30)
	end)
end
scene("reveal_early", function()
	F.client(function() F.UI.found(GREAT.Secret, "none") end)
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
for _, p in { { "nest", { slot = 1 } }, { "bag" }, { "codex" }, { "quests" }, { "quests", { tab = "achievements" }, "achievements" }, { "cosmetics" }, { "upgrades" }, { "map" }, { "boards", { tab = "coins" } }, { "boards", { tab = "mine" }, "mine" }, { "rebirth" } } do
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
