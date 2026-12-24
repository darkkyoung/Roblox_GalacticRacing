local C = require("../apex_s/shared/Circuit")
local P = require("../apex_s/shared/Pilot")(require("../src/shared/Tune"), require("../expanse/shared/Contact"))
local function drive(t, id, boost)
	local s = P.new(t, id, 1)
	local hits, extra, uses = 0, 0, 0
	for _ = 1, 60 * 300 do
		local road = t.project(s.t, s.x, s.z)
		local a = t.sample(s.d + math.max(28, s.speed * 0.45))
		local err = math.atan2(a.z - s.z, a.x - s.x) - s.yaw
		err = math.atan2(math.sin(err), math.cos(err))
		local aim = err - s.turn * 0.075 - s.slip * 0.42
		local turn = if aim > 0.031 then 8 elseif aim < -0.031 then 4 else 0
		local danger = 0
		for j = 0, 4 do
			danger = math.max(danger, math.abs(t.sample(s.d + 30 + j * 41).curve))
		end
		local drift = boost and math.abs(road.curve) > 0.003 and math.abs(err) > 0.12 and turn ~= 0
		local brake = s.speed > math.max(94, math.sqrt(154 / math.max(0.00001, danger)) * (if boost then 1.19 else 1))
		local use = boost and danger < 0.002 and s.charge >= 0.99999
		local mask = (if brake then 2 else 1) + turn + (if drift then 16 else 0) + (if use then 32 else 0)
		P.step(t, s, mask)
		if s.collision then
			hits += 1
		end
		if s.bonus then
			extra += 1
		end
		if s.boost > 1.82 and use then
			uses += 1
		end
		if s.finish then
			break
		end
	end
	print(
		string.format(
			"%s,%s,%s,%.3f,%d,%d,%d,%d",
			t.spec.theme,
			id,
			if boost then "mixed" else "steer",
			s.finish or -1,
			hits,
			extra,
			uses,
			s.gate
		)
	)
end
print("route,hull,inputs,seconds,contact_ticks,bonus_ticks,boosts,gates")
for k = 1, 3 do
	for _, id in ipairs({ "Sable", "Iris", "Tern", "Manta", "Vector", "Anvil" }) do
		for _, b in ipairs({ false, true }) do
			drive(C.get(k), id, b)
		end
	end
end
