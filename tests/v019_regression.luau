-- Input-only playthrough. The driver sees the authored road and aims at a point ahead.
local C = require("../v019/shared/Circuit")
local I = require("../overdrive/shared/Ignition")
local P = require("../v019/shared/Pilot")(require("../src/shared/Tune"), require("../overdrive/shared/Contact"))
local function drive(t, id, mode)
	local boost = mode == "attack"
	local powered = mode ~= "main"
	local turns, bonus, crossings = 0, 0, 0
	local entry, splitSeconds = nil, 0
	local s = P.new(t, id, 1)
	if powered then
		for _ = 1, 60 do
			I.rev(s, 1)
		end
	end
	I.release(s)
	local hits, deaths, uses, pads, energies, lands, cuts, top = 0, 0, 0, 0, 0, 0, 0, 0
	local split
	for _, j in ipairs(t.jumps) do
		if j.shortcut then
			split = j
		end
	end
	local function plainAim(d)
		if powered and t.id == 2 and math.abs(d % t.length - 677) < 160 then
			return 10 * (1 + math.cos((d % t.length - 677) * math.pi / 160)) * 0.5
		end
		if mode == "control" then
			local rel = (d - split.d + t.length * 0.5) % t.length - t.length * 0.5
			if rel < -95 and rel > -450 then
				return math.sign(split.side) * 8 * (0.5 + 0.5 * math.cos(math.pi * (rel + 275) / 180))
			end
		end
		if not boost then
			local x = (d - split.d + t.length / 2) % t.length - t.length / 2
			if t.id > 1 and x > -75 and x < 200 then
				return math.sign(split.side) * (if x < 60 then 4 else -5)
			end
			return 0
		end
		local x = (d - split.d + t.length / 2) % t.length - t.length / 2
		local f = math.clamp(math.min((x + 440) / 360, (390 - x) / 175), 0, 1)
		return split.side * f * f * (3 - 2 * f)
	end
	local function aimSide(d)
		local aim = plainAim(d)
		for _, m in ipairs(t.movers) do
			local x = math.abs(d % t.length - m.d)
			if x < 143 then
				aim -= m.sign * ((if m.style == 8 then 13.2 else 10.4) + math.max(0, m.amp - m.mid)) * (0.5 + 0.5 * math.cos(
					math.pi * x / 143
				))
			end
		end
		return aim
	end
	local lastHit = -100
	for _ = 1, 60 * 300 do
		local aDist = s.d + math.clamp(s.speed * 0.36, 24, 80)
		local a = t.sample(aDist)
		local side = aimSide(aDist)
		local err = math.atan2(a.z + side * a.dx - s.z, a.x - side * a.dz - s.x) - s.yaw
		err = math.atan2(math.sin(err), math.cos(err))
		local aim = err - s.turn * 0.068 - s.slip * 0.44
		local turn = if aim > 0.023 then 8 elseif aim < -0.023 then 4 else 0
		local danger = 0
		for j = 0, 4 do
			danger = math.max(danger, math.abs(t.sample(s.d + 23 + j * 33).curve))
		end
		local cut = (s.d - split.d + t.length / 2) % t.length - t.length / 2
		local brake = s.speed > math.max(84, math.sqrt(142 / math.max(0.00001, danger)))
		if powered and cut > -200 and cut < 215 then
			brake = false
		end
		local use = powered and s.charge >= 0.99999 and (cut < -78 and cut > -184)
		local mask = (if brake then 2 else 1) + turn + (if use then 32 else 0)
		if
			powered
			and not s.air
			and not brake
			and turn > 0
			and math.abs(aim) > 0.071
			and math.abs(cut) > 245
			and s.speed > 78
		then
			mask += 16
		end
		if s.bridge then
			mask = 1
		end
		local air, was, last, wasPad, wasCut = s.air, s.wreck, s.kind, s.padMark, s.shortcut
		local old = s.d
		P.step(t, s, mask)
		if s.skid > 0.01 then
			turns += 1
		end
		bonus += s.earned
		if s.d > old then
			local lap = math.floor(math.max(0, old) / t.length)
			local function crossing(pos)
				local line = lap * t.length + pos
				if old < line and s.d >= line then
					return s.age - P.dt * (s.d - line) / (s.d - old)
				end
				return nil
			end
			local start = crossing(t.branch.from - 490)
			if start then
				entry = start
			end
			local finish = crossing(t.branch.to + 110)
			if entry and finish then
				crossings += 1
				splitSeconds += finish - entry
				entry = nil
			end
		end
		top = math.max(top, s.speed)
		if s.collision then
			if s.age - lastHit > 0.35 then
				print("CONTACT", id, boost, math.floor(s.d % t.length), s.speed, s.age)
			end
			lastHit = s.age
			hits += 1
		end
		if s.wreck > 0 and was == 0 then
			deaths += 1
			if id == "Sable" then
				print("wreck", t.id, boost, math.floor(s.d % t.length), air, wasCut)
			end
			if deaths > 4 then
				break
			end
		end
		if air and not s.air and s.wreck <= 0 then
			lands += 1
			if wasCut then
				cuts += 1
			end
		end
		if last ~= "Boost" and s.kind == "Boost" then
			uses += 1
		end
		if wasPad ~= s.padMark then
			if s.flash > 0.6 then
				energies += 1
			else
				pads += 1
			end
		end
		if s.finish then
			break
		end
	end
	assert(crossings == 3)
	print(
		string.format(
			"%s,%s,%s,%.3f,%d,%d,%d,%d,%d,%d,%d,%d,%.1f,%d,%.3f,%.3f",
			t.spec.theme,
			id,
			mode,
			s.finish or -1,
			hits,
			deaths,
			uses,
			pads,
			energies,
			lands,
			cuts,
			s.gate,
			top,
			turns,
			bonus,
			splitSeconds / 3
		)
	)
end
print(
	"route,hull,inputs,seconds,contact_ticks,wrecks,manual,pads,energy,landings,shortcuts,gates,peak,driftTicks,extraCharge,branchWindow"
)
for i = 1, 3 do
	for _, id in ipairs({ "Sable", "Iris", "Tern", "Manta", "Vector", "Anvil" }) do
		for _, b in ipairs({ "main", "control", "attack" }) do
			drive(C.get(i), id, b)
		end
	end
end
