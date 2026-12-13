local base = require("../src/shared/Tune")
local old = require("../src/shared/Track")
local D = require("../src/shared/Driving")
local R = require("../src/shared/Race")
local K = require("../src/shared/Controls")
local S = require("../src/shared/Session")
local T = require("../candidate/shared/Course")
local L = require("../candidate/shared/League")
local A = require("../candidate/shared/Art")
local F = require("../candidate/shared/Fleet")
local P = require("../candidate/shared/Presentation")
local N = require("../candidate/shared/Predict")
local Store = require("../candidate/shared/DevStore")
D = require("../candidate/shared/SurfaceDrive")(D, T)
local t = T.build(old, false)
local cfg = table.clone(base)
cfg.timeout = 320
for _, sprint in ipairs({ false, true }) do
	local tr = T.build(old, sprint)
	local c = table.clone(cfg)
	c.laps = if sprint then 1 else 6
	local sim = S(D, R, K, c, tr)
	if sprint then
		sim.race.mode = "Segment"
	end
	local cpu = os.clock()
	for i = 1, 60 * 324 do
		sim.tick(L.pilot(sim, tr))
		if sim.race.phase == "Finished" then
			break
		end
	end
	print("FULL", sprint, sim.race.phase, sim.race.clock, sim.race.passed, sim.resets, sim.hits, os.clock() - cpu)
	assert(sim.race.phase == "Finished" and sim.race.passed == 8 * c.laps and sim.resets == 0)
end
local art = A.road(t, T.surface)
local worst = 0
for _, f in ipairs(art.faces) do
	if f[4] == "asphalt" then
		local x, y, z = 0, 0, 0
		for j = 1, 3 do
			local v = art.v[f[j]]
			x += v[1] / 3
			y += v[2] / 3
			z += v[3] / 3
		end
		worst = math.max(worst, math.abs(y - T.surface(x, z)))
	end
end
assert(worst < 0.20)
print("ALIGNMENT", #t.segments, #art.faces, worst)
local start, seam = t.sample(0), t.sample(t.length - 0.0001)
assert(math.abs(start.dx - seam.dx) + math.abs(start.dz - seam.dz) < 0.00001)
local function heights(tr)
	local sum, mx, jk, pr, pa, lastSlope = 0, 0, 0, nil, nil, nil
	local n = math.floor(tr.length / 0.8)
	for i = 0, n do
		local g = tr.sample(i * 0.8)
		local h = tr.ground(g.x, g.z)
		assert(h)
		if pr then
			local acc = (h - pr) * 3600
			if pa then
				local step = acc - pa
				sum += step ^ 2
				mx = math.max(mx, math.abs(step))
				if i > 2 then
					jk = math.max(jk, math.abs(step - (pa - lastSlope)) * 60)
				end
			end
			lastSlope = pa
			pa = acc
		end
		pr = h
	end
	return math.sqrt(sum / n), mx, jk
end
local oa, om, oj = heights(old.build(20))
local na, nm, nj = heights(t)
print("SURFACE fixed 48 stud/s rms_acc peak_acc peak_jerk", oa, om, oj, na, nm, nj)
assert(nm < om * 0.15 and na < oa * 0.4)
local data = {}
local store = Store.new(F, {
	get = function(id)
		return data[id]
	end,
	put = function(id, v)
		data[id] = v
	end,
})
local profile = store.load(1)
assert(F.award(profile, "a", 1) and not F.award(profile, "a", 2))
store.save(1, profile)
profile.parts[1] = 3
local restored = store.load(1)
assert(restored.parts[1] == 0 and not F.award(restored, "a", 1))
data[2] = { version = 0, credits = 600 }
local upgraded = store.load(2)
assert(upgraded.version == 1 and upgraded.credits == 600)
assert(F.shop(upgraded, "Part", 2, 0.2))
upgraded.level = 3
assert(F.shop(upgraded, "Promote", nil, 0.8) and upgraded.grade == 1)
assert(F.shop(upgraded, "Promote", nil, 0.3) and upgraded.grade == 2)
local ranked = F.tune(cfg, upgraded, "Sable", true)
upgraded.level = 10
assert(
	F.tune(cfg, upgraded, "Sable", true).top == ranked.top and F.tune(cfg, upgraded, "Sable", false).top > ranked.top
)
assert(
	not F.roster("Team", { 1, 2 }, {})
		and F.roster("Team", { 1, 2, 3, 4 }, {})
		and not F.roster("Practice", { 1, 2 }, {})
)
assert(not F.roster("Rank", { 1, 2 }, { profile, upgraded }))
assert(not K.valid(3, 256, 1))
assert(not K.valid(2, 1, 2))
local function e(x, team)
	local s = S(D, R, K, cfg, t)
	s.race.phase = "Racing"
	s.car.x = x
	s.car.z = 0
	s.car.yaw = 0
	return { sim = s, item = "Pulse", team = team }
end
local e1, e2, e3 = e(0, 1), e(10, 1), e(22, 2)
assert(not L.item(e1, { e1, e2 }, 1))
e3.item = "Shield"
assert(L.item(e3, { e1, e2, e3 }, 1))
assert(L.item(e1, { e1, e2, e3 }, 2) and not e3.slow and not L.item(e1, { e1, e2, e3 }, 2))
e1.item = "Pulse"
assert(L.item(e1, { e1, e2, e3 }, 3) and e3.slow > 3)
e1.left = true
assert(not L.item(e1, { e1, e3 }, 5))
local r = L.order({ a = e1, b = e2 }, t, R)
assert(r[2].status == "DNF")
assert(L.teamPoints({ { id = "a", status = "Finished" }, { id = "b", status = "DNF" } }, { a = e2, b = e3 })[1] == 8)
print(
	"PASS migration / reload / receipt / six-part & rank snapshot / promotion / team size / practice isolation / item defense, range, double use / disconnect ordering"
)
-- Deterministic injected network: +-18ms of delay, dropped samples, late join, reset and wrap.
for _, hz in ipairs({ 30, 60, 144 }) do
	local packets = {}
	for k = 0, 200 do
		if k % 19 ~= 5 then
			table.insert(packets, {
				t = k * 0.05 + 0.042 + 0.018 * math.sin(k * 1.7),
				s = { epoch = 1, stamp = k * 0.05, x = k * 4, y = 0, z = 0, vx = 80, yaw = 0 },
			})
		end
	end
	local b = P.new()
	local i = 1
	local a, c, received, prevOld, prevNew
	local oldSq, newSq, n = 0, 0, 0
	for f = 1, 9 * hz do
		local now = f / hz
		while packets[i] and packets[i].t <= now do
			a = c or packets[i].s
			c = packets[i].s
			received = now
			P.push(b, c)
			i += 1
		end
		if c then
			local x = a.x + (c.x - a.x) * math.clamp((now - received) / math.max(1 / 60, c.stamp - a.stamp), 0, 1)
			local real = P.at(b, now)
			if now > 1 then
				oldSq += ((x - prevOld) * hz - 80) ^ 2
				newSq += ((real.x - prevNew) * hz - 80) ^ 2
				n += 1
			end
			prevOld, prevNew = x, real.x
		end
	end
	local before, after = math.sqrt(oldSq / n), math.sqrt(newSq / n)
	print("NETWORK", hz, before, after)
	assert(after < before * 0.30)
end
local pb = P.new()
P.push(pb, { stamp = 0, epoch = 1, yaw = 3.12, x = 1 })
P.push(pb, { stamp = 0.05, epoch = 1, yaw = -3.12, x = 2 })
assert(math.abs(P.at(pb, 0.13).yaw) > 3)
P.push(pb, { stamp = 0.1, epoch = 2, yaw = 0, x = 50 })
assert(P.at(pb, 0.2).x == 50)
local pred = N.new()
local function step(s, m)
	s.x += m / 60
end
N.key(pred, 1, 1)
N.accept(pred, { x = 0, y = 0, z = 0, yaw = 0, slip = 0 }, { stamp = 1, phase = "Racing", epoch = 1 }, 1, 0, step)
assert(math.abs(N.pose(pred, 1.075, step).x - 0.075) < 1e-8)
N.accept(pred, { x = 80, y = 0, z = 0, yaw = 0, slip = 0 }, { stamp = 2, phase = "Countdown", epoch = 2 }, 2, 0, step)
assert(N.pose(pred, 2.1, step).x == 80)
print("PASS wrapped yaw / reset / local input visual prediction / no client transforms")
local adapter = require("../candidate/server/PrivateProfiles")
local values, now = {}, 1000
local storeApi = {
	UpdateAsync = function(_, key, fn)
		local r = fn(values[key])
		if r then
			values[key] = r
		end
		return r
	end,
}
local aa = adapter.new(storeApi, function()
	return now
end, "a", function() end)
local bb = adapter.new(storeApi, function()
	return now
end, "b", function() end)
aa.get("p")
aa.put("p", restored)
assert(not pcall(bb.get, "p"))
now += 125
assert(bb.get("p").credits == restored.credits)
assert(not pcall(aa.put, "p", profile))
bb.release("p")
assert(aa.get("p").credits == restored.credits)
local tries = 0
local bad = adapter.new({
	UpdateAsync = function()
		tries += 1
		error("offline")
	end,
}, function()
	return now
end, "x", function() end)
assert(not pcall(bad.get, "p") and tries == 3)
print("PASS opt-in private store: lease contention, stale write, release, retries and visible save failure (mock API)")

local pilot = F.profile()
pilot.credits = 600
F.shop(pilot, "Level", nil, 0)
F.shop(pilot, "Part", 2, 0)
assert(F.switch(pilot, "Iris") and pilot.level == 1 and pilot.parts[2] == 0)
assert(F.switch(pilot, "Sable") and pilot.level == 2 and pilot.parts[2] == 1)
assert(not F.switch(pilot, "Tern"))
pilot.xp = 75
assert(F.shop(pilot, "Season", nil, 0) and not F.shop(pilot, "Season", nil, 0))
print("PASS chassis-specific garage, unlock requirement and one-time free season claim")
