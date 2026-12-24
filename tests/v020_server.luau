-- Real fixed-tick match controller; the only outputs collected here are its remote packets.
local C = require("../v019/shared/Circuit")
local P = require("../v020/shared/Pilot")(require("../src/shared/Tune"), require("../overdrive/shared/Contact"))
local I = require("../overdrive/shared/Ignition")
local Wake = require("../overdrive/server/Wake")
local Heat = require("../v018/server/Heat")
local last, results, returns = {}, {}, {}
local function send(id, k, serial, data)
	if k == "Frame" then
		last[id] = data
		for _, row in ipairs(data.list) do
			if row.id ~= id then
				assert(row.power == nil and row.charge == nil and row.path == nil)
				assert(row.wreck and row.epoch and row.kind and row.shield)
			end
		end
	elseif k == "Result" then
		results[id] = (results[id] or 0) + 1
	elseif k == "Lobby" then
		returns[id] = (returns[id] or 0) + 1
	end
end
local function tick(h, n)
	for _ = 1, n do
		h.step()
	end
end
local h = Heat(C, P, send, I, Wake)
local function join(base, n, track, solo)
	for j = 1, n do
		local id = base + j
		h.join(id, "Test" .. id, track, "Sable", solo)
		assert(h.byId[id] and h.byId[id] == h.byId[base + 1])
	end
	return h.byId[base + 1]
end
for i = 0, 360 do
	local s = { rev = i, yaw = 0 }
	I.release(s)
	assert(s.start == (if i > 300 then "Bad" elseif i >= 270 then "Perfect" elseif i >= 195 then "Good" else "Weak"))
	local start = s.start
	s.rev = 0
	I.release(s)
	assert(s.start == start)
end
-- Weak, good, exact 90%, exact 100%, just over, early then released, optimal, and stale controller.
local r = join(0, 8, 4, false)
local secondary = join(100, 2, 4, false)
assert(r ~= secondary)
tick(h, 301)
for i = 1, 7 do
	h.cmd(i, "Ready", r.serial)
end
tick(h, 4)
assert(r.phase == "Load")
h.cmd(8, "Ready", r.serial)
h.step()
assert(r.phase == "Count")
h.cmd(1, "Keys", r.serial, 16)
h.cmd(1, "Keys", r.serial, 0 / 0)
h.cmd(1, "Keys", r.serial, 1.75)
h.cmd(1, "Keys", r.serial, 128)
h.cmd(1, "Keys", r.serial, {})
h.cmd(1, "Keys", secondary.serial, 1)
assert(r.list[1].keys == 16)
local holds = { 12, 31, 45, 60, 61, 74, 52 }
for j = 1, 180 do
	for i, n in ipairs(holds) do
		local keys = if i == 6 then (if j <= n then 1 else 0) elseif j > 180 - n then 1 else 0
		h.cmd(i, "Keys", r.serial, keys)
	end
	if j == 1 then
		h.cmd(8, "Keys", r.serial, 1)
	end
	h.step()
	if j < 180 then
		for i, v in ipairs(r.list) do
			assert(v.s.d == -9 - math.floor((i - 1) / 2) * 16 and v.s.speed == 0)
		end
	end
end
assert(r.phase == "Race" and secondary.phase == "Load")
local starts = { "Weak", "Good", "Perfect", "Perfect", "Bad", "Bad", "Perfect", "Weak" }
for i, v in ipairs(r.list) do
	local s = v.s
	assert(s.start == starts[i], i)
	assert(last[i].phase == "Race" and last[i].tick == 0 and #last[i].list == 8)
	if i == 3 then
		assert(s.power == 90)
	end
	if i == 4 then
		assert(s.power == 100)
	end
	if i == 6 then
		assert(s.power == 0 and s.overload)
	end
	assert(s.charge == 0)
end
for j = 1, 51 do
	for i = 1, 8 do
		h.cmd(i, "Keys", r.serial, 1)
	end
	h.step()
end
assert(r.list[5].s.speed == 0 and r.list[6].s.speed == 0)
assert(r.list[3].s.d + 16 > r.list[2].s.d + 25 and r.list[2].s.d > r.list[1].s.d + 25)
h.step()
assert(r.list[5].s.speed > 0)
print("PASS server ignition, 361 thresholds, overload latch at zero, 8 pilots, stale controls, 51-tick lock")
h.remove(101, "left")
assert(h.byId[102] == nil and #r.list == 8)
local solo = join(200, 1, 2, true)
tick(h, 61)
h.cmd(201, "Ready", solo.serial)
tick(h, 181)
assert(last[201].phase == "Race" and #last[201].list == 1)
h.remove(8, "left")
assert(#r.list == 7 and returns[8] == 1)
-- One finish in a real gate; the timer expires for the other entrants.
local lead = r.list[1].s
local p = r.track.sample(r.track.length * 3 - 0.3)
lead.t, lead.x, lead.y, lead.z, lead.yaw = p.t, p.x, p.y + 3, p.z, math.atan2(p.dz, p.dx)
lead.d, lead.gate, lead.vx, lead.vz, lead.age = 3 * r.track.length - 0.3, 71, 120 * p.dx, 120 * p.dz, 156
lead.air, lead.wreck, lead.stall = false, 0, 0
r.timer = 0.045
tick(h, 5)
assert(lead.finish and r.phase == "Result" and solo.phase == "Race")
assert(not r.list[3].s.finish)
tick(h, 1090)
for i = 1, 7 do
	assert(results[i] == 1 and returns[i] == 1 and not h.byId[i])
end
assert(not results[201])
h.remove(201, "cleanup")
assert(next(h.rooms) == nil)
print("PASS isolation, ready barrier, player exits, winner and timeout, one return to deck")
local t = C.get(1)
local function racer(d, lateral)
	local p = t.sample(d)
	local a = P.new(t, "Sable", 1)
	a.x, a.y, a.z = p.x - p.dz * lateral, t.height(d, lateral) + 3, p.z + p.dx * lateral
	a.t, a.d, a.vx, a.vz, a.yaw, a.speed = p.t, d, 170 * p.dx, 170 * p.dz, math.atan2(p.dz, p.dx), 170
	return { s = a, keys = 1, stamp = 0 }
end
local function pair(d, side)
	local a, b = racer(-28, 0), racer(d, side)
	local list = { a, b }
	for _ = 1, 45 do
		Wake(t, list, P.dt)
	end
	return a.s, b.s
end
local back, front = pair(9, 0)
assert(back.draft == 1 and front.draft == 0)
local control = P.copy(back)
control.draft = 0
for j = 1, 18 do
	P.step(t, back, 1)
	P.step(t, control, 1)
end
assert(back.speed > control.speed + 4)
assert(pair(9, 9).draft == 0 and pair(60, 0).draft == 0)
local follower, a = racer(-28, 0), racer(9, 0)
for _, field in ipairs({ "wreck", "shield", "stall", "air", "finish", "yaw", "y" }) do
	local copy = table.clone(a.s)
	copy[field] = if field == "air" then true elseif field == "y" then 600 else 1
	Wake(t, { follower, { s = copy, keys = 1, stamp = 0 } }, P.dt)
	assert(follower.s.draft == 0, field)
end
for _ = 1, 40 do
	Wake(t, { follower, a }, P.dt)
end
assert(follower.s.draft == 1)
for _ = 1, 20 do
	Wake(t, { follower }, P.dt)
end
assert(follower.s.draft == 0)
print("PASS slipstream behind a moving leader only, grade and lateral separation, recovery and decay")

local balance = {}
local demo = Heat(C, P, function(id, kind, _, data)
	if kind == "Inventory" then
		balance[id] = data
	end
end, I, Wake)
for _, pack in ipairs({ { 2, 2 }, { 0, 3 }, { 1, 6 }, { 5, 1.5 }, { 4, "2" }, {}, false }) do
	demo.join(34, "Test", 1, "Sable", true, pack)
	assert(demo.byId[34] == nil)
end
for round = 1, 3 do
	demo.join(34, "Test", 1, "Sable", true, { 1, 3 })
	local room = demo.byId[34]
	local code = room.serial
	tick(demo, 61)
	demo.cmd(34, "Ready", code)
	tick(demo, 12)
	demo.cmd(34, "Use", code, "Q")
	assert(not room.list[1].s.usedQ)
	tick(demo, 169)
	local runner = room.list[1].s
	assert(room.phase == "Race")
	demo.cmd(34, "Use", code - 1, "Q")
	demo.cmd(34, "Use", code, "E")
	demo.cmd(34, "Use", code, "Invalid")
	demo.cmd(34, "Use", code, {})
	assert(not runner.usedQ and not runner.usedE)
	for _ = 1, 5 do
		demo.cmd(34, "Use", code, "Q")
	end
	demo.cmd(34, "Supply", code)
	assert(runner.usedQ and runner.guard > 0 and balance[34][1] == 3 - round and balance[34][3] == 3)
	demo.cmd(34, "Leave", code)
end
demo.join(34, "Test", 1, "Sable", true, { 1, 3 })
assert(not demo.byId[34])
demo.cmd(34, "Supply", 0)
assert(balance[34][1] == 3)
demo.join(34, "Test", 1, "Sable", true, { 4, 5 })
local duo = demo.byId[34]
tick(demo, 61)
demo.cmd(34, "Ready", duo.serial)
tick(demo, 181)
demo.cmd(34, "Use", duo.serial, "Q")
demo.cmd(34, "Use", duo.serial, "E")
assert(balance[34][4] == 2 and balance[34][5] == 2)
tick(demo, 120)
assert(duo.list[1].s.phase == 0 and duo.list[1].s.anchor > 0)
tick(demo, 180)
assert(duo.list[1].s.anchor == 0)
demo.remove(34, "")
demo.forget(34)
print(
	"PASS 2 slots, server inventory, duplicate and invalid use, failed activations, lobby-only refill, unused stacks, 2s/5s expiry"
)
