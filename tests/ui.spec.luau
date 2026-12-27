-- The real client UI in the mock engine: every panel in both languages, full and new save, every kind of button.
-- Layout is checked separately by tools/ui_render.mjs.
local fs = require("@lune/fs")
local F = require("../tools/ui_fixture")
local H = F.H

local PANELS = {
	{ "nest", { slot = 1 } }, { "nest", { slot = 2 } }, { "nest", { slot = 4 } }, { "nest", { slot = 5 } }, { "nest", { slot = 7 } }, { "nest", { slot = 12 } }, { "nest", { slot = 24 } },
	{ "growth" }, { "growth", { tab = "talents" } }, { "trials" }, { "album" }, { "gift" }, { "quests", { tab = "daily" } },
	{ "bag" }, { "codex" }, { "codex", { tab = "variants" } }, { "codex", { tab = "sets" } }, { "codex", { tab = "origins" } }, { "quests", { tab = "events" } }, { "boards", { tab = "coins" } },
	{ "quests" }, { "quests", { tab = "weekly" } }, { "quests", { tab = "achievements" } },
	{ "shop" }, { "cosmetics" }, { "robux" }, { "upgrades" }, { "upgrades", { tab = "capacity" } }, { "upgrades", { tab = "production" } }, { "upgrades", { tab = "defence" } }, { "upgrades", { tab = "style" } },
	{ "map" }, { "map", { tab = "worlds" } }, { "players" }, { "trade" },
	{ "boards" }, { "boards", { tab = "plot" } }, { "boards", { tab = "best" } }, { "rebirth" }, { "settings" },
}

-- Texts that show a Locale key or an unfilled {placeholder}.
local function badTexts()
	local bad = {}
	for _, d in F.gui:GetDescendants() do
		if d:IsA("TextLabel") then
			local text = d.Text
			if string.find(text, "%f[%w]%l+_%w+") and not string.find(text, "Dragon") or string.find(text, "{%w+}") then table.insert(bad, text) end
		end
	end
	return table.concat(bad, " | ")
end
local function called(action, ...)
	local call, want = F.called(action), { ... }
	assert(call, `{action} was not requested`)
	for i, v in want do
		assert(call[i + 1] == v, `{action} argument {i}: expected {tostring(v)}, got {tostring(call[i + 1])}`)
	end
	assert(#call - 1 == #want, `{action} got {#call - 1} arguments`)
end
local function gone(name) assert(not F.find(name), `{name} should be gone`) end
local function windows()
	local n = 0
	for _, c in F.gui.Root:GetChildren() do n += if c.Name == "Window" then 1 else 0 end
	return n
end

for _, lang in { "es", "en" } do
	for _, empty in { false, true } do
		for _, size in { { 1366, 768 }, { 667, 375 } } do
			H.test(`all panels: {lang}, {if empty then "new save" else "full save"}, {size[1]}x{size[2]}`, function()
				F.boot({ lang = lang, empty = empty, w = size[1], h = size[2] })
				H.eq(badTexts(), "", "HUD texts")
				for _, p in PANELS do
					F.open(p[1], p[2])
					assert(F.client(F.UI.isOpen), `{p[1]} did not open`)
					H.eq(windows(), 1, "windows")
					H.eq(badTexts(), "", p[1])
				end
				F.press("Close")
				assert(not F.client(F.UI.isOpen), "still open")
				H.eq(windows(), 0, "windows")
				H.eq(#H.warnings, 0, table.concat(H.warnings, "\n"))
			end)
		end
	end
end

H.test("every key used by the UI exists in Spanish and English, and none is unused", function()
	local Locale = F.client(function() return H.require(H.game.ReplicatedStorage.Shared.Locale) end)
	local rows, used = H.require(H.game.ReplicatedStorage.Shared.Locale.UI), {}
	local prefixes = {}
	local function scan(dir)
		for _, name in fs.readDir(dir) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then scan(path) continue end
			local source = fs.readFile(path)
			for key in string.gmatch(source, '"(%l+_[%w_]+)"') do
				if string.sub(key, -1) == "_" then prefixes[key] = true elseif string.sub(key, 1, 3) == "ui_" or string.sub(key, 1, 4) == "err_" then used[key] = true end
			end
		end
	end
	scan("src/client")
	for key in used do
		if string.sub(key, 1, 3) == "ui_" then assert(rows[key], `missing key {key}`) end
		for _, l in { "es", "en" } do
			Locale.setLanguage(l)
			assert(Locale.t(key) ~= key, `missing {l} text for {key}`)
		end
	end
	for key, row in rows do
		assert(row.es and row.en and row.es ~= "" and row.en ~= "", key)
		assert(not string.find(row.es .. row.en, "!", 1, true), `{key} shouts`)
		local ok = used[key]
		for prefix in prefixes do ok = ok or string.sub(key, 1, #prefix) == prefix end
		assert(ok, `unused key {key}`)
		local a, b = {}, {}
		for k in string.gmatch(row.es, "{(%w+)}") do table.insert(a, k) end
		for k in string.gmatch(row.en, "{(%w+)}") do table.insert(b, k) end
		table.sort(a) table.sort(b)
		H.eq(table.concat(a, ","), table.concat(b, ","), key)
	end
end)

H.test("HUD buttons, live numbers and the goal card", function()
	F.boot()
	F.press("Collect")
	called("Collect")
	F.press("Shield")
	called("RaiseShield")
	for _, id in { "growth", "bag", "codex", "quests", "shop", "map", "upgrades", "settings" } do
		F.press("Open_" .. id)
		assert(F.client(F.UI.isOpen), id)
		F.press("Close")
	end
	F.set("coins", 1250000)
	H.step(1)
	H.eq(F.find("CoinsText").Text, "1.25M")
	F.set("shield", { ["until"] = 0, ready = H.epoch + H.now + 61 })
	H.step(0.6)
	F.calls = {}
	F.press("Shield")
	assert(not F.called("RaiseShield"), "shield pressed while cooling down")
end)

H.test("pedestal: level up by one, five or all, store, lock, choose and live updates", function()
	F.boot()
	F.open("nest", { slot = 6 }) -- Emberscribe, level 1
	F.press("Level1")
	called("LevelUp", "c6", 1)
	F.press("Level3")
	called("LevelUp", "c6", 25)
	local before = F.find("RateNow").Text
	local objects = table.clone(F.current.creatures)
	objects.c6 = table.clone(objects.c6)
	objects.c6.level = 2
	F.set("creatures", objects)
	H.step(0.2)
	assert(F.find("RateNow").Text ~= before, "the income did not follow the level")
	F.set("coins", 0)
	H.step(0.2)
	F.calls = {}
	F.press("Level1")
	assert(not F.called("LevelUp"), "levelled up without coins")
	F.press("Lock")
	called("SetLocked", "c6", true)
	F.press("ToStorage")
	called("Store", 6)
	assert(not F.client(F.UI.isOpen), "stays open after storing")
	F.open("nest", { slot = 2 }) -- level 25: nothing left to buy
	F.set("coins", 1e9)
	H.step(0.2)
	F.calls = {}
	F.press("Level1")
	assert(not F.called("LevelUp"), "over the top level")
	F.open("nest", { slot = 5 })
	assert(F.find("AwayTime"), "a stolen object says when it is back")
	F.open("nest", { slot = 7 })
	F.press("Go_d2")
	called("Place", "d2", 7)
	local slots = table.clone(F.current.slots)
	slots["7"] = "d2"
	F.set("slots", slots)
	H.step(0.2)
	assert(F.find("ToStorage"), "the picker did not give way to the object")
	F.open("nest", { slot = 12 })
	F.press("ToUpgrades")
	assert(F.find("BuyLand2"), "upgrades did not open")
	F.open("nest", { slot = 24 })
	F.press("ToUpgrades")
	assert(F.find("DoRebirth"), "an honour pedestal leads to rebirth")
end)

H.test("storage: place, lock and a sale of something valuable that asks first", function()
	F.boot()
	F.open("bag")
	F.press("Pick_d1")
	F.press("Lock")
	called("SetLocked", "d1", false)
	F.press("Sell")
	gone("Dialog") -- locked: the button is off
	F.press("Pick_d2")
	F.press("PlaceNow")
	called("Place", "d2", 7)
	F.press("Pick_d5") -- a rainbow one
	F.press("Sell")
	assert(not F.called("Sell"), "sold without asking")
	F.press("No")
	assert(not F.called("Sell") and F.client(F.UI.isOpen), "cancel must change nothing")
	F.press("Sell")
	F.press("Yes")
	called("Sell", "d5")
	F.press("Pick_d3") -- a plain one goes at once
	F.press("Sell")
	called("Sell", "d3")
end)

H.test("cosmetics, Robux, the upgrade trees and rebirth", function()
	F.boot()
	F.open("cosmetics")
	F.press("Pick_trail_leaf")
	F.press("CosmeticAction")
	called("EquipCosmetic", "trail_leaf", false)
	F.press("Pick_trail_star")
	F.press("CosmeticAction")
	called("BuyCosmetic", "trail_star")
	F.press("Pick_decor_lantern")
	F.press("Spot1")
	called("PlaceDecor", 1, "")
	F.press("Spot3")
	called("PlaceDecor", 3, "decor_lantern")
	F.press("Pick_theme_sakura")
	F.press("CosmeticAction") -- comes with a pass
	assert(F.find("Robux_themes"), "Robux tab did not open")
	F.press("Robux_den_Buy") -- robloxId 0: nothing to sell yet, and nothing breaks
	F.open("upgrades")
	F.press("BuyLand2")
	called("BuyUpgrade", "land")
	F.set("coins", 100)
	H.step(0.2)
	F.calls = {}
	F.press("BuyLand2") F.press("BuyLand3")
	assert(not F.called("BuyUpgrade"), "bought without enough coins")
	F.set("coins", 1e6)
	F.press("Tab_capacity")
	F.press("Buy_hands")
	called("BuyUpgrade", "hands")
	F.press("Tab_production")
	F.calls = {}
	F.press("Buy_prism")
	assert(not F.called("BuyUpgrade"), "the prism needs a rebirth")
	F.press("ToRebirth")
	F.press("DoRebirth")
	gone("Dialog") -- not enough coins yet
	F.set("coins", 2e9)
	H.step(0.2)
	F.press("DoRebirth")
	assert(not F.called("Rebirth"), "rebirth without asking")
	F.press("Yes")
	called("Rebirth")
end)

H.test("quests, map, players, boards and settings", function()
	F.boot()
	local stats = table.clone(F.current.stats)
	stats.leveled = 220
	F.set("stats", stats)
	F.open("quests")
	F.press("Claim_d_level")
	called("ClaimQuest", "d_level")
	F.press("Tab_achievements")
	F.press("Claim_a_kudos")
	called("ClaimAchievement", "a_kudos")
	F.set("coins", 1e6)
	F.open("map")
	F.press("Area_desert3") -- the one before is closed
	assert(not F.called("UnlockBiome"), "skipped an area")
	F.press("Area_desert2")
	called("UnlockBiome", "desert2")
	F.set("coins", 1e7)
	F.press("Tab_worlds")
	stats.discovered = 14
	F.set("stats", stats)
	H.step(0.2)
	F.press("Go_frost")
	called("UnlockBiome", "frost")
	F.press("Go_secret")
	assert(F.find("DoRebirth"), "the sanctuary opens with a rebirth")
	F.open("map", { tab = "worlds" })
	F.press("Go_desert")
	called("Travel", "desert")
	assert(not F.client(F.UI.isOpen), "map stays open after travelling")
	F.open("players")
	H.eq(F.find("Prize", F.find("Player_1004")).Text, "Pedestales vacíos")
	assert(string.find(F.find("Prize", F.find("Player_1002")).Text, "Campana"), "the best entity of a plot is not shown")
	H.eq(F.find("State", F.find("Player_1002")):FindFirstChildWhichIsA("TextLabel").Text, "Sin escudo")
	workspace.Islands.Island2:SetAttribute("ShieldUntil", H.epoch + H.now + 60)
	H.step(1.1)
	assert(string.find(F.find("State", F.find("Player_1002")):FindFirstChildWhichIsA("TextLabel").Text, "1:0", 1, true) or string.find(F.find("State", F.find("Player_1002")):FindFirstChildWhichIsA("TextLabel").Text, "0:5", 1, true), "the shield is not shown")
	F.press("Kudos_1002")
	called("GiveKudos", F.others[1])
	F.press("Trade_1003")
	called("TradeRequest", F.others[2])
	F.press("Visit_1004")
	called("Visit", F.others[3])
	F.replies.GetBoards = { ok = true, data = { coins = { { name = "Noa", value = 5 } }, plot = {}, best = {} } }
	F.open("boards")
	H.eq(F.find("Value", F.find("Life_picked")).Text, tostring(F.current.stats.picked or 0))
	assert(F.find("Value", F.find("Row_tree")).Text ~= "x1.00", "the tree adds nothing")
	F.press("Tab_coins")
	assert(F.find("Rank1"), "board is empty")
	F.fire("Event", { id = "boss", endsAt = H.epoch + H.now + 60, zone = "arena", phase = "active" })
	F.open("quests", { tab = "events" })
	assert(F.find("Go_boss") and not F.find("Go_rain"), "only the running event has a button")
	F.press("Go_boss")
	called("Travel", "arena")
	F.fire("Event", nil)
	F.open("settings")
	F.press("More_music")
	called("SetSetting", "music", "8")
	F.press("Less_sfx")
	called("SetSetting", "sfx", "7")
	F.press("Switch_trades")
	called("SetSetting", "trades", "off")
	F.press("Lang_en")
	called("SetSetting", "lang", "en")
	local s = table.clone(F.current.settings)
	s.lang = "en"
	F.set("settings", s)
	H.step(0.5)
	H.eq(F.find("Title").Text, "Settings", "language changes live")
end)

H.test("trade: request banner, offer, ready, change warning, close", function()
	F.boot()
	F.fire("Notify", "info", "toast_trade_request", { name = "MaxPlays", userId = 1002, seconds = 20 })
	H.step(0.2)
	F.press("TradeYes")
	called("TradeRespond", F.others[1], true)
	local c = F.current.creatures
	local session = { with = { id = 1002, name = "MaxPlays" }, mine = { "d2" }, theirs = { c.c3 }, myReady = false, theirReady = true }
	F.fire("Trade", session)
	H.step(0.5)
	gone("Pick_d1") -- locked objects cannot be offered
	F.press("Pick_d3")
	called("TradeOffer", "d3", true)
	F.press("Pick_d2")
	called("TradeOffer", "d2", false)
	F.press("TradeReady")
	called("TradeReady", true)
	session.theirs, session.theirReady = { c.d5 }, false
	F.fire("Trade", session)
	H.step(0.4)
	assert(string.find(F.find("Footer").Note.Text, "MaxPlays"), "the change was not pointed out")
	F.press("TradeCancel")
	called("TradeCancel")
	F.fire("Trade", nil)
	H.step(0.3)
	assert(not F.client(F.UI.isOpen), "trade window left open")
end)

H.test("robbery alarm, carrying, event banner and discovery", function()
	F.boot()
	H.moveTo(F.player, H.roblox.Vector3.new(900, 5, 0)) -- away from home
	F.others[1]:SetAttribute("Carrying", "Thornmaw|11|golden")
	F.fire("Fx", "StealStart", { island = 1, slot = 1, thief = "MaxPlays" })
	H.step(0.3)
	assert(string.find(F.find("AlarmText").Text, "MaxPlays"))
	F.others[1]:SetAttribute("Carrying", "")
	H.step(0.3)
	gone("Alarm")
	F.player:SetAttribute("CarryUntil", H.epoch + H.now + 30)
	F.player:SetAttribute("StolenFrom", 1002)
	F.player:SetAttribute("Carrying", "Thornmaw|11|golden")
	H.step(0.2)
	assert(F.find("CarryTime") and not F.find("Collect") and not F.find("PutDown"), "hands full: only the way home")
	F.player:SetAttribute("StolenFrom", 0)
	F.player:SetAttribute("Carrying", "Thornmaw|1|golden;Rootshade|1|none")
	H.step(0.3)
	H.eq(F.find("CarryTime").Text, "2/2", "found objects have no clock")
	gone("PutDown") -- away from home
	F.player:SetAttribute("Carrying", "")
	F.fire("Event", { id = "meteor", endsAt = H.epoch + H.now + 60, zone = "arena", phase = "active", targets = {}, points = 3 })
	H.step(0.2)
	F.press("EventGo")
	called("Travel", "arena")
	F.fire("Event", nil)
	H.step(0.2)
	gone("Event")
	F.fire("Fx", "Discover", { species = "Rootshade", mutation = "none", gems = 1 })
	H.step(0.3)
	assert(string.find(F.find("Message").Text, "Sombra de Raíz"), "discovery without a word")
	F.client(function() F.UI.found("Thornmaw", "golden") end)
	H.step(0.4)
	assert(F.find("FoundCard") and not F.client(F.UI.isOpen), "the card of what was picked must not block the game")
	H.step(4)
	gone("FoundCard")
	-- a legendary one takes the screen for a moment, still without blocking, and a tap ends it
	F.client(function() F.UI.found("Watcher", "none") end)
	H.step(1)
	assert(F.find("Rays") and not F.client(F.UI.isOpen), "no entrance for a legendary one")
	H.game:GetService("UserInputService").InputBegan:Fire({ UserInputType = H.roblox.Enum.UserInputType.Touch }, false)
	H.step(0.5)
	gone("FoundCard")
	F.client(function() F.UI.found("Watcher", "none") end)
	H.step(4)
	gone("FoundCard")
end)

H.test("a slow or failing server: one request at a time and a readable toast", function()
	F.boot({ lang = "en" })
	F.latency = 1
	F.replies.BuyUpgrade = { ok = false, err = "err_no_coins" }
	F.set("coins", 1e9)
	F.open("upgrades", { tab = "capacity" })
	F.calls = {}
	for _ = 1, 4 do F.press("Buy_hands") end
	H.eq(#F.calls, 1, "requests while pending")
	H.step(1.2)
	F.latency = nil
	H.eq(F.find("Message").Text, "You need more coins")
	F.press("Buy_hands")
	H.eq(#F.calls, 2, "usable again after the answer")
end)

H.test("every cosmetic has its own drawing, and closing halfway is safe", function()
	F.boot({ w = 667, h = 375 })
	local function drawn() local n = 0 for _, d in F.gui:GetDescendants() do n += if d.Name == "Cartoon" then 1 else 0 end return n end
	local list = H.require(H.game.ReplicatedStorage.Shared.Config.Cosmetics).list
	F.open("cosmetics")
	assert(drawn() < #list, "all drawn in a single frame")
	F.client(F.UI.close)
	H.step(1)
	H.eq(drawn(), 0)
	F.open("cosmetics")
	H.step(1)
	H.eq(drawn(), #list + 1, "cards and the large preview")
	F.client(F.UI.close)
	H.step(1)
	H.eq(#H.warnings, 0, table.concat(H.warnings, "\n"))
end)
H.test("numbers update in place, and opening panels leaves nothing behind", function()
	F.boot()
	F.open("bag")
	local row = F.find("Card_d2")
	local objects = table.clone(F.current.creatures)
	objects.d3 = nil
	F.set("creatures", objects)
	H.step(0.2)
	assert(F.find("Card_d2") == row, "card was rebuilt")
	gone("Card_d3")
	F.press("Close")
	H.step(1)
	local before = #F.gui:GetDescendants()
	for _ = 1, 5 do
		for _, p in PANELS do F.open(p[1], p[2]) end
		F.client(F.UI.close)
		H.step(1)
	end
	H.eq(#F.gui:GetDescendants(), before, "instances after five rounds of every panel")
	-- Escape and the scrim close as well
	F.open("bag")
	H.signal(H.game:GetService("UserInputService"), "InputBegan"):Fire({ KeyCode = H.roblox.Enum.KeyCode.Escape, UserInputType = H.roblox.Enum.UserInputType.Keyboard }, false)
	H.step(0.2)
	assert(not F.client(F.UI.isOpen), "Escape did not close")
end)

-- The adventure: level, jobs, powers, unlocks, challenges, trials, talents, gift, memories
local function ui(name, ...) local args = table.pack(...) return F.client(function() return F.UI[name](table.unpack(args, 1, args.n)) end) end
local function tap() H.game:GetService("UserInputService").InputBegan:Fire({ UserInputType = H.roblox.Enum.UserInputType.Touch }, false) end

H.test("level bar, XP that gathers and the chain that runs out", function()
	F.boot()
	H.step(1)
	H.eq(F.find("Level", F.find("Open_growth")).Text, "8")
	F.fire("Fx", "Xp", { amount = 10, chain = 0 })
	F.fire("Fx", "Xp", { amount = 14, chain = 1 })
	H.step(0.2)
	H.eq(F.find("XpGain").Text, "+24 XP")
	H.step(2)
	gone("XpGain")
	gone("Chain")
	F.player:SetAttribute("Chain", 3)
	F.player:SetAttribute("ChainUntil", H.epoch + H.now + 5)
	H.step(0.2)
	H.eq(F.find("ChainText").Text, "x1.3")
	H.step(5.2)
	gone("Chain")
	F.set("xp", F.xp(9, 0.1))
	H.step(1.5)
	H.eq(F.find("Level", F.find("Open_growth")).Text, "9")
end)

H.test("the goal card: first steps, then jobs with a swap, and a done one before the next", function()
	F.boot({ empty = true })
	assert(F.find("GoalText").Text ~= "", "no first step")
	gone("SwapTask")
	gone("Tick")
	F.open("quests")
	gone("Tab_gift") -- after the first steps
	F.boot()
	H.eq(F.find("GoalBar"):FindFirstChildWhichIsA("TextLabel").Text, "1 / 3")
	F.press("SwapTask")
	called("SwapTask")
	F.fire("Fx", "TaskDone", { id = "k_chest", coins = 500, gems = 1, xp = 30 })
	F.set("task", { id = "k_rare", base = 14, goal = 4, count = 14, big = true })
	H.step(0.3)
	gone("SwapTask")
	H.eq(F.find("PayText").Text, "+500")
	H.step(2)
	H.eq(F.find("GoalBar"):FindFirstChildWhichIsA("TextLabel").Text, "0 / 4")
	assert(F.find("SwapTask"), "the next job cannot be swapped")
end)

H.test("power buttons appear when won, answer once and count down", function()
	F.boot({ empty = true })
	gone("Power_dash")
	F.set("xp", F.xp(16, 0))
	H.step(1)
	local got = {}
	local stop = ui("powerPressed", function(id) table.insert(got, id) end)
	local function push(id) H.signal(F.find("Power_" .. id), "InputBegan"):Fire({ UserInputType = H.roblox.Enum.UserInputType.Touch }) H.step(0.1) end
	push("dash") push("sense") push("veil")
	H.eq(table.concat(got, ","), "dash,sense,veil")
	ui("powerCooldown", "veil", 8)
	push("veil")
	H.eq(#got, 3, "pressed while it rests")
	H.eq(F.find("Time", F.find("Power_veil")).Text, "8")
	H.step(8.2)
	push("veil")
	ui("powerCooldown", "dash", 60)
	ui("powerCooldown", "dash", 0)
	push("dash")
	H.eq(#got, 5, "ready again")
	F.client(stop)
	push("dash")
	H.eq(#got, 5, "still listening")
end)

H.test("a level, its power and its rank come one after another, wait for windows and go on with a tap", function()
	F.boot()
	F.open("bag")
	F.fire("Fx", "KeeperLevel", { level = 16, rank = 4, rankUp = true, powers = { "veil" } })
	H.step(1)
	gone("LevelUp")
	F.press("Close")
	H.step(0.8)
	assert(F.find("LevelUp") and not F.find("NewPower"), "the level comes first")
	H.step(2)
	assert(F.find("NewPower") and not F.find("LevelUp"), "then the power")
	assert(not F.client(F.UI.isOpen), "it must not count as a window")
	tap()
	H.step(1)
	assert(F.find("NewRank") and not F.find("NewPower"), "then the rank")
	H.step(5)
	gone("NewRank")
	H.eq(#H.warnings, 0, table.concat(H.warnings, "\n"))
end)

H.test("challenges: hops, stones and the eye", function()
	F.boot({ lang = "en" })
	local s = { temper = "restless", species = "Emberscribe", tier = 3, total = 3, done = 1 }
	ui("challenge", s)
	H.step(0.3)
	local function lit() local n = 0 for _, d in F.find("Challenge"):GetChildren() do if d.Name == "Dot" and d:FindFirstChild("Icon") then n += 1 end end return n end
	H.eq(lit(), 1)
	s.done = 2
	ui("challenge", s)
	H.step(0.3)
	H.eq(lit(), 2)
	F.open("bag")
	gone("Challenge")
	F.press("Close")
	assert(F.find("Challenge"), "does not come back")
	s.won = true
	ui("challenge", s)
	H.step(0.3)
	H.eq(F.find("What", F.find("Challenge")).Text, "You won it. Pick it up")
	ui("challenge", { temper = "sealed", species = "Emberscribe", tier = 1, total = 5, lit = 20, ends = H.epoch + H.now + 9 })
	H.step(0.3)
	H.eq(lit(), 2, "stones 3 and 5")
	assert(F.find("SealTime"), "no time left on the seal")
	ui("challenge", { temper = "watching", species = "VeilOracle", tier = 2, phase = 0 })
	local seen = {}
	for _ = 1, 40 do
		H.step(0.25)
		seen[F.find("What", F.find("Challenge")).Text] = true
	end
	assert(seen["Freeze. It is watching"] and seen["It isn't looking. Get closer"], "the eye does not follow the clock")
	ui("challenge", nil)
	H.step(0.3)
	gone("Challenge")
end)

H.test("a trial: countdown, clock, the medal in reach, leaving and the result", function()
	F.boot({ lang = "en" })
	local s = { id = "forest", ring = 0, rings = 9, start = H.epoch + H.now + 3 }
	ui("trial", s)
	H.step(0.3)
	H.eq(F.find("Countdown").Text, "3")
	H.step(4.5)
	gone("Countdown")
	s.ring = 4
	ui("trial", s)
	H.step(0.2)
	H.eq(F.find("Rings").Text, "Ring 4 of 9")
	assert(string.find(F.find("MedalTime"):FindFirstChildWhichIsA("TextLabel").Text, "Gold"), "gold is still in reach")
	H.step(31)
	assert(string.find(F.find("MedalTime"):FindFirstChildWhichIsA("TextLabel").Text, "Silver"), "gold is gone")
	F.press("LeaveTrial")
	called("LeaveTrial")
	s.result = { time = 34.2, medal = 2, best = 34.2, first = true }
	ui("trial", s)
	H.step(0.4)
	gone("Clock")
	H.eq(F.find("Time", F.find("TrialResult")).Text, "0:34.2")
	H.step(6)
	gone("TrialResult")
end)

H.test("rewards queue, and never two at once", function()
	F.boot()
	ui("reward", { kind = "chest", id = "gilded", coins = 600, gems = 2 })
	ui("reward", { kind = "memory", id = "forest", gems = 5, found = 4, total = 6 })
	H.step(0.5)
	local text = F.find("Title", F.find("Reward")).Text
	H.step(2.2)
	assert(F.find("Title", F.find("Reward")).Text ~= text, "the second one did not come")
	H.step(4)
	gone("Reward")
end)

H.test("a card that breaks does not hold back the next ones", function()
	F.boot()
	ui("reward", { kind = "chest", id = {}, coins = 1 })
	ui("reward", { kind = "chest", id = "old", coins = 5 })
	H.step(1)
	assert(F.find("Reward"), "the queue stopped")
	H.eq(#H.warnings, 1)
	table.clear(H.warnings)
end)

H.test("growth, gift and memories", function()
	F.boot()
	F.press("Open_growth")
	assert(F.find("Tree"), "points to spend: talents first")
	F.press("Talent_ward")
	F.press("Spend")
	called("SpendTalent", "ward")
	F.press("Reset")
	assert(not F.called("ResetTalents"), "reset without asking")
	F.press("Yes")
	called("ResetTalents")
	F.set("talents", { insight = 4, yield = 3 })
	H.step(0.2)
	F.calls = {}
	F.press("Spend")
	assert(not F.called("SpendTalent"), "spent without points")
	F.press("Tab_trials")
	F.press("Go_forest")
	called("Travel", "forest")
	F.open("trials")
	F.press("Go_frost")
	assert(F.find("Go_desert"), "a closed world leads to the map")
	F.open("quests")
	gone("Choose_gems") -- already taken today
	F.set("gift", F.current.gift - 1)
	F.replies.ClaimGift = function() F.set("gift", F.current.gift) return { ok = true, data = { id = "gems", gems = 12 } } end
	F.open("quests")
	F.press("Choose_gems")
	called("ClaimGift", "gems")
	H.step(1)
	assert(F.find("Taken"), "nothing after the gift")
	F.open("album")
	H.eq(F.find("Count", F.find("Album_forest")).Text, "3 / 6")
	gone("Tree")
	assert(not F.find("Piece1", F.find("Album_forest")) and F.find("Piece2", F.find("Album_forest")), "the wrong piece is uncovered")
end)

H.finish()
