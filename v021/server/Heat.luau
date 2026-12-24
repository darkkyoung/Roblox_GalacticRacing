-- Membership, readiness, race clock and results are entirely server-owned.
return function(C, P, emit, Ignition, wake)
	local rooms, playerRoom = {}, {}
	local serial = 0
	local store = {}
	local function bag(id)
		if not store[id] then
			store[id] = table.create(#P.items, 3)
		end
		return store[id]
	end
	local function stock(id)
		emit(id, "Inventory", 0, table.clone(bag(id)))
	end
	local function forget(id)
		store[id] = nil
	end
	local function announce(r, kind, payload)
		for _, v in ipairs(r.list) do
			if kind == "Frame" then
				-- Prediction needs the local pilot only. Other cars only need transforms for interpolation.
				local copy = table.clone(payload)
				copy.list = {}
				for i, row in ipairs(payload.list) do
					copy.list[i] = if row.id == v.id
						then row
						else {
							id = row.id,
							name = row.name,
							craft = row.craft,
							skin = row.skin,
							trail = row.trail,
							x = row.x,
							y = row.y,
							z = row.z,
							yaw = row.yaw,
							pitch = row.pitch,
							bank = row.bank,
							epoch = row.epoch,
							age = row.age,
							speed = row.speed,
							boost = row.boost,
							kind = row.kind,
							d = row.d,
							wreck = row.wreck,
							shield = row.shield,
							phase = row.phase,
							guard = row.guard,
							blink = row.blink,
							blocked = row.blocked,
							anchor = row.anchor,
							pulse = row.pulse,
							finish = row.finish,
						}
				end
				emit(v.id, kind, r.serial, copy)
			else
				emit(v.id, kind, r.serial, payload)
			end
		end
	end
	local function remove(id, why)
		local r = playerRoom[id]
		if not r then
			return
		end
		playerRoom[id] = nil
		for i, v in ipairs(r.list) do
			if v.id == id then
				table.remove(r.list, i)
				break
			end
		end
		emit(id, "Lobby", r.serial, why)
		if #r.list == 0 then
			rooms[r.serial] = nil
		elseif #r.list < r.min then
			if r.phase == "Queue" then
				r.timer = nil
			elseif r.phase == "Load" or r.phase == "Count" then
				while #r.list > 0 do
					remove(r.list[1].id, "참가자 부족")
				end
			end
		end
	end
	local function join(id, name, route, craft, solo, loadout, profile)
		local q, e = 1, 3
		if loadout ~= nil then
			if type(loadout) ~= "table" then
				return
			end
			q, e = loadout[1], loadout[2]
			if type(q) ~= "number" or type(e) ~= "number" or q == e or not P.items[q] or not P.items[e] then
				return
			end
		end
		if
			playerRoom[id]
			or type(route) ~= "number"
			or route ~= 4
			or not C.routes[route]
			or type(craft) ~= "string"
			or not P.config[craft]
		then
			return
		end
		if bag(id)[q] < 1 or bag(id)[e] < 1 then
			stock(id)
			return
		end
		local r = nil
		for _, room in pairs(rooms) do
			if not solo and room.min == 2 and room.track.id == route and room.phase == "Queue" and #room.list < 8 then
				r = room
				break
			end
		end
		if not r then
			serial += 1
			r = {
				track = C.get(route),
				list = {},
				serial = serial,
				phase = "Queue",
				min = if solo then 1 else 2,
				clock = 0,
			}
			rooms[serial] = r
		end
		if #r.list > 0 then
			r.min = 2
		end
		local v = { id = id, name = name, craft = craft, loadQ = q, loadE = e, keys = 0, ready = false, stamp = 0 }
		playerRoom[id] = r
		v.skin = profile and profile.skin or "Factory"
		v.trail = profile and profile.trail or "Plasma"
		v.level = profile and profile.levels[craft] or 0
		table.insert(r.list, v)
		if #r.list >= r.min and not r.timer then
			r.timer = if r.min == 1 then 1 else 5
		end
		r.clock = 0
		announce(r, "Queue", { route = route, size = #r.list, time = r.timer })
	end
	local function packet(r)
		local list = {}
		for _, v in ipairs(r.list) do
			local row = P.pack(v.s)
			row.id = v.id
			row.name = v.name
			table.insert(list, row)
		end
		table.sort(list, function(a, b)
			if a.finish or b.finish then
				if a.finish ~= b.finish then
					return (a.finish or math.huge) < (b.finish or math.huge)
				end
			end
			if a.d == b.d then
				return a.id < b.id
			end
			return a.d > b.d
		end)
		return { list = list, time = r.timer, phase = r.phase, tick = r.tick }
	end
	local function cmd(id, op, code, k)
		if op == "Supply" and not playerRoom[id] then
			-- Free test bench only. A reset fills to the same cap, never stacks.
			forget(id)
			stock(id)
			return
		end
		local r = playerRoom[id]
		if not r or r.serial ~= code then
			return
		end
		if op == "Leave" then
			remove(id, "")
			return
		end
		for _, v in ipairs(r.list) do
			if v.id ~= id then
				continue
			end
			if op == "Use" and r.phase == "Race" and (k == "Q" or k == "E") then
				local item = v.s["load" .. k]
				if bag(id)[item] > 0 and P.use(r.track, v.s, k, r.list) then
					bag(id)[item] -= 1
					stock(id)
					r.clock = 0
				end
				return
			end
			if op == "Ready" and r.phase == "Load" then
				v.ready = true
			end
			if
				op == "Keys"
				and (r.phase == "Race" or r.phase == "Count")
				and type(k) == "number"
				and k >= 0
				and k < 128
				and k % 1 == 0
			then
				v.keys = k
				v.stamp = 0
			end
		end
	end
	local function step()
		for _, r in pairs(rooms) do
			r.clock -= P.dt
			if r.timer then
				r.timer -= P.dt
			end
			if r.phase == "Queue" then
				if r.timer and r.timer <= 0 then
					r.phase = "Load"
					r.timer = 60
					for i, v in ipairs(r.list) do
						v.s = P.new(r.track, v.craft, i)
						v.s.skin, v.s.trail, v.s.level = v.skin, v.trail, v.level
						v.s.power, v.s.overload = 0, false
						v.s.loadQ, v.s.loadE = v.loadQ, v.loadE
					end
					announce(r, "Load", { route = r.track.id })
				elseif r.clock <= 1e-8 then
					r.clock = 0.5
					announce(r, "Queue", { route = r.track.id, size = #r.list, time = r.timer })
				end
			elseif r.phase == "Load" then
				local ready = true
				for _, v in ipairs(r.list) do
					if not v.ready then
						ready = false
					end
				end
				if ready then
					r.phase = "Count"
					r.timer = 3
					r.tick = 0
					r.clock = 0.05
					r.countTicks = 180
					announce(r, "Frame", packet(r))
				elseif r.timer <= 0 then
					while #r.list > 0 do
						remove(r.list[1].id, "서킷 준비 시간 초과")
					end
				end
			elseif r.phase == "Result" then
				if r.timer <= 0 then
					while #r.list > 0 do
						remove(r.list[1].id, "")
					end
				end
			else
				if r.phase == "Count" then
					for _, v in ipairs(r.list) do
						v.stamp += P.dt
						Ignition.rev(v.s, if v.stamp < 0.45 then v.keys else 0)
					end
					r.countTicks -= 1
					r.timer = r.countTicks / 60
					if r.countTicks == 0 then
						for _, v in ipairs(r.list) do
							Ignition.release(v.s)
						end
						r.phase = "Race"
						r.timer = 300
						r.clock = 0.05
						announce(r, "Frame", packet(r))
						continue
					end
				end
				local done = false
				if r.phase == "Race" then
					r.tick += 1
					wake(r.track, r.list, P.dt)
					done = true
					for j, v in ipairs(r.list) do
						v.stamp += P.dt
						P.step(r.track, v.s, if v.stamp < 0.45 then v.keys else 0)
						if not v.s.finish then
							done = false
						end
						for k = 1, j - 1 do
							P.bump(r.track, v.s, r.list[k].s)
						end
					end
					if done or r.timer <= 0 then
						r.phase = "Result"
						r.timer = 18
						announce(r, "Result", packet(r))
						continue
					end
				end
				if r.clock <= 1e-8 then
					r.clock = 0.05
					announce(r, "Frame", packet(r))
				end
			end
		end
	end
	return { forget = forget, rooms = rooms, byId = playerRoom, join = join, remove = remove, cmd = cmd, step = step }
end
