local T = require("../expanse/shared/Course")
local G = require("../expanse/shared/Sectors")
local Old = require("../src/shared/Track")
local base = require("../src/shared/Tune")
local rules = require("../expanse/shared/FlightRules")
local F = rules.fleet(require("../candidate/shared/Fleet"))
local K = rules.keys(require("../src/shared/Controls"))
local D = require("../expanse/shared/Arcade")(require("../src/shared/Driving"), require("../expanse/shared/Contact"), T)
local S = require("../expanse/shared/Session")(G)
local L = require("../expanse/shared/League")
local R = require("../src/shared/Race")
local t = G.prepare(T.build(Old, false))
print("MAIN_LENGTH", t.length)
for _, run in ipairs({
	{ "Sable", false, false, false },
	{ "Sable", true, false, false },
	{ "Iris", true, true, true },
	{ "Tern", false, true, true },
}) do
	local id, cut, boost, drift = table.unpack(run)
	local c = F.tune(base, F.profile(), id, false)
	local s = S(D, R, K, c, t)
	local fastest = 0
	local cp = 0
	local leg = 0
	for k = 1, 60 * 280 do
		s.tick(L.pilot(s, t, cut, boost, drift))
		fastest = math.max(fastest, math.sqrt(s.car.vx ^ 2 + s.car.vz ^ 2))
		if s.race.passed > cp then
			if cp == 1 or cp == 5 then
				print("FORK", id, cut, cp + 1, s.race.clock - leg)
			end
			cp = s.race.passed
			leg = s.race.clock
		end
		if s.race.phase == "Finished" or s.race.phase == "DNF" then
			break
		end
	end
	print(
		"REPLAY",
		id,
		cut,
		boost,
		drift,
		s.race.phase,
		s.race.clock,
		s.race.passed,
		s.hits,
		s.resets,
		fastest,
		s.race.next,
		s.race.edge,
		s.race.vis[1],
		s.race.vis[2]
	)
	assert(s.race.phase == "Finished" and s.race.passed == 18 and s.resets == 0)
end
