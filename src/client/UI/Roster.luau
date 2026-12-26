--!strict
-- Stored objects and the card that shows one (pedestal picker, storage, trade).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Economy = require(Shared.Logic.Economy)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Locale = require(Shared.Locale)
local Parts = require(script.Parent.Parts)
local Portrait = require(script.Parent.Portrait)
local Products = require(Shared.Config.Products)
local Request = require(script.Parent.Request)
local Store = require(script.Parent.Parent.Store)
local Theme = require(script.Parent.Theme)
local T = Locale.t

local Roster = {}

local function level(upgrade: string): number
	return (Store.get("upgrades") or {})[upgrade] or 0
end

function Roster.open(slot: number): boolean
	return Economy.slotOpen(slot, level("land"), (Store.get("stats") or {}).rebirths or 0)
end

-- First open pedestal with nothing on it.
function Roster.freeSlot(): number?
	local slots = Store.get("slots") or {}
	for i = 1, Economy.SLOTS do
		if Roster.open(i) and not slots[tostring(i)] then
			return i
		end
	end
	return nil
end

function Roster.capacity(): number
	local passes = Store.get("passes") or {}
	return Economy.upgradeValue("den", level("den")) + (if passes.vip then Products.VIP_DEN else 0) + (if passes.den then Products.DEN_PASS else 0)
end

-- What the object earns with its variant and level, before plot bonuses.
function Roster.income(o: Economy.Object): number
	return Economy.objectIncome(o, level("prism"))
end

-- The objects that are earning right now.
function Roster.working(): { Economy.Object }
	local creatures, away, out = Store.get("creatures") or {}, Store.get("away") or {}, {}
	for _, uid in Store.get("slots") or {} do
		if creatures[uid] and not away[uid] then
			table.insert(out, creatures[uid])
		end
	end
	return out
end

-- Best earner first, then uid so nothing jumps around.
function Roster.stored(): { any }
	local placed = {}
	for _, uid in Store.get("slots") or {} do
		placed[uid] = true
	end
	local out = {}
	for uid, o in Store.get("creatures") or {} do
		if not placed[uid] then
			table.insert(out, { key = uid, object = o, income = Roster.income(o) })
		end
	end
	table.sort(out, function(a: any, b: any)
		return if a.income ~= b.income then a.income > b.income else a.key < b.key
	end)
	return out
end

-- o: { text, color, action, args() } = one request button, or { select = fn(key) } = the card itself is a button
function Roster.card(parent: Instance, item: any, o: { [string]: any }): any
	local object = item.object
	local card = Kit.card(parent, { Name = "Card_" .. item.key })
	local bottom = if o.action then 66 else 6
	local pic, view = Parts.picture(card, object.species, { Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -bottom - 54) })
	local lock = Icons.new(pic, "lock", 28, { Position = UDim2.new(1, -32, 0, 4), ZIndex = 3 })
	local setVariant = Parts.variant(pic, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -4), ZIndex = 3 })
	Kit.text(card, T("species_" .. object.species), 19, { Name = "Name", center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -bottom - 27), Size = UDim2.new(1, -12, 0, 19) })
	local line = Kit.text(card, "", 16, { Name = "Line", center = true, TextColor3 = Theme.good, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -bottom - 7), Size = UDim2.new(1, -4, 0, 16) })
	local button: Kit.Button? = nil
	local ring: UIStroke? = nil
	if o.select then
		local pick: any = o.select
		local hit = Kit.new("TextButton", { Name = "Pick_" .. item.key, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6 }, card)
		hit.Activated:Connect(function()
			Kit.clicked:Fire()
			pick(item.key)
		end)
		ring = card:FindFirstChildOfClass("UIStroke")
	else
		local args = o.args :: () -> (string, number)
		button = Kit.button(card, { Name = "Go_" .. item.key, text = o.text, textSize = 20, color = o.color, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 54), onClick = function()
			Request(button, o.action, args())
		end })
	end
	return { root = card, view = view, line = line, lock = lock, setVariant = setVariant, button = button, ring = ring }
end

function Roster.update(row: any, item: any)
	local o = item.object
	row.lock.Visible = o.locked == true
	if row.ring then
		row.ring.Color = if item.selected then Theme.ramp.orange.face else Theme.edge
		row.ring.Thickness = if item.selected then 4 else 2
	end
	Portrait.set(row.view, o.species, o.level, o.mutation)
	row.setVariant(o.mutation)
	row.line.Text = `{T("ui_level", { n = o.level })} · {Parts.rate(Roster.income(o))}`
end

return Roster
