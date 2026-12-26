--!strict
-- Cartoon pictures of the cosmetics (Config/Cosmetics), by id: { sky = { top, bottom }, parts = groups (see Pen) }.
local Motion = require(script.Motion)
local Places = require(script.Places)

local all: { [string]: { sky: { Color3 }, parts: { any } } } = table.clone(Motion)
for id, drawing in Places do
	all[id] = drawing
end
return all
