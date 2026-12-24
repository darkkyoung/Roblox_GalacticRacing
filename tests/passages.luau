local series = require("../expanse/shared/Series")
local core = require("../expanse/shared/Course")
local gates = require("../expanse/shared/Sectors")
local rules = require("../expanse/shared/FlightRules")
local fleet = series.fleet(rules.fleet(require("../candidate/shared/Fleet")))
local base = require("../src/shared/Tune")
local keys = rules.keys(require("../src/shared/Controls"))
local race = require("../src/shared/Race")
local league = require("../expanse/shared/League")
local session = require("../expanse/shared/Session")(gates)
for _, key in ipairs({ "Loop", "Metro", "Fjord" }) do
	local t = series.track(core, require("../src/shared/Track"), gates, key)
	local engine = require("../expanse/shared/Arcade")(
		require("../src/shared/Driving"),
		require("../expanse/shared/Contact"),
		t.geo
	)
	local routes = require("../passage/shared/Routes")
	routes.build(t, require("../src/shared/Track"))
	engine = routes.drive(engine, t)
	local main
	local checks = {}
	for _, v in ipairs(t.ribbon) do
		if v.j == 16 and not checks[v.kind] then
			local a, b = v.a, v.b
			local x, z = (a.x + b.x) / 2, (a.z + b.z) / 2
			local seg, dist, w = t.roadAt(x, z)
			assert(seg.kind == v.kind and dist < 0.01)
			local bearing = math.atan2(a.dz, a.dx)
			local nav = t.nav(x, z, bearing + math.pi)
			assert(string.find(nav, "역주행"))
			if v.wall then
				local nx, nz = -a.dz, a.dx
				local _, _, _, _, hit, u = t.sweep(x + nx * (w - 8), z + nz * (w - 8), nx * 16, nz * 16, 2)
				assert(hit and u < 1)
			end
			if v.kind == "Tunnel" then
				local h = t.geo.surface(x, z)
				local clip = routes.clearance(t, function()
					return 1
				end)
				assert(clip(x, h + 3, z, 0, 34, 0) < 0.7 and clip(x, h + 3, z, a.dx * 9, 0, a.dz * 9) == 1)
				local car = { x = x, z = z, y = h + 40, vy = 9 }
				routes.drive({ step = function() end }, t).step(car)
				assert(car.y < t.roof(x, z) and car.vy == 0)
			end
			if v.kind == "Bridge" then
				assert(t.geo.surface(x, z) - t.geo.bed(x, z) > 30)
			end
			checks[v.kind] = true
		end
	end
	assert(checks.Open and checks.Road and checks.Canyon and checks.Tunnel and checks.Bridge and checks.Cut)
	for i, id in ipairs({ "Anvil", "Anvil", table.unpack(fleet.ids) }) do
		local cut = i == 2 or (i > 2 and i % 2 == 0)
		local p = fleet.profile()
		p.owned[id] = true
		assert(fleet.switch(p, id))
		local sim = session(engine, race, keys, fleet.tune(base, p, id, false), t)
		local branches = {}
		for _ = 1, 60 * 275 do
			sim.tick(league.pilot(sim, t, cut, false, false))
			local r = sim.race
			if r.edge and t.sectors[r.next].cut then
				branches[r.lap * 100 + r.next] = r.edge
			end
			if r.phase == "Finished" or r.phase == "DNF" then
				break
			end
		end
		local r = sim.race
		print(
			string.format(
				"%s %s : %.3fs, %d gates, %d contacts, %d resets, %s",
				key .. "/" .. id,
				if cut then "both shortcuts" else "main",
				r.clock,
				r.passed,
				sim.hits,
				sim.resets,
				r.phase
			)
		)
		assert(r.phase == "Finished" and r.passed == #t.sectors * 2 and sim.resets == 0 and sim.hits == 0)
		for lap = 1, 2 do
			for n in pairs(t.venue.forks or { [2] = true, [6] = true }) do
				assert(branches[lap * 100 + n] == (if cut then 2 else 1))
			end
		end
		if i == 2 then
			assert(r.clock < main)
		else
			main = r.clock
		end
	end
end
