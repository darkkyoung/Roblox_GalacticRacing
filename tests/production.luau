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
for _, key in ipairs({ "Metro", "Fjord" }) do
	local t = series.track(core, require("../src/shared/Track"), gates, key)
	local engine = require("../expanse/shared/Arcade")(
		require("../src/shared/Driving"),
		require("../expanse/shared/Contact"),
		t.geo
	)
	local main
	for _, cut in ipairs({ false, true }) do
		local p = fleet.profile()
		assert(fleet.switch(p, "Anvil"))
		local sim = session(engine, race, keys, fleet.tune(base, p, "Anvil", false), t)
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
				key,
				if cut then "both shortcuts" else "main",
				r.clock,
				r.passed,
				sim.hits,
				sim.resets,
				r.phase
			)
		)
		assert(r.phase == "Finished" and r.passed == 20 and sim.resets == 0 and sim.hits == 0)
		for lap = 1, 2 do
			for n in pairs(t.venue.forks) do
				assert(branches[lap * 100 + n] == (if cut then 2 else 1))
			end
		end
		if cut then
			assert(r.clock < main)
		else
			main = r.clock
		end
	end
end
-- Homologated hulls must fit the established camera family and may not change ranked performance.
local art = require("../expanse/shared/Art")
local fbase = rules.fleet(require("../candidate/shared/Fleet"))
local widths = { Tern = 3.75, Sable = 2.81, Iris = 1.45 }
for _, id in ipairs(fleet.ids) do
	local family = series.hulls[id][1]
	local a = fleet.tune(base, fleet.profile(), id, true)
	local b = fbase.tune(base, fbase.profile(), family, true)
	for key, value in pairs(b) do
		assert(a[key] == value, id .. "/" .. key)
	end
	for _, v in ipairs(art.ship(id).v) do
		assert(math.abs(v[1]) <= widths[family] and v[3] < 4.65, id .. " framing family")
	end
end
local p = fleet.profile()
assert(not p.owned.Tern and fleet.switch(p, "Vector"))
p.level = 3
p.parts[2] = 2
assert(fleet.switch(p, "Manta") and p.level == 1 and p.parts[2] == 0)
assert(fleet.switch(p, "Vector") and p.level == 3 and p.parts[2] == 2)
assert(fleet.award(p, "first", 1) and not fleet.award(p, "first", 1) and not p.owned.Tern)
assert(fleet.award(p, "second", 1) and p.owned.Tern)
print("Six hulls: legacy tuning/framing families, per-chassis garage, Tern unlock and reward idempotency PASS")
