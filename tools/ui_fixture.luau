-- Runs the real client UI in the mock engine against a fake server with a believable save.
-- Shared by tools/ui_scenes.luau (renders) and tests/ui.spec.luau.
local fs = require("@lune/fs")
local H = require("../tests/harness")
local R = H.roblox
local F = { H = H, calls = {}, replies = {} }

local function creature(uid, species, stage, growth, form, mutation, stats, diet, locked)
	return { uid = uid, species = species, stage = stage, growth = growth, diet = diet or { leaf = 30, sun = 10, frost = 0, arcane = 12 }, form = form or "base", mutation = mutation or "none", stats = stats or { vigor = 5, heart = 5, guile = 5 }, locked = locked or false }
end

function F.state(empty)
	local now = H.epoch + H.now
	if empty then
		return {
			coins = 60, gems = 0, income = 0.2, pot = 0, items = { berry = 8 }, capacity = 60, seeds = {},
			creatures = { c1 = creature("c1", "Mossbun", 1, 0, nil, nil, nil, { leaf = 0, sun = 0, frost = 0, arcane = 0 }) }, slots = { ["1"] = "c1" }, away = {},
			upgrades = {}, biomes = { forest = true, arena = true }, runes = {}, codex = {}, stats = {},
			quests = { tutorial = 1, tutorialBase = 0, daily = { day = 1, list = {} }, weekly = { week = 1, list = {} } }, achievements = {},
			cosmetics = { owned = {}, decor = {} }, passes = {}, settings = { music = "7", sfx = "8", shake = "on", trades = "on", lang = "auto" },
			shield = { ["until"] = 0, ready = 0 }, kudos = 5,
		}
	end
	local creatures, slots = {}, {}
	for i, c in {
		creature("c1", "Honeyowl", 3, 0, nil, "golden", { vigor = 8, heart = 6, guile = 7 }, { leaf = 120, sun = 760, frost = 40, arcane = 210 }),
		creature("c2", "Mossbun", 4, 0, "prime"),
		creature("c3", "Twigfox", 4, 0, "solar", "storm", { vigor = 9, heart = 9, guile = 8 }),
		creature("c4", "Stagleaf", 2, 2900, nil, "none", { vigor = 6, heart = 7, guile = 4 }, { leaf = 1200, sun = 900, frost = 0, arcane = 800 }),
		creature("c5", "Puffcap", 3, 0),
		creature("c6", "Dunepup", 1, 60),
	} do
		creatures[c.uid] = c
		slots[tostring(i)] = c.uid
	end
	for _, c in {
		creature("d1", "Cactoad", 4, 0, "glacial", "giant", { vigor = 7, heart = 4, guile = 9 }, nil, true),
		creature("d2", "Scarabit", 3, 0, nil, nil, { vigor = 10, heart = 8, guile = 9 }),
		creature("d3", "Pebblit", 2, 30),
		creature("d4", "Bramblehog", 4, 0, "mystic", nil, { vigor = 4, heart = 5, guile = 3 }),
		creature("d5", "Mossbun", 4, 0, "prismatic", "starlit"),
	} do
		creatures[c.uid] = c
	end
	return {
		coins = 48250, gems = 137, income = 86.4, pot = 41200,
		items = { berry = 24, glowcap = 11, honeymelon = 6, sunfruit = 18, emberpepper = 3, amberSap = 14, sunstone = 5, frostCore = 1 }, capacity = 140,
		seeds = {
			s1 = { uid = "s1", species = "Honeyowl", stats = { vigor = 5, heart = 5, guile = 5 }, wild = false },
			s2 = { uid = "s2", species = "Cactoad", stats = { vigor = 9, heart = 8, guile = 10 }, wild = true },
			s3 = { uid = "s3", species = "Runewisp", stats = { vigor = 7, heart = 4, guile = 6 }, wild = true },
			s4 = { uid = "s4", species = "Mossbun", stats = { vigor = 3, heart = 4, guile = 3 }, wild = true },
		},
		creatures = creatures, slots = slots, away = { c5 = now + 131 },
		upgrades = { slots = 3, tree = 12, backpack = 2, gloves = 1, den = 1, shield = 2, alarm = 1 },
		biomes = { forest = true, forest2 = true, forest3 = true, desert = true, arena = true }, runes = { forest = true },
		codex = { ["Mossbun:base"] = true, ["Mossbun:prime"] = true, ["Mossbun:prismatic"] = true, ["Twigfox:base"] = true, ["Twigfox:solar"] = true, ["Honeyowl:base"] = true, ["Stagleaf:base"] = true, ["Puffcap:base"] = true, ["Dunepup:base"] = true, ["Cactoad:base"] = true, ["Cactoad:glacial"] = true, ["Scarabit:base"] = true, ["Pebblit:base"] = true, ["Bramblehog:base"] = true, ["Bramblehog:mystic"] = true, ["mutation:golden"] = true, ["mutation:storm"] = true },
		stats = { fed = 420, collected = 88, planted = 14, gathered = 512, adults = 12, evolved = 5, stageUps = 31, discovered = 9, stealAttempts = 4, stolen = 2, defended = 1, kudosGiven = 7, kudosReceived = 12, eventPoints = 23, runes = 1, lifetimeCoins = 912000, playtime = 14000, trades = 1 },
		quests = {
			tutorial = 7, tutorialBase = 0,
			daily = { day = 1, list = { { id = "d_feed", base = 380, claimed = false }, { id = "d_gather", base = 475, claimed = false }, { id = "d_kudos", base = 4, claimed = true } } },
			weekly = { week = 1, list = { { id = "w_evolve", base = 4, claimed = false }, { id = "w_event", base = 0, claimed = false } } },
		},
		achievements = { a_gather = 1, a_grow = 1, a_steal = 1 },
		cosmetics = { owned = { trail_leaf = true, decor_lantern = true, decor_fountain = true, theme_twilight = true, trail_royal = true }, trail = "trail_leaf", decor = { ["1"] = "decor_lantern" } },
		passes = { vip = true }, settings = { music = "7", sfx = "8", shake = "on", trades = "on", lang = "auto" },
		shield = { ["until"] = 0, ready = 0 }, kudos = 3,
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
		local m = H.env.Instance.new("Model", islands)
		m.Name = "Island" .. i
		for k, v in { OwnerId = p.UserId, OwnerName = p.Name, ShieldUntil = 0, Kudos = 12 * i, TreeLevel = 4 * i, Theme = "", Aura = "", Income = 86.4 * i } do m:SetAttribute(k, v) end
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
