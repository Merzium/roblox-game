--!strict
-- The album: each zone is a picture in pieces, and every memory found there uncovers one. A whole one pays for ever.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Art = require(UI.Art)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Secrets = require(Shared.Config.Secrets)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

return function(ctx: any)
	local small = ctx.compact
	local percent = Secrets.FRAGMENT_BONUS * 100
	Kit.text(ctx.body, T("ui_album_note", { n = percent }), if small then 17 else 19, { Name = "Note", wrap = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -12, 0, 44) })
	local g = Kit.group(ctx.body, { Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 1, -48) })
	local pages: { [string]: any } = {}
	for i, zone in Secrets.FRAGMENT_ZONES do
		local n = #Secrets.FRAGMENT_ZONES
		local foot = if small then 56 else 78
		local card = Kit.card(g, { Name = "Album_" .. zone, Position = UDim2.new((i - 1) / n, if i == 1 then 2 else 5, 0, 2), Size = UDim2.new(1 / n, -8, 1, -4) })
		local art = Kit.group(card, { Name = "Art", ClipsDescendants = true, Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -foot - 10) })
		Art.island(art, Art.scenes[zone], if small then 158 else 236)
		local total = Secrets.FRAGMENTS[zone]
		local rows = math.ceil(total / 2)
		local tiles: { Frame } = {}
		for k = 1, total do
			local row, col = (k - 1) // 2, (k - 1) % 2
			local wide = k == total and total % 2 == 1 -- an odd last piece takes the whole row
			local tile = Kit.box(art, { Name = "Piece" .. k, ZIndex = 5, BackgroundColor3 = if (row + col) % 2 == 0 then Theme.navy else Theme.well, Position = UDim2.fromScale(col / 2, row / rows), Size = UDim2.new(if wide then 1 else 0.5, 1, 1 / rows, 1), line = 2 })
			Icons.new(tile, "memory", if small then 30 else 46, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), tint = Theme.soft })
			tiles[k] = tile
		end
		local size = if small then 17 else 21
		Kit.text(card, T("biome_" .. zone), size, { Name = "Name", center = true, Position = UDim2.new(0, 6, 1, -foot + 2), Size = UDim2.new(1, -12, 0, size) })
		local count = Kit.text(card, "", size, { Name = "Count", center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, if small then -9 else -14), Size = UDim2.new(1, -12, 0, size) })
		pages[zone] = { tiles = tiles, count = count, total = total }
	end
	ctx.maid.add(Store.changed("fragments", function(have: { [string]: boolean })
		for zone, page in pages do
			local found = 0
			for k, tile in page.tiles do
				local own = have[zone .. k] == true
				found += if own then 1 else 0
				tile.Visible = not own
			end
			local whole = found == page.total
			page.count.Text = if whole then T("ui_album_done", { n = percent }) else `{found} / {page.total}`
			page.count.TextColor3 = if whole then Theme.good else Theme.soft
		end
	end))
end
