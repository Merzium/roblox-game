-- Runs the real client UI in the mock engine against a fake server with a believable save.
-- Shared by tools/ui_scenes.luau (renders) and tests/ui.spec.luau.
local fs = require("@lune/fs")
local H = require("../tests/harness")
local R = H.roblox
local F = { H = H, calls = {}, replies = {} }

local function object(uid, species, level, mutation, locked, echo)
	return { uid = uid, species = species, level = level or 1, mutation = mutation or "none", locked = locked or false, echo = echo or false }
end

-- XP of a level with that share of the bar full.
function F.xp(level, share)
	local Keeper = H.require(H.game.ReplicatedStorage.Shared.Config.Keeper)
	local lo, hi = 0, 1e8
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if Keeper.level(mid) >= level then hi = mid else lo = mid end
	end
	local first = if level <= 1 then 0 else hi
	local _, _, need = Keeper.progress(first)
	return first + math.floor(need * share)
end

function F.state(empty)
	local now = H.epoch + H.now
	if empty then
		return {
			coins = 50, gems = 0, income = 1, pot = 0,
			creatures = { c1 = object("c1", "Rootshade") }, slots = { ["1"] = "c1" }, away = {},
			upgrades = {}, biomes = { forest = true, arena = true }, runes = {}, codex = { ["Rootshade:none"] = true }, stats = { discovered = 1, rebirths = 0 },
			quests = { tutorial = 1, tutorialBase = 0, daily = { day = 1, list = {} }, weekly = { week = 1, list = {} } }, achievements = {},
			cosmetics = { owned = {}, decor = {} }, passes = {}, settings = { music = "7", sfx = "8", shake = "on", trades = "on", lang = "auto" },
			shield = { ["until"] = 0, ready = 0 }, kudos = 5,
			xp = 0, talents = {}, fragments = {}, trials = {}, gift = 0, charm = 0,
		}
	end
	local creatures, slots = {}, {}
	for i, o in {
		object("c1", "Thornmaw", 11, "golden"), object("c2", "Rootshade", 25), object("c3", "Idol", 13, "electric"),
		object("c4", "AbyssWalker", 4, "none", true), object("c5", "Weeper", 7), object("c6", "Emberscribe", 1),
	} do
		creatures[o.uid] = o
		slots[tostring(i)] = o.uid
	end
	for _, o in {
		object("d1", "Shackle", 12, "mutant", true), object("d2", "FurnaceSaint", 6), object("d3", "Menhir", 2),
		object("d4", "VeilOracle", 1, "none", false, true), object("d5", "Rootshade", 1, "rainbow"),
	} do
		creatures[o.uid] = o
	end
	return {
		coins = 48250, gems = 137, income = 386.4, pot = 41200,
		creatures = creatures, slots = slots, away = { c5 = now + 131 },
		upgrades = { land = 1, hands = 1, den = 1, tree = 12, purse = 1, collector = 0, prism = 0, shield = 2, alarm = 1, fence = 1 },
		biomes = { forest = true, forest2 = true, forest3 = true, desert = true, arena = true }, runes = { forest = true },
		codex = { ["Rootshade:none"] = true, ["Rootshade:rainbow"] = true, ["Idol:none"] = true, ["Idol:electric"] = true, ["Thornmaw:none"] = true, ["Thornmaw:golden"] = true, ["AbyssWalker:none"] = true, ["Weeper:none"] = true, ["Emberscribe:none"] = true, ["Shackle:none"] = true, ["Shackle:mutant"] = true, ["FurnaceSaint:none"] = true, ["Menhir:none"] = true, ["LanternWidow:none"] = true, ["VeilOracle:none"] = true, ["Cinderhusk:none"] = true, ["Keywarden:none"] = true },
		stats = { picked = 512, placed = 60, collected = 88, leveled = 210, expanded = 1, rares = 14, discovered = 12, stealAttempts = 4, stolen = 2, snatched = 1, defended = 1, kudosGiven = 7, kudosReceived = 12, eventPoints = 23, runes = 1, rebirths = 0, lifetimeCoins = 912000, playtime = 14000, trades = 1, powers = 30, tamed = 9, chests = 21, fragments = 9, trials = 4, tasks = 13 },
		quests = {
			tutorial = #H.require(H.game.ReplicatedStorage.Shared.Config.Quests).tutorial + 1, tutorialBase = 0,
			daily = { day = 1, list = { { id = "d_level", base = 205, claimed = false }, { id = "d_pick", base = 499, claimed = false }, { id = "d_kudos", base = 4, claimed = true } } },
			weekly = { week = 1, list = { { id = "w_level", base = 150, claimed = false }, { id = "w_event", base = 0, claimed = false } } },
		},
		achievements = { a_pick = 1, a_level = 1, a_steal = 1 },
		cosmetics = { owned = { trail_leaf = true, decor_lantern = true, decor_fountain = true, theme_twilight = true, trail_royal = true }, trail = "trail_leaf", decor = { ["1"] = "decor_lantern" } },
		passes = { vip = true }, settings = { music = "7", sfx = "8", shake = "on", trades = "on", lang = "auto" },
		shield = { ["until"] = 0, ready = 0 }, kudos = 3,
		xp = F.xp(8, 0.62), talents = { insight = 1, yield = 2, swift = 1, fortune = 1 }, charm = 4,
		task = { id = "k_chest", base = 20, goal = 3, count = 13, big = false }, gift = now // 86400,
		fragments = { lobby1 = true, lobby2 = true, lobby3 = true, lobby4 = true, lobby5 = true, forest1 = true, forest4 = true, forest5 = true, desert2 = true },
		trials = { forest = { best = 30.8, medal = 3, paid = 3 }, desert = { best = 61.2, medal = 1, paid = 1 } },
	}
end

function F.fire(event, ...)
	local args = table.pack(...)
	H.asServer(function()
		H.game:GetService("ReplicatedStorage").Remotes[event]:FireClient(F.player, table.unpack(args, 1, args.n))
	end)
end
function F.set(key, value) F.fire("State", key, value) end
function F.push(state)
	for k, v in state do F.set(k, v) end
	H.step(0.3)
end
function F.client(fn, ...) return H.asClient(F.player, fn, ...) end

-- o: w, h, top (right edge of the Roblox topbar buttons), empty, lang, raw = do not start the UI
function F.boot(o)
	o = o or {}
	H.boot()
	F.calls, F.replies = {}, {}
	local RS = H.game:GetService("ReplicatedStorage")
	local Net = H.require(RS.Shared.Net)
	local folder = H.env.Instance.new("Folder")
	folder.Name = "Remotes"
	for name in Net.actions do
		local r = H.env.Instance.new("RemoteFunction", folder)
		r.Name = name
		r.OnServerInvoke = function(_, ...)
			table.insert(F.calls, { name, ... })
			if F.latency then H.task.wait(F.latency) end
			local reply = F.replies[name]
			if type(reply) == "function" then reply = reply(...) end
			return reply or { ok = true, data = {} }
		end
	end
	for _, name in Net.events do
		H.env.Instance.new("RemoteEvent", folder).Name = name
	end
	folder.Parent = RS
	H.env.Instance.new("Folder", RS).Name = "Drops"
	if fs.isFile("assets/Creatures.rbxm") then
		for _, r in R.deserializeModel(fs.readFile("assets/Creatures.rbxm")) do
			r.Name = "Creatures"
			H.import(r, RS.Assets)
		end
	end
	local W, Ht = o.w or 1366, o.h or 768
	workspace = H.env.workspace
	workspace.CurrentCamera.ViewportSize = R.Vector2.new(W, Ht)
	H.raw[H.game:GetService("GuiService")].props.TopbarInset = R.Rect.new(o.top or 116, 0, W, 58)
	if Ht < 500 then H.raw[H.game:GetService("UserInputService")].props.TouchEnabled = true end
	F.player = H.addPlayer(1001, "Luna")
	F.player.LocaleId = if o.lang == "en" then "en-us" else "es-es"
	F.others = { H.addPlayer(1002, "MaxPlays"), H.addPlayer(1003, "xX_Dragon_Tamer_Xx"), H.addPlayer(1004, "Noa") }
	local islands = H.env.Instance.new("Folder")
	islands.Name = "Islands"
	for i, p in { F.player, table.unpack(F.others) } do
		p:SetAttribute("Island", i)
		p:SetAttribute("Carrying", "")
		p:SetAttribute("StolenFrom", 0)
		local m = H.env.Instance.new("Model", islands)
		m.Name = "Island" .. i
		for k, v in { OwnerId = p.UserId, OwnerName = p.Name, ShieldUntil = 0, Kudos = 12 * i, TreeLevel = 4 * i, Theme = "", Aura = "", Income = 86.4 * i } do m:SetAttribute(k, v) end
		local slots = H.env.Instance.new("Folder", m)
		slots.Name = "Slots"
		if i < 4 then -- the last one has nothing on its pedestals
			local a = H.env.Instance.new("Part", slots)
			a.Name = "Slot1"
			for k, v in { Uid = "u", Species = ({ "Rootshade", "BellPenitent", "AbyssWalker" })[i], Level = 5 * i, Mutation = if i == 2 then "golden" else "none", Echo = false, Status = "home" } do a:SetAttribute(k, v) end
		end
	end
	islands.Parent = workspace
	F.current = F.state(o.empty)
	if o.raw then return F end
	F.source = H.startClient(F.player) -- runs Main.client when the FX lane has shipped it
	F.UI = F.client(function() return H.require(F.source.UI) end)
	F.client(function() F.UI.start() end)
	F.gui = F.player.PlayerGui:FindFirstChild("GameUI")
	H.raw[F.gui].props.AbsoluteSize = R.Vector2.new(W, Ht)
	F.gui:GetPropertyChangedSignal("AbsoluteSize"):Fire()
	F.push(F.current)
	return F
end

function F.open(panel, args)
	F.client(function() F.UI.open(panel, args) end)
	H.step(0.5)
end
-- First visible descendant with that name (buttons, labels).
function F.find(name, from)
	for _, d in (from or F.gui):GetDescendants() do
		if d.Name == name then
			local v, p = true, d
			while p and p ~= F.gui do
				if H.raw[p].props.Visible == false then v = false end
				p = p.Parent
			end
			if v then return d end
		end
	end
	return nil
end
function F.press(name, from)
	local b = assert(F.find(name, from), `no visible button named {name}`)
	H.signal(b, "Activated"):Fire()
	H.step(0.3)
	return b
end
function F.called(action)
	for i = #F.calls, 1, -1 do
		if F.calls[i][1] == action then return F.calls[i] end
	end
	return nil
end
return F
