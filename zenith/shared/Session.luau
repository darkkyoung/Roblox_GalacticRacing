return function(G)
	return function(D, R, K, c, t)
		local r = G.new(t, if t.sprint then 1 else c.laps)
		local s = { race = r, ticks = 0, hits = 0, resets = 0, epoch = 1, mask = 0 }
		local function place(g)
			s.car = D.new(g.x + g.dx, g.z + g.dz, t.ground(g.x, g.z) + c.hover, math.atan2(g.dz, g.dx))
		end
		place(r.anchor)
		function s.tick(mask)
			s.ticks += 1
			local i = K.decode(mask)
			local prev = s.mask
			s.mask = mask
			if r.phase == "Countdown" then
				r.wait -= c.step
				if r.wait <= 0 then
					r.wait = 0
					r.phase = "Racing"
				end
				return
			end
			if r.phase ~= "Racing" then
				return
			end
			if (i.reset and not K.decode(prev).reset) or r.away > 2.2 or not t.ground(s.car.x, s.car.z) then
				local old = s.car
				place(r.anchor)
				for _, key in ipairs({ "charge", "heat", "cool", "skillCd" }) do
					s.car[key] = old[key]
				end
				r.away = 0
				s.resets += 1
				s.epoch += 1
				r.clock += c.step
				return
			end
			local v = s.car
			local x, z = v.x, v.z
			D.step(v, i, c, c.step, t.ground, t.sweep, s.policy)
			local used = 0
			if not s.survey then
				if v.collision then
					s.hits += 1
					for _, leg in ipairs(v.path) do
						if r.phase == "Finished" then
							break
						end
						r.clock += used
						G.leg(t, r, leg.ax, leg.az, leg.bx, leg.bz, v.y, leg.dt, not v.ground)
						if r.phase ~= "Finished" then
							r.clock -= used
						end
						used += leg.dt
					end
				else
					G.leg(t, r, x, z, v.x, v.z, v.y, c.step, not v.ground)
				end
				local fraction, d, lane, arc = G.locate(t, r, v.x, v.z)
				r.fraction = fraction
				-- If a split was missed, make R available promptly even on long straights.
				local witness = lane.witness[r.vis[if lane.cut then 2 else 1] + 1]
				local missed = witness and arc > witness.s + 35
				r.away = if d > 300 or missed then r.away + c.step else 0
			end
			if r.phase ~= "Finished" then
				r.clock += c.step
				if not s.survey and r.clock >= c.timeout then
					r.phase = "DNF"
				end
			end
		end
		function s.progress()
			return r.passed + (if r.phase == "Finished" then 0 else r.fraction)
		end
		function s.snapshot(_mask)
			local v = s.car
			return {
				tick = s.ticks,
				epoch = s.epoch,
				x = v.x,
				y = v.y,
				z = v.z,
				yaw = v.yaw,
				speed = math.sqrt(v.vx ^ 2 + v.vz ^ 2),
				turn = v.turn,
				slip = v.slip,
				drift = v.drifting,
				charge = v.charge,
				boost = v.kind,
				heat = v.heat,
				cool = v.cool,
				skillCd = v.skillCd,
				bank = v.bank,
				air = not v.ground,
				hits = s.hits,
				resets = s.resets,
				phase = r.phase,
				clock = r.clock,
				count = r.wait,
				lap = r.lap,
				laps = r.laps,
				cp = r.next,
				n = t.activeCount,
				rank = 1,
				finish = r.finish,
				branch = r.edge or 0,
				fraction = r.fraction,
				away = r.away,
				progress = s.progress(),
				witness = math.max(r.vis[1], r.vis[2]),
			}
		end
		return s
	end
end
