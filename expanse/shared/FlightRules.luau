local M = {}
function M.keys(legacy)
	local k = table.clone(legacy)
	k.defaults = table.clone(k.defaults)
	k.order = table.clone(k.order)
	k.defaults.Burn = "Space"
	k.defaults.Skill = "F"
	table.insert(k.order, "Burn")
	table.insert(k.order, "Skill")
	function k.valid(n, m, last)
		return legacy.valid(n, if type(m) == "number" then m % 128 else m, last)
			and m >= 0
			and m <= 1023
			and bit32.band(m, 128) == 0
	end
	function k.decode(m)
		local i = legacy.decode(m)
		i.burn = bit32.btest(m, 256)
		i.skill = bit32.btest(m, 512)
		return i
	end
	function k.bind(map, a, key)
		if not k.defaults[a] or key == "Escape" or key == "Unknown" or table.find({ "W", "A", "S", "D", "X" }, key) then
			return false
		end
		for b, v in pairs(map) do
			if b ~= a and v == key then
				return false
			end
		end
		map[a] = key
		return true
	end
	return k
end
function M.fleet(old)
	local f = table.clone(old)
	f.craft = table.clone(old.craft)
	for id, name in pairs({
		Sable = "바스티온 · 안정화",
		Iris = "니들 · 펄스 도약",
		Tern = "베일 · 고각 선회",
	}) do
		f.craft[id] = table.clone(old.craft[id])
		f.craft[id].title = name
	end
	function f.tune(base, p, id, rank)
		local c = old.tune(base, p, id, rank)
		c.class = id
		c.top *= 1.75
		c.acceleration *= 1.72
		c.brake = 117
		c.steering = if id == "Iris" then 1.98 elseif id == "Tern" then 1.78 else 1.56
		c.response = if id == "Iris" then 9 elseif id == "Tern" then 7.5 else 5.6
		c.grip *= if id == "Sable" then 1.18 elseif id == "Iris" then 0.84 else 0.72
		c.steering *= 1 + 0.005 * p.parts[4]
		c.laps = 2
		c.timeout = 275
		return c
	end
	return f
end
return M
