--!strict
local C = {}
C.defaults = table.freeze({
	Gas = "Up",
	Brake = "Down",
	Left = "Left",
	Right = "Right",
	Drift = "LeftShift",
	Boost = "LeftControl",
	Reset = "R",
	Restart = "Return",
	Camera = "C",
	Settings = "K",
	Trace = "T",
})
C.order = { "Gas", "Brake", "Left", "Right", "Drift", "Boost", "Reset", "Restart", "Camera", "Settings", "Trace" }
function C.bind(map: { [string]: string }, action: string, key: string): boolean
	if not (C.defaults :: { [string]: string })[action] or key == "" or key == "Unknown" or key == "Escape" then
		return false
	end
	for a, k in pairs(map) do
		if k == key and a ~= action then
			return false
		end
	end
	map[action] = key
	return true
end
-- Client may send a sequence and six held keys ONLY; never a transform, clock or checkpoint.
function C.valid(seq: any, mask: any, last: number): boolean
	return typeof(seq) == "number"
		and seq > last
		and seq <= 2147483647
		and seq % 1 == 0
		and typeof(mask) == "number"
		and mask >= 0
		and mask <= 255
		and mask % 1 == 0
end
function C.decode(mask: number)
	local function on(bit: number)
		return bit32.band(mask, bit) ~= 0
	end
	return {
		gas = on(1),
		brake = on(2),
		steer = (if on(8) then 1 else 0) - (if on(4) then 1 else 0),
		drift = on(16),
		boost = on(32),
		reset = on(64),
		restart = on(128),
	}
end
return C
