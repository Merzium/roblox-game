--!strict
-- "You are what you eat": the dominant element of a Wildling's diet picks its evolved form.
export type Form = { id: string, element: string?, income: number, color: Color3, secret: boolean? }

local list: { Form } = {
	{ id = "base", income = 1, color = Color3.fromRGB(255, 255, 255) },
	{ id = "prime", income = 2.6, color = Color3.fromRGB(255, 214, 82) }, -- diet == own element
	{ id = "verdant", element = "leaf", income = 2.2, color = Color3.fromRGB(98, 214, 84) },
	{ id = "solar", element = "sun", income = 2.2, color = Color3.fromRGB(255, 150, 46) },
	{ id = "glacial", element = "frost", income = 2.2, color = Color3.fromRGB(118, 208, 255) },
	{ id = "mystic", element = "arcane", income = 2.2, color = Color3.fromRGB(186, 104, 255) },
	{ id = "prismatic", income = 4, color = Color3.fromRGB(255, 120, 214), secret = true }, -- perfectly balanced diet
}

local byId: { [string]: Form } = {}
for _, f in list do
	byId[f.id] = f
end

return {
	list = list,
	byId = byId,
	elements = { "leaf", "sun", "frost", "arcane" },
	DOMINANT = 0.55, -- share of the diet needed for a pure form
	BALANCED = 0.18, -- every element at or above this share = prismatic
}
