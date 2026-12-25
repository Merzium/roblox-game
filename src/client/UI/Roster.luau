--!strict
-- Lists of seeds and den Wildlings and the card both use (nest picker, bag, trade).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Economy = require(Shared.Logic.Economy)
local Growth = require(Shared.Logic.Growth)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Locale = require(Shared.Locale)
local Parts = require(script.Parent.Parts)
local Portrait = require(script.Parent.Portrait)
local Request = require(script.Parent.Request)
local Store = require(script.Parent.Parent.Store)
local Theme = require(script.Parent.Theme)
local T = Locale.t

local Roster = {}

-- First unlocked nest without a resident.
function Roster.freeNest(): number?
	local slots, upgrades = Store.get("slots") or {}, Store.get("upgrades") or {}
	for i = 1, Economy.upgradeValue("slots", upgrades.slots or 0) do
		if not slots[tostring(i)] then
			return i
		end
	end
	return nil
end

-- Rarest first, then better stats, then uid so nothing jumps around.
local function sorted(items: { any }): { any }
	table.sort(items, function(a: any, b: any)
		local ra = Growth.rarityOf(a.species).order :: number
		local rb = Growth.rarityOf(b.species).order :: number
		if ra ~= rb then
			return ra > rb
		elseif a.stars ~= b.stars then
			return a.stars > b.stars
		end
		return a.key < b.key
	end)
	return items
end

function Roster.seeds(): { any }
	local out = {}
	for uid, s in Store.get("seeds") or {} do
		table.insert(out, { key = uid, species = s.species, seed = true, wild = s.wild, stats = s.stats, stars = Parts.starCount(s.stats) })
	end
	return sorted(out)
end

function Roster.den(): { any }
	local placed = {}
	for _, uid in Store.get("slots") or {} do
		placed[uid] = true
	end
	local out = {}
	for uid, c in Store.get("creatures") or {} do
		if not placed[uid] then
			table.insert(out, { key = uid, species = c.species, creature = c, stats = c.stats, stars = Parts.starCount(c.stats), locked = c.locked })
		end
	end
	return sorted(out)
end

-- o: { text, color, action, args() } = one request button, or { select = fn(key) } = the card itself is a button
function Roster.card(parent: Instance, item: any, o: { [string]: any }?): any
	local card = Kit.card(parent, { Name = "Card_" .. item.key })
	local bottom = if o and o.action then 66 else 6
	local pic, view = Parts.picture(card, item.species, { Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -bottom - 54) })
	local kind = Icons.new(pic, "seed", 30, { Position = UDim2.new(1, -34, 0, 4), ZIndex = 3 })
	kind.Visible = item.seed == true
	local lock = Icons.new(pic, "lock", 28, { Position = UDim2.new(1, -32, 0, 4), ZIndex = 3 })
	local name = Kit.text(card, T("species_" .. item.species), 19, { Name = "Name", center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -bottom - 27), Size = UDim2.new(1, -12, 0, 19) })
	local line = Kit.text(card, "", 15, { Name = "Line", center = true, TextColor3 = Theme.soft, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -bottom - 8), Size = UDim2.new(1, -4, 0, 15) })
	Parts.starTag(pic, item.stars, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -4), ZIndex = 3 })
	local button: Kit.Button? = nil
	local ring: UIStroke? = nil
	if o and o.select then
		local pick: any = o.select
		local hit = Kit.new("TextButton", { Name = "Pick_" .. item.key, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6 }, card)
		hit.Activated:Connect(function()
			Kit.clicked:Fire()
			pick(item.key)
		end)
		ring = card:FindFirstChildOfClass("UIStroke")
	elseif o then
		local args = o.args :: () -> (string, number)
		button = Kit.button(card, { Name = "Go_" .. item.key, text = o.text, textSize = 20, color = o.color, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 54), onClick = function()
			Request(button, o.action, args())
		end })
	end
	return { root = card, view = view, name = name, line = line, lock = lock, button = button, ring = ring }
end

function Roster.update(row: any, item: any)
	local c = item.creature
	row.lock.Visible = item.locked == true
	if row.ring then
		row.ring.Color = if item.selected then Theme.ramp.orange.face else Theme.edge
		row.ring.Thickness = if item.selected then 4 else 2
	end
	if c then
		Portrait.set(row.view, c.species, c.stage, c.form, c.mutation)
		row.line.Text = (if c.stage >= 4 then T("form_" .. c.form) else T("stage_" .. c.stage)) .. (if c.mutation ~= "none" then " · " .. T("mutation_" .. c.mutation) else "")
	else
		Portrait.set(row.view, item.species, 1, "base", "none")
		row.line.Text = T(if item.wild then "ui_seed_wild" else "ui_seed_shop")
	end
end

return Roster
