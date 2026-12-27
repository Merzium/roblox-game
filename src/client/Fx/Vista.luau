--!strict
-- Lookouts (tag Vista): the first time in the session, the name of the place and a slow opening of the view.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Locale = require(ReplicatedStorage.Shared.Locale)

local Client = script.Parent.Parent
local Anim = require(script.Parent.Anim)
local Audio = require(Client.Controllers.AudioController)
local Camera = require(script.Parent.Camera)
local Tagged = require(script.Parent.Tagged)
local UI = require(Client.UI) :: any
local Where = require(script.Parent.Where)

local Vista = {}
local SCAN, MARGIN = 0.4, Vector3.new(4, 6, 4)
local GOLD = Color3.fromRGB(255, 226, 160)
local seen: { [string]: boolean } = {}

local function scan()
	local from = Where.position()
	if not from or UI.isOpen() then
		return
	end
	for part in Tagged.set("Vista") do
		local name = part:GetAttribute("Name")
		if type(name) == "string" and not seen[name] then
			local p, half = part.CFrame:PointToObjectSpace(from), part.Size / 2 + MARGIN
			if math.abs(p.X) < half.X and math.abs(p.Y) < half.Y and math.abs(p.Z) < half.Z then
				seen[name] = true
				UI.place(Locale.t(name), GOLD)
				Audio.play("discover", { pitch = 0.75, volume = 0.6 })
				Camera.breath(14, 5)
			end
		end
	end
end

function Vista.start()
	Anim.every(SCAN, scan)
end

return Vista
