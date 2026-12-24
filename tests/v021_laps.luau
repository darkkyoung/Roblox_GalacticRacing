-- Input-only playthrough. The driver sees the authored road and aims at a point ahead.
local C = require("../v021/shared/Circuit")
local I = require("../overdrive/shared/Ignition")
local P = require("../v021/shared/Pilot")(require("../src/shared/Tune"), require("../overdrive/shared/Contact"))
local function drive(t, id, mode)
	local boost = mode == "attack" or mode == "all"
	local powered = boost or mode == "control"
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
		if mode == "all" then
			for _, l in ipairs(t.lanes) do
				local dx = d % t.length - l.from
				if
					dx >= -390
					and dx < 120
					and (l.kind ~= "Gate" or t.shutter(s.age + (l.from - s.d % t.length) / 170))
				then
					local f = math.clamp((dx + 390) / 305, 0, 1)
					return l.side * f * f * (3 - 2 * f)
				end
			end
		end
		if mode == "control" then
			local rel = (d - split.d + t.length * 0.5) % t.length - t.length * 0.5
			if rel < -95 and rel > -450 then
				return math.sign(split.side) * 8 * (0.5 + 0.5 * math.cos(math.pi * (rel + 275) / 180))
			end
		end
		if not boost then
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
	local A, B = 0, 0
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
		if powered and cut > -200 and cut < (if boost then 215 else 32) then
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
		local wasRail = s.rail
		if mode == "all" and s.d % t.length > 2175 and s.d % t.length < 2202 then
			mask += if bit32.band(mask, 16) == 0 then 16 else 0
		end
		if s.rail > 0 then
			mask = 1
		end
		P.step(t, s, mask)
		if wasRail == 0 then
			if s.rail == 1 then
				A += 1
			elseif s.rail == 2 then
				B += 1
			end
		end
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
	if crossings ~= 3 then
		print("failed", id, mode, s.gate, s.d)
	end
	print(
		string.format(
			"%s,%s,%s,%.3f,%d,%d,%d,%d,%d,%d,%d,%d,%.1f,%d,%.3f,%.3f,%d,%d",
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
			splitSeconds / 3,
			A,
			B
		)
	)
end
print(
	"route,hull,inputs,seconds,contact_ticks,wrecks,manual,pads,energy,landings,shortcuts,gates,peak,driftTicks,extraCharge,branchWindow,A,B"
)
for i = 4, 4 do
	for _, id in ipairs({ "Sable", "Iris", "Tern", "Manta", "Vector", "Anvil" }) do
		for _, b in ipairs({ "main", "control", "attack", "all" }) do
			drive(C.get(i), id, b)
		end
	end
end
