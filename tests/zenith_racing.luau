local series = require("../zenith/shared/Series")
local course = require("../zenith/shared/Course")
local sectors = require("../zenith/shared/Sectors")
local legacy = require("../src/shared/Track")
local rules = require("../expanse/shared/FlightRules")
local fleet = series.fleet(rules.fleet(require("../candidate/shared/Fleet")))
local base = require("../src/shared/Tune")
local keys = rules.keys(require("../src/shared/Controls"))
local race = require("../src/shared/Race")
local league = require("../expanse/shared/League")
local session = require("../zenith/shared/Session")(sectors)
local routes = require("../zenith/shared/Routes")
for _, key in ipairs(series.keys) do
	local old = require("../expanse/shared/Series").track(require("../expanse/shared/Course"), legacy, sectors, key)
	local t = routes.build(series.track(course, legacy, sectors, key), legacy)
	local engine = routes.drive(
		require("../expanse/shared/Arcade")(
			require("../src/shared/Driving"),
			require("../expanse/shared/Contact"),
			t.geo
		),
		t
	)
	assert(t.length > 1.8 * old.length and t.length < 2.3 * old.length)
	local profiles = {}
	for _, id in ipairs(fleet.ids) do
		local p = fleet.profile()
		p.owned[id] = true
		assert(fleet.switch(p, id))
		local cfg = fleet.tune(base, p, id, false)
		assert(cfg.laps == 1)
		local tag = string.format("%.4f/%.4f/%.4f", cfg.top, cfg.acceleration, cfg.grip)
		assert(not profiles[tag])
		profiles[tag] = id
		local main = 0
		for _, option in ipairs({ "main", "short", "burst" }) do
			local shortcut = option == "short"
			local sim = session(engine, race, keys, cfg, t)
			local air, landings, maximum = 0, 0, 0
			local both, visited = {}, {}
			local seconds = 0
			for _ = 1, cfg.timeout * 60 do
				local r = sim.race
				local mask = league.pilot(sim, t, shortcut, option == "burst", false)
				if option == "burst" and t.dives[r.next] and r.fraction > 0.19 and r.fraction < 0.61 then
					mask += 256
				end
				sim.tick(mask)
				local v = sim.car
				if r.edge and t.sectors[r.next].cut then
					both[r.next] = r.edge
				end
				if not v.ground and t.dives[r.next] then
					air += 1
					local height = v.y - t.ground(v.x, v.z) - cfg.hover
					maximum = math.max(maximum, height)
					if height > 18 then
						visited[r.next] = true
					end
					assert(math.abs(routes.pitch(t, v)) < 0.65)
				elseif air > 0 then
					if air > 30 then
						seconds += air / 60
						landings += 1
					end
					air = 0
				end
				if r.phase == "Finished" or r.phase == "DNF" or sim.resets > 0 then
					break
				end
			end
			local r = sim.race
			print(
				string.format(
					"RACE,%s,%s,%s,%.3f,%d,%d,%d,%d,%.3f,%.2f,%s",
					key,
					id,
					option,
					r.clock,
					r.passed,
					sim.hits,
					sim.resets,
					landings,
					seconds,
					maximum,
					r.phase
				)
			)
			assert(
				r.phase == "Finished"
					and r.passed == #t.sectors
					and r.clock > 120
					and r.clock < 240
					and sim.resets == 0
					and sim.hits == 0
			)
			assert(landings == (if key == "Fjord" then 2 else 1))
			for k in pairs(t.dives) do
				assert(visited[k])
			end
			for k in pairs(t.venue.forks) do
				assert(both[k] == (if shortcut then 2 else 1))
			end
			if option == "main" then
				main = r.clock
			elseif option == "short" then
				assert(r.clock < main - 1)
			end
		end
	end
	-- No reverse, teleport or cross-branch progress. Recovery must use a witnessed point.
	for i in pairs(t.venue.forks) do
		local e = t.sectors[i]
		local r = sectors.new(t, 1)
		r.phase = "Racing"
		r.next = i
		local function leg(g, k, air)
			sectors.leg(t, r, g.x - k * g.dx, g.z - k * g.dz, g.x + k * g.dx, g.z + k * g.dz, g.y + 2.4, 1 / 60, air)
		end
		leg(e.cut.witness[1], -1)
		leg(e.cut.witness[1], 10)
		leg(e.main.witness[4], 1)
		assert(r.edge == nil and r.passed == 0)
		leg(e.cut.witness[1], 1)
		leg(e.main.witness[2], 1)
		assert(r.vis[2] == 1 and r.edge == 2 and r.anchor == e.cut.witness[1])
	end
	for i in pairs(t.dives) do
		local e = t.sectors[i]
		local sim = session(engine, race, keys, fleet.tune(base, fleet.profile(), "Sable", false), t)
		local r = sim.race
		r.phase = "Racing"
		r.next = i
		r.edge = 1
		r.vis[1] = 1
		r.anchor = e.main.witness[1]
		local g = e.main.witness[2]
		sectors.leg(t, r, g.x - g.dx, g.z - g.dz, g.x + g.dx, g.z + g.dz, g.y + 50, 1 / 60, false)
		assert(r.vis[1] == 1)
		sim.car.ground = false
		sim.tick(64)
		assert(
			sim.resets == 1
				and r.next == i
				and r.vis[1] == 1
				and math.abs(sim.car.x - r.anchor.x) < 2
				and sim.car.ground
		)
	end
	print("PASS", key, "wrong-way, skipped/mixed gates, recovery, natural and boosted landings")
end
