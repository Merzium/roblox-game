--!strict
-- What an entity is made of. Enough of the same origin on the pedestals of a plot resonate: those entities earn more
-- (Economy.resonance). The origin also decides how it appears (CreatureController) and its voice (AudioController).
export type Origin = { id: string, color: Color3 }

local list: { Origin } = {
	{ id = "infernal", color = Color3.fromRGB(255, 106, 43) },
	{ id = "celestial", color = Color3.fromRGB(255, 226, 150) },
	{ id = "void", color = Color3.fromRGB(154, 107, 255) },
	{ id = "ancient", color = Color3.fromRGB(79, 224, 180) },
	{ id = "machine", color = Color3.fromRGB(87, 214, 255) },
	{ id = "nightmare", color = Color3.fromRGB(255, 92, 146) },
}

local byId: { [string]: Origin } = {}
for _, o in list do
	byId[o.id] = o
end

return {
	list = list,
	byId = byId,
	STEPS = { { count = 3, bonus = 0.15 }, { count = 5, bonus = 0.3 }, { count = 8, bonus = 0.5 } }, -- the highest reached counts
}
