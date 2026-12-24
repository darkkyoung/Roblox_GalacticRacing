-- Authoritative and predicted 60 Hz hover simulation. Coordinates are studs, seconds and radians.
return function(tune, contact)
	local P = { dt = 1 / 60 }
	P.items = {
		{
			name = "실드",
			label = "에너지 실드",
			info = "5초간 정면 충돌 1회를 감속으로 막습니다.",
			time = 5,
		},
		{
			name = "블링크",
			label = "블링크",
			info = "전방 60 stud 이동 · 안전한 착지점이 필요합니다.",
			time = 0.32,
		},
		{
			name = "오버차지",
			label = "오버차지",
			info = "게이지 소모 없이 1.5초 가속 · 금빛 도약 가능",
			time = 1.5,
		},
		{
			name = "앵커",
			label = "그래비티 앵커",
			info = "5초간 횡미끄러짐 감소 · 빙판 조향 강화",
			time = 5,
		},
		{
			name = "페이즈",
			label = "페이즈 시프트",
			info = "2초간 기체와 이동 장치 통과 · 벽과 격벽은 유지",
			time = 2,
		},
	}
	local function resetGear(s)
		s.guard, s.phase, s.anchor, s.pulse, s.blink, s.blocked, s.driftKey = 0, 0, 0, 0, 0, 0, 0
		s.rail, s.channel, s.laneTime = 0, 0, 0
		s.status, s.notice = "", 0
	end
	P.stats = {
		Sable = { 170, 86, 1.78, 9 },
		Iris = { 176, 82, 1.74, 8.7 },
		Tern = { 166, 90, 1.92, 9.3 },
		Manta = { 164, 94, 1.95, 9.6 },
		Vector = { 178, 80, 1.70, 8.5 },
		Anvil = { 168, 91, 1.81, 10 },
	}
	local configs = {}
	for key, v in pairs(P.stats) do
		local c = table.clone(tune)
		c.top, c.acceleration, c.steering, c.grip = table.unpack(v)
		c.radius = 3.5
		configs[key] = c
	end
	P.config = configs
	local function spawn(t, s, d, side)
		local p = t.sample(d)
		s.t, s.d, s.x, s.y, s.z = p.t, d, p.x - side * p.dz, t.height(d, side) + tune.hover, p.z + side * p.dx
		s.yaw, s.pitch, s.bank = math.atan2(p.dz, p.dx), math.atan(p.slope), math.atan(t.bank(d))
		s.vx, s.vz, s.speed, s.turn, s.boost, s.contactGrace = 0, 0, 0, 0, 0, 0
		s.cool, s.skill = 0, 0
		s.impact, s.wallStamp, s.wallPeak, s.slip = 0, -1, 0, 0
		s.collision, s.fatal = false, false
		s.wreck, s.shield, s.draft, s.flash, s.land = 0, 0, 0, 0, 0
		s.air, s.shortcut = false, false
		s.flight, s.vy, s.lip, s.jump = 0, 0, 0, 0
		s.kind = "None"
		s.drift, s.earned, s.skid, s.bridge, s.routeTime = 0, 0, 0, false, 0
		s.surface, s.traction, s.motor, s.roll = table.unpack(t.surface(d))
		s.displayCut = 0
		s.padTail = 0
		s.resetCd = 2
		resetGear(s)
	end
	function P.new(t, key: string, i: number)
		local s = { craft = key, charge = 0, path = {}, gate = 0, epoch = 0, age = 0, stall = 0, safe = -9, high = -9 }
		s.loadQ, s.loadE, s.usedQ, s.usedE = 1, 3, false, false
		spawn(t, s, -9 - math.floor((i - 1) / 2) * 16, if i % 2 == 0 then 9 else -9)
		s.resetCd, s.safe, s.high = 0, s.d, s.d
		return s
	end
	function P.copy(s)
		local a = table.clone(s)
		a.path = {}
		return a
	end
	function P.pack(s)
		local a = table.clone(s)
		a.path = nil
		return a
	end

	local function recover(t, s, automatic)
		spawn(t, s, s.safe, 0)
		s.epoch += 1
		if automatic then
			s.shield = 1.5
			s.speed = 48
			s.vx, s.vz = math.cos(s.yaw) * 48, math.sin(s.yaw) * 48
		end
	end

	local function wreck(s)
		if s.bridge then
			-- A failed crossing cannot leave unearned sectors on the scoreboard.
			s.d, s.gate, s.high = s.lip, s.takeGate, s.takeHigh
			s.t = s.takeT
		end
		resetGear(s)
		s.wreck = 2
		s.bridge, s.drift, s.earned, s.skid = false, 0, 0, 0
		s.vx, s.vz, s.vy, s.speed, s.boost, s.turn, s.draft = 0, 0, 0, 0, 0, 0, 0
		s.kind, s.air, s.shortcut = "None", false, false
	end

	local function activate(s, c, duration)
		s.padTail = math.max(s.padTail, duration)
		if s.boost <= 0 or s.kind == "Pad" then
			s.boost, s.kind = math.max(s.boost, duration), "Pad"
		end
		local cs, sn = math.cos(s.yaw), math.sin(s.yaw)
		local impulse = math.max(0, c.top * 1.13 - (s.vx * cs + s.vz * sn))
		s.vx += impulse * cs
		s.vz += impulse * sn
	end

	-- Route distance is unwrapped but each zone is defined on a single lap.
	local function distance(a, b, length)
		return (a - b + length * 0.5) % length - length * 0.5
	end
	local function awardPad(t, s, c, d, side)
		for _, pad in ipairs(t.pads) do
			local delta = distance(d, pad.d, t.length)
			local center = d - delta
			if
				math.abs(delta) <= pad.length * 0.5
				and center > (s.padMark or -1) + 0.01
				and math.abs(side - pad.side) <= pad.width * 0.5
				and (not pad.exit or (s.rewardMark and math.abs(s.rewardMark - (center - pad.d + pad.exit)) < 0.01))
			then
				s.padMark = center
				if pad.kind == "Speed" then
					activate(s, c, 1)
				else
					s.charge = math.min(1, s.charge + 0.4)
					s.flash = 0.65
				end
				break
			end
		end
	end

	-- Cache vertical and horizontal bounds once per circuit, not per physics step.
	local cylinders = setmetatable({}, { __mode = "k" })
	local function posts(t)
		local list = cylinders[t]
		if not list then
			list = {}
			for _, b in ipairs(t.posts) do
				local p = t.sample(b.d)
				local y = t.height(b.d, b.side)
				table.insert(list, {
					x = p.x - b.side * p.dz,
					z = p.z + b.side * p.dx,
					base = y,
					top = y + b.height,
					r = b.radius,
					d = b.d,
				})
			end
			cylinders[t] = list
		end
		return list
	end

	-- First intersection between a finite displacement and a radius-expanded post.
	local function pillar(b, r, x, z, dx, dz)
		local a, c = x - b.x, z - b.z
		local rr = b.r + r
		local v = a * dx + c * dz
		local len = dx * dx + dz * dz
		local sep = a * a + c * c - rr * rr
		if sep >= 0 and (v >= 0 or len == 0 or v * v < len * sep) then
			return nil
		end
		local alpha = if sep <= 0 then 0 else sep / (-v + math.sqrt(math.max(0, v * v - len * sep)))
		if alpha > 1 then
			return nil
		end
		a, c = a + dx * alpha, c + dz * alpha
		local normal = math.sqrt(a * a + c * c)
		if normal < 1e-6 then
			a, c = 1, 0
		else
			a, c = a / normal, c / normal
		end
		return b.x + (rr + 0.005) * a, b.z + (rr + 0.005) * c, a, c, true, alpha
	end
	local function wall(t, s, c, x, z, dx, dz)
		local b = t.project(s.t, x + dx, z + dz)
		local bw = t.half(t.dist(b.t)) - c.radius
		if math.abs(b.side) <= bw then
			return x + dx, z + dz, 0, 0, false, 1
		end
		local sign = math.sign(b.side)
		local a = t.project(s.t, x, z)
		local before = t.half(t.dist(a.t)) - c.radius - sign * a.side
		local alpha = math.clamp(before / math.max(1e-9, before + sign * b.side - bw), 0, 1)
		local p = t.project(s.t, x + dx * alpha, z + dz * alpha)
		local half, grade = t.half(t.dist(p.t))
		local w = half - c.radius
		local bank = grade / math.max(0.1, 1 - sign * w * p.curve)
		local scale = math.sqrt(1 + bank * bank)
		local wx, wz = (sign * p.dz + bank * p.dx) / scale, (-sign * p.dx + bank * p.dz) / scale
		return p.x - sign * p.dz * (w - 0.005), p.z + sign * p.dx * (w - 0.005), wx, wz, true, alpha
	end

	local function safeGate(t, d)
		-- Recover on intact center pavement, clear of the jump itself and its landing.
		for _, o in ipairs(t.movers) do
			if math.abs(distance(d, o.d, t.length)) < 26 then
				return false
			end
		end
		for _, j in ipairs(t.jumps) do
			local u = distance(d, j.d, t.length)
			if u >= -j.ramp - 12 and u <= j.length + 15 then
				return false
			end
		end
		for _, b in ipairs(t.posts) do
			if math.abs(distance(d, b.d, t.length)) < b.radius + 15 and math.abs(b.side) < b.radius + 6 then
				return false
			end
		end
		return true
	end

	-- Launch is a physical choice of lane. Flight is a gravity arc with limited steering.
	-- Use the predicted height of the far deck to set takeoff pitch on graded circuits.
	local duration, gravity = 0.8, 150
	local function lift(t, s, j, index, p, d, speed)
		s.jump, s.lip = index, d - distance(d, j.d, t.length)
		s.air, s.shortcut = true, j.shortcut
		s.drift, s.skid = 0, 0
		if
			j.shortcut
			and s.kind == "Boost"
			and s.boost > 0
			and speed >= 204
			and math.abs(p.side - j.side) <= 7.3
			and s.lip > (s.rewardMark or -1) + 0.01
		then
			s.bridge = true
			s.takeT, s.takeGate, s.takeHigh = p.t, s.gate, math.max(s.high, d)
			s.side = p.side - j.side
			s.cross = math.clamp(s.vz * p.dx - s.vx * p.dz, -20, 20)
			s.offset = math.max(d - s.lip, 0)
			s.flight = 0
			s.vy = 115
			s.turn, s.slip = 0, 0
			return
		end
		if not j.shortcut and speed < 96 then
			local add = 96 - speed
			s.vx += add * p.dx
			s.vz += add * p.dz
			speed = 96
		end
		s.flight = math.max(0, (d - s.lip) / math.max(1, speed))
		-- Only a live propulsion burn engages the full lift on an amber ramp.
		-- Even a rear collision cannot propel an unpowered craft across the break.
		local hang = if j.shortcut then math.min(duration, 134 / math.max(speed, 1)) else duration
		local fromY = t.height(j.d, p.side) + tune.hover
		local toY = t.base(s.lip + speed * hang, p.side) + tune.hover
		local launchV = (toY - fromY) / hang + gravity * hang * 0.5
		s.vy = launchV - gravity * s.flight
		s.y = fromY + (launchV + s.vy) * 0.5 * s.flight
	end
	local function flight(t, s, c, p, d, dt)
		local j = t.jumps[s.jump]
		local baseY = t.base(d, p.side) + tune.hover
		s.flight += dt
		s.y += dt * (s.vy - gravity * dt * 0.5)
		s.vy -= gravity * dt
		local cleared = d >= s.lip + j.length
		if not cleared and (d < s.lip or math.abs(p.side - j.side) > j.width * 0.5) then
			wreck(s)
			return
		end
		if s.vy < 0 and s.y <= baseY then
			if not cleared then
				-- Missing the far lip is a fall, even if the next tick reaches it.
				wreck(s)
				return
			end
			if j.shortcut then
				wreck(s)
				return
			end
			s.air, s.shortcut, s.land, s.vy = false, false, 0.32, 0
			s.y = t.height(d, p.side) + tune.hover
		end
	end
	local function ground(t, s, p, d)
		s.y = t.height(d, p.side) + tune.hover
		for index, j in ipairs(t.jumps) do
			local u = distance(d, j.d, t.length)
			if u >= 0 and u < j.length and math.abs(p.side - j.side) <= j.width * 0.5 then
				local speed = p.dx * s.vx + p.dz * s.vz
				if d > s.d and d - s.d > u and speed > 0 then
					lift(t, s, j, index, p, d, speed)
				else
					-- Lateral entry or reverse entry into open space has no takeoff impulse.
					wreck(s)
				end
				return
			end
		end
	end

	local function decay(value, dt)
		return if value < dt + 1e-7 then 0 else value - dt
	end
	-- Magnetic jump stream. Forward speed and lateral motion remain controllable.
	-- Simulate one tick of travel, with no direct jump to a gate or the landing.
	local function fly(t, s, c, steer, gas, brake, dt)
		local b = t.branch
		local u = s.offset / b.span
		local approach = math.clamp((u - 0.74) / 0.26, 0, 1)
		local speed = if brake then 142 elseif gas then 306 else 236
		local target = speed + (186 - speed) * approach
		s.speed += (target - s.speed) * (1 - math.exp(-dt * 6))
		s.offset = math.min(b.span, s.offset + s.speed * dt)
		s.flight += dt
		s.cross += (steer * 35 - s.cross) * (1 - math.exp(-dt * 7))
		s.side += s.cross * dt
		if math.abs(s.side) > b.limit or (s.offset >= b.span and math.abs(s.side) > 9) then
			wreck(s)
			return
		end
		local p = b.point(s.offset)
		local f = s.offset / b.span
		local d = s.lip + f * (b.to - b.from)
		local sector = t.length / 24
		local gate = (s.gate + 1) * sector
		if d >= gate and s.d < gate then
			s.gate += 1
		end
		s.t, s.d, s.high = t.sample(d).t, d, math.max(d, s.high)
		s.x, s.z = p.x - p.dz * s.side, p.z + p.dx * s.side
		s.y = p.y + tune.hover
		s.yaw = math.atan2(p.dz, p.dx) + math.atan2(s.cross, s.speed)
		local along = s.speed / math.sqrt(1 + p.slope * p.slope)
		s.vx, s.vz, s.vy = along * p.dx - s.cross * p.dz, along * p.dz + s.cross * p.dx, p.slope * along
		s.pitch += (math.atan(p.slope) - s.pitch) * (1 - math.exp(-dt * 10))
		s.bank += (-steer * 0.31 - s.bank) * (1 - math.exp(-dt * 8))
		s.kind, s.boost = "Pad", 0.3
		if s.offset >= b.span then
			s.air, s.shortcut, s.bridge = false, false, false
			s.y, s.vy, s.land = t.height(d, s.side) + tune.hover, 0, 0.32
			s.rewardMark, s.displayCut, s.routeTime = s.lip, 1.15, s.flight
			s.safe = d
			s.pitch = math.atan(t.sample(d).slope)
			s.charge = math.min(1, s.charge + 0.22)
			activate(s, c, 0.72)
		end
	end
	local function message(s, txt, n)
		s.status, s.notice = txt, n
	end
	local function setRoad(t, s, d, side, v)
		local p = t.sample(d)
		s.x, s.y, s.z = p.x - side * p.dz, t.height(d, side) + tune.hover, p.z + side * p.dx
		s.t, s.d = p.t, d
		s.vx, s.vz, s.speed = v * p.dx, v * p.dz, v
		s.yaw, s.pitch = math.atan2(p.dz, p.dx), math.atan(p.slope)
		s.turn, s.slip = 0, 0
	end
	local function enter(s, l, start, offset, good)
		s.rail, s.channel, s.laneTime = l.id, start, 0
		s.edge = math.clamp(offset, -5, 5)
		s.fastLane = good
		s.turn, s.slip, s.skid, s.drift = 0, 0, 0, 0
		s.high = math.max(s.high, s.d)
		s.collision = false
	end
	-- Magnetic express lane. Retain a lateral control range and decelerate on
	-- braking or rail contact. The last 130 studs blend back to the main deck.
	local function coast(t, s, steer, gas, brake, dt)
		local l = t.lanes[s.rail]
		local left = s.channel + l.to - l.from - s.d
		local delta = steer * dt * 22
		local target = if brake
			then 94
			elseif not gas then 147
			elseif not s.fastLane then 164
			elseif l.point then (if l.kind == "Gate" then 219 else 211)
			else 315
		if math.abs(s.edge + delta) > 5.8 then
			target = 126
		end
		s.edge = math.clamp(s.edge + delta, -5.8, 5.8) * math.exp(-dt * 1.65)
		local u = math.clamp(left / 130, 0, 1)
		local a = u * u * (3 - 2 * u)
		s.speed += (target * a + math.min(target, 165) * (1 - a) - s.speed) * (1 - math.exp(-dt * 8))
		local step: number = if l.point
			then s.speed * dt * (l.to - l.from) / l.span
			else s.speed * dt / math.clamp(1 - t.at(s.t).curve * l.side * a, 0.73, 1.3)
		local d = s.d + math.min(left, step)
		local gate = (s.gate + 1) * t.length / 24
		if d >= gate and s.d < gate then
			s.gate += 1
		end
		local ox, oz = s.x, s.z
		u = math.clamp((left - step) / 130, 0, 1)
		a = u * u * (3 - 2 * u)
		if l.point then
			local m = l.point((d - s.channel) / (l.to - l.from))
			s.t, s.d = t.sample(d).t, d
			s.x, s.z = m.x - m.dz * s.edge * a, m.z + m.dx * s.edge * a
			s.vx, s.vz = s.speed * m.dx, s.speed * m.dz
			s.y = m.y + tune.hover
			s.pitch = math.atan(m.slope)
		else
			setRoad(t, s, d, (l.side + s.edge) * a, s.speed)
		end
		s.yaw = math.atan2(s.z - oz, s.x - ox)
		s.bank += (math.atan(t.bank(d)) - 0.18 * steer - s.bank) * (1 - math.exp(-dt * 9))
		s.surface = t.surface(d)[1]
		s.high = math.max(d, s.high)
		s.laneTime += dt
		s.boost = if s.fastLane then 0.18 else 0
		s.kind = if s.fastLane then "Pad" else "None"
		s.padTail = 0
		if left <= step + 0.00001 then
			s.rail = 0
			if safeGate(t, d) then
				s.safe = d
			end
			local m = t.sample(d)
			s.yaw = math.atan2(m.dz, m.dx)
			if s.fastLane then
				s.charge = math.min(1, s.charge + 0.12)
				message(s, l.name .. "   +12%", 0.78)
			else
				message(s, "Shift + 조향으로 진입", 0.9)
			end
		end
	end
	local function blink(t, s, roster)
		local p = t.project(s.t, s.x, s.z)
		local side = p.side
		local goal = s.d + 60
		local x = s.d % t.length
		if s.d < s.high - 1 or s.speed < 20 or s.vx * p.dx + s.vz * p.dz < 14 or x + 60 >= t.length - 10 then
			return false
		end
		for _, j in ipairs(t.jumps) do
			if x <= j.d + j.length + 4 and x + 60 > j.d - j.ramp - 3 then
				return false
			end
		end
		local door
		for _, l in ipairs(t.lanes) do
			if x + 60 >= l.from - 5 and x <= l.to and l.sign * side > 9 then
				if l.kind == "Gate" and x < l.from and x + 60 > l.from + 6 and math.abs(side - l.side) <= 6 then
					door = l
				else
					return false
				end
			end
		end
		for n = 0, 60, 5 do
			if math.abs(side) > t.half(s.d + n) - 4.1 then
				return false
			end
		end
		local dest = t.sample(goal)
		local xx, zz = dest.x - side * dest.dz, dest.z + side * dest.dx
		for _, post in ipairs(posts(t)) do
			if (xx - post.x) ^ 2 + (zz - post.z) ^ 2 < (post.r + 6) ^ 2 then
				return false
			end
		end
		for _, m in ipairs(t.movers) do
			if
				math.abs(distance(goal, m.d, t.length)) < m.radius + 10
				and math.abs(t.slide(m, s.age) - side) < m.radius + 8
			then
				return false
			end
		end
		for _, v in ipairs(roster or {}) do
			local other = v.s
			if other and other ~= s and not other.finish and (xx - other.x) ^ 2 + (zz - other.z) ^ 2 < 100 then
				return false
			end
		end
		local gate = (s.gate + 1) * t.length / 24
		if s.d < gate and goal >= gate then
			s.gate += 1
		end
		setRoad(t, s, goal, side, s.speed)
		s.high = math.max(s.high, goal)
		if door then
			enter(s, door, goal - x - 60 + door.from, side - door.side, true)
		end
		s.epoch += 1
		return true
	end
	-- Called on server commands only. No inventory deduction until validation succeeds.
	function P.use(t, s, key, roster)
		if
			(key ~= "Q" and key ~= "E")
			or s.finish
			or s.wreck > 0
			or s.stall > 0
			or s.air
			or s.rail ~= 0
			or s["used" .. key]
		then
			return false
		end
		local id = s["load" .. key]
		if not P.items[id] then
			return false
		end
		local seconds = P.items[id].time
		if id == 1 then
			if s.shield > 0 then
				return false
			end
			s.guard = seconds
		elseif id == 2 then
			if not blink(t, s, roster) then
				message(s, "블링크   /   착지 지점 확인", 0.65)
				return false
			end
			s.blink = seconds
		elseif id == 3 then
			if s.kind == "Boost" or s.speed < 18 or s.vx * math.cos(s.yaw) + s.vz * math.sin(s.yaw) < 14 then
				message(s, "오버차지   /   가속 후 사용", 0.6)
				return false
			end
			s.pulse, s.kind, s.boost = seconds, "Boost", seconds
		elseif id == 4 then
			s.anchor = seconds
		elseif id == 5 then
			s.phase = seconds
		end
		s["used" .. key] = true
		message(s, P.items[id].label, 0.65)
		return true
	end
	local function absorb(s)
		if s.guard <= 0 then
			return false
		end
		s.guard = 0
		s.fatal = false
		s.blocked = 0.55
		message(s, "실드 방어", 0.72)
		return true
	end
	local function lane(t, s, p, d, slide)
		for _, l in ipairs(t.lanes) do
			local x = distance(d, l.from, t.length)
			if x < 0 or x > (if l.point then 64 else l.to - l.from - 130) then
				continue
			end
			local offset = p.side * l.sign
			if offset <= 9.6 then
				continue
			end
			if d > s.d and d - s.d > x and offset >= 17.5 and offset <= 32.6 and d > s.high then
				if l.kind == "Gate" and not t.shutter(s.age) then
					s.impact = s.speed
					s.collision = true
					if s.speed >= 105 and s.shield <= 0 and not absorb(s) then
						wreck(s)
						return true
					end
					setRoad(t, s, d - x - 5.2, p.side, 0)
					message(s, "격벽 닫힘", 0.5)
					return true
				end
				local good = l.kind ~= "Drift" or s.driftKey > 0 or slide
				enter(s, l, d - x, p.side - l.side, good)
				return false
			end
			-- The inner divider is solid also in reverse and during Phase Shift.
			local centre = 9.59 * l.sign
			local m = t.sample(d)
			s.x, s.z = m.x - centre * m.dz, m.z + centre * m.dx
			local forward = math.max(-32, s.vx * m.dx + s.vz * m.dz)
			s.vx, s.vz = forward * m.dx, forward * m.dz
			p.side = centre
			s.collision = true
		end
		return false
	end
	function P.step(t, s, mask: number)
		if s.finish then
			return
		end
		local c, dt = configs[s.craft], P.dt
		local function on(bit)
			return bit32.band(mask, bit) ~= 0
		end
		local gas, brake = on(1), on(2)
		local steer = (if on(8) then 1 else 0) - (if on(4) then 1 else 0)
		local reset, fire = on(64) and not s.wasReset, on(32) and not s.wasBoost
		s.wasReset, s.wasBoost = on(64), on(32)
		s.age += dt
		s.displayCut = decay(s.displayCut, dt)
		s.earned = 0
		s.guard, s.phase, s.anchor = decay(s.guard, dt), decay(s.phase, dt), decay(s.anchor, dt)
		s.blink, s.pulse, s.blocked = decay(s.blink, dt), decay(s.pulse, dt), decay(s.blocked, dt)
		s.notice, s.driftKey = decay(s.notice, dt), decay(s.driftKey, dt)
		s.flash, s.land = decay(s.flash, dt), decay(s.land, dt)
		s.resetCd = decay(s.resetCd, dt)
		if s.wreck > 0 then
			s.collision, s.impact = false, 0
			s.wreck = decay(s.wreck, dt)
			if s.wreck == 0 then
				recover(t, s, true)
			end
			return
		end
		if s.stall > 0 then
			s.stall = decay(s.stall, dt)
			return
		end
		if reset and s.resetCd == 0 and not s.air then
			recover(t, s, false)
			return
		end
		if s.rail ~= 0 then
			coast(t, s, steer, gas, brake, dt)
			return
		end
		if s.bridge then
			fly(t, s, c, steer, gas, brake, dt)
			return
		end
		local surface = t.surface(s.d)
		s.surface = surface[1]
		local blend = 1 - math.exp(-dt * 9)
		s.traction += (surface[2] - s.traction) * blend
		s.motor += (surface[3] - s.motor) * blend
		s.roll += (surface[4] - s.roll) * blend
		local q = t.at(s.t)
		local sn, cs = math.sin(s.yaw), math.cos(s.yaw)
		local f = s.vx * cs + s.vz * sn
		s.boost = decay(s.boost, dt)
		s.padTail = decay(s.padTail, dt)
		if s.boost == 0 then
			s.boost = s.padTail
			s.kind = if s.boost > 0 then "Pad" else "None"
		end
		if fire and s.charge >= 0.99999 and f > 18 and not brake and not s.air and s.kind ~= "Boost" then
			s.boost, s.kind, s.charge = 2.5, "Boost", 0
		end
		local axis = math.clamp(f / 21, -1, 1)
		if s.contactGrace > 0 and (gas or brake) and math.abs(f) < 21 then
			axis = if brake then -1 else 1
		end
		-- Arcade slide: a bounded heading/velocity angle, progressive entry and
		-- automatic recovery. No mandatory countersteer or speed injection.
		local slide = on(16) and steer ~= 0 and not brake and not s.air and f > 56 and s.contactGrace <= 0
		if slide then
			s.driftKey = 0.42
		end
		s.drift += ((if slide then 1 else 0) - s.drift) * (1 - math.exp(-dt * (if slide then 12 else 13)))
		if s.drift < 0.002 then
			s.drift = 0
		end
		local turn = steer
			* (1 + 1.19 * s.drift)
			* c.steering
			* (if s.anchor > 0 then 1.14 else 1)
			* axis
			/ (1 + s.speed * 0.0037)
			* (if s.air then 0.55 else 1)
		local counter = turn * s.turn < 0
		s.turn += (turn - s.turn) * (1 - math.exp(
			-dt * (if steer == 0 then 25 elseif counter then 30 - 4 * s.drift else 15 - 5 * s.drift)
		))
		s.yaw += s.turn * dt
		sn, cs = math.sin(s.yaw), math.cos(s.yaw)
		f = s.vx * cs + s.vz * sn
		local lateral = -s.vx * sn + s.vz * cs
		local grip = c.grip * (if steer == 0 or counter then 1.9 else 1.34)
		grip *= if s.anchor > 0 then 1.42 else s.traction
		local sliding = s.drift > 0 and not s.air and f > 18
		local slipAngle = 0
		if sliding then
			-- Steering determines where the nose points; velocity tracks the
			-- requested slip angle instead of instantly following the hull.
			-- Preserve the length of the velocity vector while rotating it.
			local speed = math.sqrt(f * f + lateral * lateral)
			local wanted = if slide and not counter then -steer * 0.23 * s.drift ^ 2 else 0
			local current = math.atan2(lateral, f)
			local rate = if slide and not counter then 15 else 14
			slipAngle = math.clamp(current + (wanted - current) * (1 - math.exp(-dt * rate)), -0.43, 0.43)
			f, lateral = speed, 0
		else
			lateral *= math.exp(-grip * dt * (if s.air then 0.62 else 1))
		end
		local ratio = if s.kind == "Boost"
			then 1.6
			elseif s.kind == "Pad" then 1.4
			elseif s.boost > 0 then 1.36
			else s.roll + s.draft * 0.06
		local target = c.top * ratio
		local throttle = if brake
			then (if f > 0 then -c.brake * 1.7 else -c.acceleration * 0.62)
			elseif gas then c.acceleration * math.clamp((target - f) / 34, -1.5, 1) * (if s.boost > 0
				then 2.4
				else 1)
			else -math.sign(f) * math.min(12, math.abs(f) / dt)
		if not s.air then
			f = math.clamp(
				f
					+ dt
						* (throttle * (if s.boost > 0 then 1 else s.motor) - s.drift * 10 - 19 * q.slope * (q.dx * cs + q.dz * sn)),
				-32,
				c.top * 1.64
			)
		end
		if sliding then
			f, lateral = f * math.cos(slipAngle), f * math.sin(slipAngle)
		end
		s.vx, s.vz = f * cs - lateral * sn, f * sn + lateral * cs
		local list = posts(t)
		local function sweep(x, z, dx, dz)
			local ex, ez, nx, nz, hit, alpha = wall(t, s, c, x, z, dx, dz)
			for _, b in ipairs(list) do
				if
					math.abs(x - b.x) < b.r + 11
					and math.abs(z - b.z) < b.r + 11
					and s.y >= b.base - 1
					and s.y <= b.top + 1
					and math.abs(distance(s.d, b.d, t.length)) < b.r + 38
				then
					local px, pz, wx, wz, touch, frac = pillar(b, c.radius, x, z, dx, dz)
					if touch and frac <= alpha then
						ex, ez, nx, nz, hit, alpha = px, pz, wx, wz, true, frac
					end
				end
			end
			-- Sweep against the moving centre in relative coordinates. Respect
			-- the remaining fraction when the same tick also grazes a wall.
			local elapsed = 0
			for _, seg in ipairs(s.path) do
				elapsed += seg.dt
			end
			for _, o in ipairs(t.movers) do
				if s.phase > 0 or math.abs(distance(s.d, o.d, t.length)) > 35 then
					continue
				end
				local side = t.slide(o, s.age - dt + elapsed)
				local shift = t.slide(o, s.age) - side
				local m = o.p
				local base = m.y + o.grade * side + t.lift(o, s.age)
				if o.style == 9 and t.lift(o, s.age) > 3 then
					continue
				end
				if s.y < base - 1 or s.y > base + o.height + 1 then
					continue
				end
				local hull = { x = m.x - m.dz * side, z = m.z + m.dx * side, r = o.radius }
				local ux, uz = -m.dz * shift, m.dx * shift
				local px, pz, wx, wz, touch, frac = pillar(hull, c.radius, x, z, dx - ux, dz - uz)
				if touch and frac <= alpha then
					ex, ez, nx, nz, hit, alpha = px + ux * frac, pz + uz * frac, wx, wz, true, frac
				end
			end
			return ex, ez, nx, nz, hit, alpha
		end
		s.contactGrace = decay(s.contactGrace, dt)
		local hit = contact(s, c, dt, sweep, f)
		s.shield = decay(s.shield, dt)
		if s.fatal and not absorb(s) then
			wreck(s)
			return
		end
		local p = t.project(s.t, s.x, s.z)
		local d: number = t.dist(p.t)
		if not s.air and lane(t, s, p, d, slide) then
			return
		end
		local advancing = d > s.d
		local newGround = d > s.high and advancing
		local previouslyAir = s.air
		if s.air then
			flight(t, s, c, p, d, dt)
		else
			ground(t, s, p, d)
		end
		if s.wreck > 0 then
			return
		end
		local valid = newGround
			and not s.collision
			and not brake
			and not hit
			and f > 25
			and s.contactGrace <= 0
			and not s.air
			and not previouslyAir
		s.skid = if slide and valid and math.abs(lateral) > 5 then s.drift else 0
		if valid then
			if gas and s.boost == 0 then
				local base = math.min(1, s.charge + dt * 0.07)
				local gain = 0.18 * s.skid * math.clamp((math.abs(lateral) - 5) / 14, 0, 1)
				s.charge = math.min(1, base + dt * gain * (1 + 0.10 * (s.level or 0)))
				s.earned = s.charge - base
			end
			awardPad(t, s, c, d, p.side)
		end
		if newGround then
			s.high = d
		end
		s.slip = math.atan2(lateral, math.max(1, math.abs(f)))
		s.speed = math.sqrt(s.vx * s.vx + s.vz * s.vz)
		local along, across = p.dx * cs + p.dz * sn, p.dx * sn - p.dz * cs
		local grade = t.bank(d)
		local bank = if s.air then 0 else math.atan(grade * along - p.slope * across)
		s.bank += (bank - math.clamp(
			s.turn * s.speed / 760 - slipAngle * 0.28,
			-0.34 - 0.06 * s.drift,
			0.34 + 0.06 * s.drift
		) - s.bank) * (1 - math.exp(-7 * dt))
		local pitch = if s.air
			then math.atan2(s.vy, math.max(1, s.speed))
			else math.atan(p.slope * along + grade * across)
		if not s.air then
			for _, j in ipairs(t.jumps) do
				local delta = distance(d, j.d, t.length)
				if delta >= -j.ramp and delta <= 0 and math.abs(p.side - j.side) <= j.width * 0.5 then
					pitch += math.atan(j.rise / j.ramp) * along
				end
			end
		end
		s.pitch += (pitch - s.pitch) * (1 - math.exp(-19 * dt))
		local sector = t.length / 24
		local nextGate = (s.gate + 1) * sector
		if advancing and d >= nextGate and s.d < nextGate then
			s.gate += 1
			if not s.air and safeGate(t, nextGate) then
				s.safe = nextGate
			end
			if s.gate % 24 == 0 then
				local crossed = s.age - dt * (d - nextGate) / (d - s.d)
				local lap = crossed - (s.lapStart or 0)
				if not s.best or lap < s.best then
					s.best = lap
				end
				s.lapStart = crossed
				if s.gate == 24 * t.laps then
					s.finish = crossed
				end
			end
		end
		s.d, s.t = d, p.t
	end
	-- Resolve hull contact in the tangent plane. Never switch road sheets or award progress.
	function P.bump(t, a, b)
		-- Do not allow a perfect launch to catapult a stalled pilot in front.
		if
			a.phase > 0
			or b.phase > 0
			or a.rail ~= 0
			or b.rail ~= 0
			or a.bridge
			or b.bridge
			or a.age < 1.65
			or b.age < 1.65
		then
			return
		end
		if
			a.finish
			or b.finish
			or a.wreck > 0
			or b.wreck > 0
			or a.shield > 0
			or b.shield > 0
			or a.stall > 0
			or b.stall > 0
			or math.abs(a.y - b.y) > 5
		then
			return
		end
		local x, z = b.x - a.x, b.z - a.z
		local r = math.sqrt(x * x + z * z)
		if r >= 7 then
			return
		end
		if r < 0.00001 then
			x, z = 1, 0
		else
			x, z = x / r, z / r
		end
		local closing = (a.vx - b.vx) * x + (a.vz - b.vz) * z
		-- Clamp the accumulated separation when a packed grid concertinas.
		local impulse = math.max(0, closing * 0.57 + math.min(4, (7 - r) * 1.2))
		a.vx -= x * impulse
		a.vz -= z * impulse
		b.vx += x * impulse
		b.vz += z * impulse
	end
	return P
end
