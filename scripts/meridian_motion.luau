-- Same initial conditions relative to each course, same time series of input masks.
-- Separate track-dependent physical measurements from an identical-stream presentation comparison.
local Old = require("../src/shared/Track")
local T = require("../candidate/shared/Course")
local original = require("../src/shared/Driving")
local oldK = require("../src/shared/Controls")
local oldC = require("../src/shared/Tune")
local P = require("../candidate/shared/Presentation")
local N = require("../candidate/shared/Predict")
local W = require("../candidate/shared/SurfaceDrive")(original, T)
local Open = require("../expanse/shared/Course")
local Rules = require("../expanse/shared/FlightRules")
local F = Rules.fleet(require("../candidate/shared/Fleet"))
local A = require("../expanse/shared/Arcade")(original, require("../expanse/shared/Contact"), Open)
local function angle(d)
	return math.atan2(math.sin(d), math.cos(d))
end
print(
	"course,scenario,hz,max_dy,vertical_acc_rms,jerk_rms,wall_ticks,drift_ticks,boost_ticks,old_display_vel_error,new_display_vel_error,old_camera_jump_deg,new_camera_jump_deg,peak_local_correction,mean_packet_age_ms"
)
for version = 1, 2 do
	local D = if version == 1 then W else A
	local C = if version == 1 then oldC else F.tune(oldC, F.profile(), "Sable", false)
	local K = if version == 1 then oldK else Rules.keys(oldK)
	local t = if version == 1 then T.build(Old, false) else Open.build(Old, false)
	for h, name in ipairs({ "straight", "bend", "grade_crest", "wall", "drift", "boost" }) do
		local fraction = ({ 0, 0.20, 0.31, 0.03, 0.56, 0.13 })[h]
		local p = t.sample(t.length * fraction)
		local a = math.atan2(p.dz, p.dx)
		local off = if h == 4 then t.width - C.radius - 0.04 else 0
		local x, z = p.x - p.dz * off, p.z + p.dx * off
		if h == 4 and version == 2 then
			local rock = t.rocks[1]
			local u, v = rock.ring[1], rock.ring[2]
			a = math.atan2(v.z - u.z, v.x - u.x)
			x = (u.x + v.x) / 2 + math.sin(a) * (C.radius + 0.04)
			z = (u.z + v.z) / 2 - math.cos(a) * (C.radius + 0.04)
		end
		local s = D.new(x, z, (t.ground(x, z) or p.y) + C.hover, a + (if h == 4 then math.rad(10) else 0))
		s.vx = 76 * math.cos(s.yaw)
		s.vz = 76 * math.sin(s.yaw)
		local slopeX, slopeZ = (if version == 1 then T else Open).grade(x, z)
		s.vy = slopeX * s.vx + slopeZ * s.vz
		if h == 6 then
			s.boost = 0.9
			s.kind = "Boost"
		end
		local truth, events = {}, {}
		local dy, acc, jrk, prevA, hits, drift, boost = 0, 0, 0, 0, 0, 0, 0
		local function mask(k)
			return if h == 5 and k <= 42 then 25 elseif h == 5 and k <= 52 then 5 elseif h == 2 and k < 36 then 9 else 1
		end
		for k = 0, 120 do
			local y, vy = s.y, s.vy
			if k > 0 then
				D.step(s, K.decode(mask(k)), C, C.step, t.ground, t.sweep)
				local az = (s.vy - vy) * 60
				dy = math.max(dy, math.abs(s.y - y))
				acc += az ^ 2
				if k > 1 then
					jrk += ((az - prevA) * 60) ^ 2
				end
				prevA = az
			end
			if s.collision then
				hits += 1
			end
			if s.drifting then
				drift += 1
			end
			if s.boost > 0 then
				boost += 1
			end
			local sample = {
				x = s.x,
				y = s.y,
				z = s.z,
				vx = s.vx,
				vy = s.vy,
				vz = s.vz,
				yaw = s.yaw,
				turn = s.turn,
				epoch = 1,
				stamp = k / 60,
				speed = math.sqrt(s.vx ^ 2 + s.vz ^ 2),
				slip = s.slip,
				phase = "Racing",
			}
			truth[k] = sample
			if k % 3 == 0 and k % 39 ~= 21 then
				table.insert(
					events,
					{ arrival = k / 60 + 0.047 + 0.017 * math.sin(k * 0.47), sample = sample, body = table.clone(s) }
				)
			end
		end
		for _, hz in ipairs({ 30, 60, 144 }) do
			local b = P.new()
			local pred = N.new()
			local i = 1
			local before, after, px, pz, qx, qz, ox, oz, nx, nz
			local oldErr, newErr, num, peakOld, peakNew, cor, age = 0, 0, 0, 0, 0, 0, 0
			local oldCam, newCam
			local function localstep(v, m)
				D.step(v, K.decode(m), C, C.step, t.ground, t.sweep)
			end
			for k = 1, hz * 2 do
				local now = k / hz
				N.key(pred, now, mask(math.floor(now * 60)))
				while events[i] and events[i].arrival <= now do
					before = after or events[i].sample
					after = events[i].sample
					after.arrived = now
					P.push(b, after)
					N.accept(pred, events[i].body, after, now, mask(math.floor(now * 60)), localstep)
					i += 1
				end
				if not after then
					continue
				end
				local u = math.clamp((now - after.arrived) / math.max(1 / 60, after.stamp - before.stamp), 0, 1)
				local ax, az = before.x + (after.x - before.x) * u, before.z + (after.z - before.z) * u
				local ayaw = before.yaw + (after.yaw - before.yaw) * u
				local q = P.at(b, now)
				-- Chase eye + target from a single sampled pose; compare jumps using identical camera parameters.
				local f = 1 - math.exp(-15 / hz)
				local ex, ez = ax - math.cos(ayaw) * 16, az - math.sin(ayaw) * 16
				ox = if ox then ox + (ex - ox) * f else ex
				oz = if oz then oz + (ez - oz) * f else ez
				ex, ez = q.x - math.cos(q.yaw) * 16, q.z - math.sin(q.yaw) * 16
				nx = if nx then nx + (ex - nx) * f else ex
				nz = if nz then nz + (ez - nz) * f else ez
				local oc = math.atan2(az + math.sin(ayaw) * 5 - oz, ax + math.cos(ayaw) * 5 - ox)
				local nc = math.atan2(q.z + math.sin(q.yaw) * 5 - nz, q.x + math.cos(q.yaw) * 5 - nx)
				if now > 0.24 then
					local g = truth[math.clamp(math.floor((now - 0.105) * 60 + 0.5), 0, 120)]
					oldErr += ((ax - px) * hz - g.vx) ^ 2 + ((az - pz) * hz - g.vz) ^ 2
					newErr += ((q.x - qx) * hz - g.vx) ^ 2 + ((q.z - qz) * hz - g.vz) ^ 2
					peakOld = math.max(peakOld, math.abs(angle(oc - oldCam)))
					peakNew = math.max(peakNew, math.abs(angle(nc - newCam)))
					cor = math.max(cor, pred.error or 0)
					age += now - after.stamp
					num += 1
				end
				oldCam, newCam = oc, nc
				px, pz, qx, qz = ax, az, q.x, q.z
			end
			print(
				string.format(
					"%s,%s,%d,%.4f,%.4f,%.4f,%d,%d,%d,%.4f,%.4f,%.4f,%.4f,%.4f,%.2f",
					if version == 1 then "Foundry" else "Meridian",
					name,
					hz,
					dy,
					math.sqrt(acc / 120),
					math.sqrt(jrk / 119),
					hits,
					drift,
					boost,
					math.sqrt(oldErr / num),
					math.sqrt(newErr / num),
					math.deg(peakOld),
					math.deg(peakNew),
					cor,
					age / num * 1000
				)
			)
		end
	end
end
