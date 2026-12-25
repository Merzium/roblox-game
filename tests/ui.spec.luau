-- The real client UI in the mock engine: every panel in both languages, full and new save, every kind of button.
-- Layout is checked separately by tools/ui_render.mjs.
local fs = require("@lune/fs")
local F = require("../tools/ui_fixture")
local H = F.H

local PANELS = {
	{ "nest", { slot = 1 } }, { "nest", { slot = 2 } }, { "nest", { slot = 4 } }, { "nest", { slot = 5 } }, { "nest", { slot = 7 } }, { "nest", { slot = 12 } },
	{ "bag" }, { "bag", { tab = "seeds" } }, { "bag", { tab = "den" } }, { "codex" }, { "codex", { tab = "mutations" } },
	{ "quests" }, { "quests", { tab = "weekly" } }, { "quests", { tab = "achievements" } },
	{ "market" }, { "cosmetics" }, { "robux" }, { "upgrades" }, { "map" }, { "map", { tab = "worlds" } }, { "players" }, { "trade" },
	{ "boards" }, { "boards", { tab = "codex" } }, { "boards", { tab = "defended" } }, { "altar" }, { "settings" }, { "inventory" },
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
	F.press("GoalClaim")
	called("ClaimQuest", "d_feed")
	for _, id in { "bag", "codex", "quests", "shop", "map", "upgrades", "settings" } do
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

H.test("nest: feed, amounts, evolve, store, plant and live updates", function()
	F.boot()
	F.open("nest", { slot = 1 })
	F.press("Feed_berry")
	called("Feed", 1, "berry", 5)
	F.press("Amount25")
	F.press("Feed_berry")
	called("Feed", 1, "berry", 24)
	F.calls = {}
	F.press("Feed_starfruit")
	assert(not F.called("Feed"), "fed something the player does not have")
	F.press("Evolve")
	called("Evolve", 1)
	F.set("items", {})
	H.step(0.2)
	F.calls = {}
	F.press("Evolve")
	assert(not F.called("Evolve"), "evolved without materials")
	F.press("ToDen")
	called("Store", 1)
	assert(not F.client(F.UI.isOpen), "nest stays open after storing")
	-- diet prediction follows the creature
	F.open("nest", { slot = 4 })
	F.client(function() H.require(H.game.ReplicatedStorage.Shared.Locale).setLanguage("en") end)
	local c = F.current.creatures
	c.c4.diet = { leaf = 10, sun = 990, frost = 0, arcane = 0 }
	F.set("creatures", c)
	H.step(0.2)
	assert(string.find(F.find("FormText").Text, "Solar"), F.find("FormText").Text)
	F.open("nest", { slot = 7 })
	F.press("Go_s2")
	called("Plant", "s2", 7)
	F.press("Go_d2")
	called("Place", "d2", 7)
	local slots = table.clone(F.current.slots)
	slots["7"] = "d2"
	F.set("slots", slots)
	H.step(0.2)
	assert(F.find("ToDen"), "the picker did not give way to the Wildling")
	F.open("nest", { slot = 12 })
	F.press("ToUpgrades")
	assert(F.find("Buy_slots"), "upgrades did not open")
end)

H.test("bag: place, lock and a release that asks first", function()
	F.boot()
	F.open("bag", { tab = "den" })
	F.press("Pick_d1")
	F.press("Lock")
	called("SetLocked", "d1", false)
	F.press("Release")
	gone("Dialog") -- locked: the button is off
	F.press("Pick_d2")
	F.press("PlaceNow")
	called("Place", "d2", 7)
	F.press("Release")
	assert(not F.called("Release"), "released without asking")
	F.press("No")
	assert(not F.called("Release") and F.client(F.UI.isOpen), "cancel must change nothing")
	F.press("Release")
	F.press("Yes")
	called("Release", "d2")
end)

H.test("shop, market, cosmetics, upgrades and Robux", function()
	F.boot()
	F.open("bag", { tab = "seeds" })
	F.press("Pick_s4")
	F.press("SellEgg")
	called("SellEgg", "s4")
	F.open("market")
	F.press("SellSome_emberpepper")
	called("SellItem", "emberpepper", 3)
	F.press("SellAll_berry")
	called("SellItem", "berry", 24)
	F.press("SellAll_amberSap")
	called("SellItem", "berry", 24) -- materials ask first
	F.press("Yes")
	called("SellItem", "amberSap", 14)
	F.open("cosmetics")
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
	F.press("Buy_backpack")
	called("BuyUpgrade", "backpack")
	F.calls = {}
	F.press("Buy_slots")
	assert(not F.called("BuyUpgrade"), "bought without enough coins")
end)

H.test("quests, map, players, boards, altar and settings", function()
	F.boot()
	F.open("quests")
	F.press("Claim_d_feed")
	called("ClaimQuest", "d_feed")
	F.press("Tab_achievements")
	F.press("Claim_a_gather")
	called("ClaimAchievement", "a_gather")
	F.set("coins", 1e6)
	F.open("map")
	F.press("Area_desert3") -- the one before is closed
	assert(not F.called("UnlockBiome"), "skipped an area")
	F.press("Area_desert2")
	called("UnlockBiome", "desert2")
	F.press("Tab_worlds")
	F.press("Go_frost")
	called("UnlockBiome", "frost")
	F.press("Go_desert")
	called("Travel", "desert")
	assert(not F.client(F.UI.isOpen), "map stays open after travelling")
	F.open("players")
	F.press("Kudos_1002")
	called("GiveKudos", F.others[1])
	F.press("Trade_1003")
	called("TradeRequest", F.others[2])
	F.press("Visit_1004")
	called("Visit", F.others[3])
	F.replies.GetBoards = { ok = true, data = { coins = { { name = "Noa", value = 5 } }, codex = {}, defended = {} } }
	F.open("boards")
	assert(F.find("Rank1"), "board is empty")
	F.set("items", { amberSap = 99, sunstone = 99, frostCore = 99, starShard = 99 })
	F.open("altar")
	F.press("Make_Worldroot")
	called("Craft", "Worldroot")
	F.press("Make_Primordia")
	called("Craft", "Worldroot") -- tree 12 of 20: still off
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
	gone("Pick_d1") -- locked Wildlings cannot be offered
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
	F.others[1]:SetAttribute("Carrying", "Honeyowl|3|base|golden")
	F.fire("Fx", "StealStart", { island = 1, slot = 1, thief = "MaxPlays" })
	H.step(0.3)
	assert(string.find(F.find("AlarmText").Text, "MaxPlays"))
	F.others[1]:SetAttribute("Carrying", "")
	H.step(0.3)
	gone("Alarm")
	F.player:SetAttribute("CarryUntil", H.epoch + H.now + 30)
	F.player:SetAttribute("Carrying", "Honeyowl|3|base|golden")
	H.step(0.2)
	assert(F.find("CarryTime") and not F.find("Collect"), "hands full: only the way home")
	F.player:SetAttribute("Carrying", "")
	F.fire("Event", { id = "meteor", endsAt = H.epoch + H.now + 60, zone = "arena", phase = "active", targets = {}, points = 3 })
	H.step(0.2)
	F.press("EventGo")
	called("Travel", "arena")
	F.fire("Event", nil)
	H.step(0.2)
	gone("Event")
	F.fire("Fx", "Discover", { species = "Mossbun", form = "solar" })
	F.fire("Fx", "Discover", { species = "Twigfox", form = "base" })
	H.step(0.4)
	F.press("Yes")
	assert(F.find("Dialog"), "the second discovery was lost")
	F.press("Yes")
	gone("Dialog")
end)

H.test("a slow or failing server: one request at a time and a readable toast", function()
	F.boot({ lang = "en" })
	F.latency = 1
	F.replies.BuyUpgrade = { ok = false, err = "err_no_coins" }
	F.open("upgrades")
	F.calls = {}
	for _ = 1, 4 do F.press("Buy_backpack") end
	H.eq(#F.calls, 1, "requests while pending")
	H.step(1.2)
	F.latency = nil
	H.eq(F.find("Message").Text, "You need more coins")
	F.press("Buy_backpack")
	H.eq(#F.calls, 2, "usable again after the answer")
end)

H.test("numbers update in place, and opening panels leaves nothing behind", function()
	F.boot()
	F.open("market")
	local row = F.find("Sell_berry")
	F.set("items", { berry = 3 })
	H.step(0.2)
	assert(F.find("Sell_berry") == row, "row was rebuilt")
	gone("Sell_sunfruit")
	F.press("Close")
	H.step(1)
	local before = #F.gui:GetDescendants()
	for _ = 1, 5 do
		for _, p in PANELS do F.open(p[1], p[2]) end
		F.client(F.UI.close)
		H.step(1)
	end
	H.eq(#F.gui:GetDescendants(), before, "instances after 140 panels")
	-- Escape and the scrim close as well
	F.open("bag")
	H.signal(H.game:GetService("UserInputService"), "InputBegan"):Fire({ KeyCode = H.roblox.Enum.KeyCode.Escape, UserInputType = H.roblox.Enum.UserInputType.Keyboard }, false)
	H.step(0.2)
	assert(not F.client(F.UI.isOpen), "Escape did not close")
end)

H.finish()
