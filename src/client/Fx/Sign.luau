--!strict
-- A small sign floating over a point of the world: a word, an icon or a row of dots. Always readable, never clickable.
--   local s = Sign.new(position, { text = "!", px = 60, color = c })   s:move(p)   s:dots(left, total)   s:destroy()
local Client = script.Parent.Parent
local Emit = require(script.Parent.Emit)
local Icons = require(Client.UI.Icons)
local Kit = require(Client.UI.Kit)

local Sign = {}
Sign.__index = Sign

export type Look = { text: string?, icon: string?, turn: number?, under: string?, px: number, color: Color3?, far: number? }
export type Sign = typeof(setmetatable({} :: { at: Attachment, gui: BillboardGui, box: Frame, pop: UIScale, text: TextLabel?, row: { Frame }, shown: string }, Sign))

function Sign.new(position: Vector3, look: Look): Sign
	local px = look.px
	local at = Instance.new("Attachment")
	at.Name, at.CFrame = "Sign", CFrame.new(position)
	local gui = Instance.new("BillboardGui")
	gui.Size, gui.AlwaysOnTop, gui.LightInfluence, gui.MaxDistance, gui.Adornee = UDim2.fromOffset(200, px + 40), true, 0, look.far or 120, at
	local box = Kit.group(gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) })
	local pop = Kit.new("UIScale", {}, box)
	local label: TextLabel?
	if look.icon then
		Icons.new(box, look.icon, px, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Rotation = look.turn or 0 })
	end
	if look.text or look.under then
		local size = if look.icon then 22 else px
		label = Kit.text(box, look.text or look.under or "", size, { outlined = true, center = true, TextColor3 = look.color, Position = UDim2.fromOffset(0, if look.icon then px + 2 else 0) })
	end
	gui.Parent, at.Parent = at, Emit.root()
	return setmetatable({ at = at, gui = gui, box = box, pop = pop, text = label, row = {}, shown = "" }, Sign)
end

function Sign.move(self: Sign, position: Vector3)
	self.at.CFrame = CFrame.new(position)
end

function Sign.write(self: Sign, text: string)
	if self.text and self.shown ~= text then
		self.shown = text
		self.text.Text = text
	end
end

-- total dots, the first `left` of them lit
function Sign.dots(self: Sign, left: number, total: number, color: Color3)
	local key = `{left}/{total}`
	if self.shown == key then
		return
	end
	self.shown = key
	for i = #self.row + 1, total do
		self.row[i] = Kit.box(self.box, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, (i - (total + 1) / 2) * 26, 1, -4), Size = UDim2.fromOffset(18, 18), radius = 9, line = 3 })
	end
	for i, dot in self.row do
		dot.BackgroundColor3 = if i <= left then color else Color3.fromRGB(70, 62, 96)
	end
end

-- Pops in with an overshoot.
function Sign.bounce(self: Sign)
	self.pop.Scale = 0.2
	Kit.tween(self.pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end

function Sign.show(self: Sign, on: boolean)
	self.gui.Enabled = on
end

function Sign.destroy(self: Sign)
	self.at:Destroy()
end

return Sign
