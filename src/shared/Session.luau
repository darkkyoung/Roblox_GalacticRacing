-- Both CLI and Studio run this exact integration path. No engine/platform global dependencies.
return function(D, R, K, c, track)
	local self = {
		race = R.new(track.gates, track.sample(0), c.laps, "Circuit", c.countdown, c.timeout),
		ticks = 0,
		lag = 0,
		dropped = 0,
		resets = 0,
		hits = 0,
		epoch = 0,
		launchArmed = false,
		lastGas = false,
		lastReset = false,
		lastStart = false,
	}
	local function place(g)
		self.car = D.new(g.x + g.dx, g.z + g.dz, g.y + c.hover, math.atan2(g.dz, g.dx))
	end
	local function begin()
		R.begin(self.race)
		place(self.race.start)
		self.epoch += 1
		self.resets = 0
		self.hits = 0
		self.launchArmed = false
		self.lastGas = false
		self.lastReset = false
		self.lastStart = false
		self.launchOpen = true
	end
	function self.tick(mask)
		local i = K.decode(mask)
		local r = self.race
		local s = self.car
		self.ticks += 1
		if (r.phase == "Finished" or r.phase == "DNF") and i.restart and not self.lastStart then
			begin()
		elseif r.phase == "Countdown" then
			if i.gas and not self.lastGas then
				self.launchArmed = r.wait <= c.launchWindow
			end
			if not i.gas then
				self.launchArmed = false
			end
			R.count(r, c.step)
		elseif r.phase == "Racing" then
			if self.launchOpen and (self.launchArmed or (i.gas and not self.lastGas and r.clock < c.launchWindow)) then
				s.boost = c.launchTime
				s.kind = "Launch"
				self.launchOpen = false
			end
			self.launchArmed = false
			if r.clock >= c.launchWindow then
				self.launchOpen = false
			end
			if (i.reset and not self.lastReset) or s.y < -24 then
				place(r.anchor)
				self.resets += 1
				self.epoch += 1
				R.advance(r, c.step, self.car.x, self.car.z, self.car.x, self.car.z, self.car.y)
			else
				local x, z = s.x, s.z
				D.step(s, i, c, c.step, track.ground, track.sweep, self.policy)
				if s.collision then
					self.hits += 1
				end
				if s.collision then
					R.advancePath(r, s.path, s.y)
				else
					R.advance(r, c.step, x, z, s.x, s.z, s.y)
				end
			end
		end
		self.lastGas = i.gas
		self.lastReset = i.reset
		self.lastStart = i.restart
	end
	function self.frame(dt, input)
		-- Bound work on severe debugger stalls; dropped time is visible in telemetry.
		local budget = math.min(dt, 0.25)
		self.dropped += dt - budget
		self.lag += budget
		while self.lag + 1e-9 >= c.step do
			self.lag -= c.step
			self.tick(input())
		end
	end
	function self.snapshot(mask)
		local s = self.car
		local r = self.race
		local rank = R.ranking({
			{
				id = "driver",
				status = if r.phase == "Countdown" then "Racing" else r.phase,
				time = r.finish,
				progress = R.progress(r, track.arcAt(s.x, s.z), track.length),
			},
		})
		return {
			tick = self.ticks,
			epoch = self.epoch,
			x = s.x,
			y = s.y,
			z = s.z,
			yaw = s.yaw,
			speed = math.sqrt(s.vx ^ 2 + s.vz ^ 2),
			turn = s.turn,
			steer = K.decode(mask).steer,
			slip = s.slip,
			drift = s.drifting,
			charge = s.charge,
			boost = s.kind,
			air = not s.ground,
			hits = self.hits,
			resets = self.resets,
			phase = r.phase,
			clock = r.clock,
			count = r.wait,
			lap = r.lap,
			laps = r.laps,
			cp = r.next,
			n = #r.gates,
			rank = if rank[1].id == "driver" then 1 else 0,
			progress = rank[1].progress,
			finish = r.finish,
			dropped = self.dropped,
			wallAngle = s.wallAngle,
			wallKeep = s.wallKeep,
			wallSeen = s.wallStamp >= 0,
		}
	end
	begin()
	return self
end
