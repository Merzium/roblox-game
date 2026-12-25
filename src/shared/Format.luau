--!strict
local Format = {}
local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi" }

-- 1234 -> "1.23K". Truncates, so the UI never shows more than the player owns.
function Format.number(n: number): string
	if n < 1000 then
		return tostring(math.floor(n))
	end
	local tier = math.min(math.floor(math.log10(n) / 3 + 1e-9), #SUFFIX - 1)
	local v = n / 1000 ^ tier
	local decimals = if v < 10 then 2 elseif v < 100 then 1 else 0
	local p = 10 ^ decimals
	return string.format(`%.{decimals}f%s`, math.floor(v * p + 1e-6) / p, SUFFIX[tier + 1])
end

function Format.time(s: number): string
	s = math.max(0, math.ceil(s))
	if s >= 3600 then
		return string.format("%d:%02d:%02d", s // 3600, s % 3600 // 60, s % 60)
	end
	return string.format("%d:%02d", s // 60, s % 60)
end

return Format
