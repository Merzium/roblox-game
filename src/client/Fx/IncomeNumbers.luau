--!strict
-- Green "+n" that pops over each object of my plot: its share of the real income since the last pop.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Economy = require(Shared.Logic.Economy)
local Format = require(Shared.Format)

local Client = script.Parent.Parent
local Anim = require(script.Parent.Anim)
local Emit = require(script.Parent.Emit)
local Kit = require(Client.UI.Kit)
local Store = require(Client.Store)
local UI = require(Client.UI) :: any
local Where = require(script.Parent.Where)

local IncomeNumbers = {}
local EVERY, VIEW, LENGTH = 3, 90, 1.2
local GREEN = Color3.fromRGB(120, 255, 96)
type Label = { at: Attachment, gui: BillboardGui, text: TextLabel, pop: UIScale }
local free: { Label } = {}

local function make(): Label
	local at = Instance.new("Attachment")
	at.Name = "Income"
	local gui = Instance.new("BillboardGui")
	gui.Size, gui.LightInfluence, gui.MaxDistance, gui.Adornee = UDim2.fromOffset(140, 40), 0, VIEW + 20, at
	local text = Kit.text(gui, "", 30, { outlined = true, center = true, TextColor3 = GREEN, Position = UDim2.fromOffset(0, 5) })
	local pop = Kit.new("UIScale", {}, text)
	gui.Parent = at
	return { at = at, gui = gui, text = text, pop = pop }
end

local function show(position: Vector3, amount: number)
	local label = table.remove(free) or make()
	label.at.Parent = Emit.root()
	label.text.Text = "+" .. (if amount < 10 then string.format("%.1f", amount) else Format.number(amount))
	Anim.run(LENGTH, function(u)
		label.at.CFrame = CFrame.new(position + Vector3.new(0, 6 + 3 * u, 0))
		label.pop.Scale = if u < 0.75 then Anim.back(math.min(1, u * 5)) else (1 - u) * 4
	end, function()
		label.at.Parent = nil
		table.insert(free, label)
	end)
end

local function round()
	local from, island = Where.position(), Where.myIsland()
	local creatures, slots, away, income = Store.get("creatures"), Store.get("slots"), Store.get("away") or {}, Store.get("income") or 0
	if not from or not island or not creatures or not slots or income <= 0 or UI.isOpen() then
		return
	end
	local list, sum = {}, 0
	for i, uid in slots do
		local c, slot = creatures[uid], Where.piece(island, "Slots/Slot" .. i)
		if c and slot and not away[uid] then
			local own = Economy.objectIncome(c, (Store.get("upgrades") or {}).prism)
			sum += own
			table.insert(list, { slot = slot, own = own })
		end
	end
	for i, row in list do
		if (row.slot.Position - from).Magnitude < VIEW then
			task.delay((i - 1) * 0.12, show, row.slot.Position, income * EVERY * row.own / sum)
		end
	end
end

function IncomeNumbers.start()
	task.spawn(function()
		while true do
			task.wait(EVERY)
			round()
		end
	end)
end

return IncomeNumbers
