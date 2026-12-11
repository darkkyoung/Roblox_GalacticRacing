local run = game:GetService("RunService")
if not run:IsStudio() or not script.Parent:FindFirstChild("CandidateOnly") then
	return
end
local rs = game:GetService("ReplicatedStorage")
local players = game:GetService("Players")
local http = game:GetService("HttpService")
players.CharacterAutoLoads = false
local common = rs:WaitForChild("GR_Phase1")
local lib = rs:WaitForChild("Foundry")
local base, drive, race, keys, session =
	require(common.Tune),
	require(common.Driving),
	require(common.Race),
	require(common.Controls),
	require(common.Session)
local course, league, fleet = require(lib.Course), require(lib.League), require(lib.Fleet)
local rules = require(lib.FlightRules)
keys = rules.keys(keys)
local Series = require(lib.Series)
fleet = Series.fleet(rules.fleet(fleet))
local sectors = require(lib.Sectors)
session = require(lib.OpenSession)(sectors)
local routes = require(lib.Routes)
local circuits, drivers = {}, {}
for _, key in ipairs(Series.keys) do
	local t = routes.build(Series.track(course, require(common.Track), sectors, key), require(common.Track))
	circuits[key] = t
	drivers[key] = routes.drive(require(lib.Arcade)(drive, require(lib.Contact), t.geo), t)
end
local net = Instance.new("Folder")
net.Name = "FoundryNet"
local function remote(name)
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = net
	return e
end
local cmd, input, news, frames = remote("Command"), remote("Input"), remote("State"), remote("Frame")
local profiles, clients, matches, bests = {}, {}, {}, {}
local adapter
local allow = script.Parent:GetAttribute("PrivateQAPlaceId")
if type(allow) == "number" and allow > 0 and game.PlaceId == allow then
	adapter = require(script.Parent.PrivateProfiles).new(
		game:GetService("DataStoreService"):GetDataStore("GR_MERIDIAN_PRIVATE_QA_1"),
		os.time,
		http:GenerateGUID(false),
		task.wait
	)
end
local store = require(lib.DevStore).new(fleet, adapter)
local loading = {}
local function save(id)
	local p = profiles[id]
	if not p then
		return false
	end
	local ok, err = pcall(store.save, id, p)
	if not ok then
		warn("[GR] UNSAVED " .. id .. " " .. tostring(err))
	end
	return ok
end
local seqId = 0
local cap = math.clamp(script.Parent.LobbyCapacity.Value, 8, 100)
local avatars = require(script.Parent.Avatars).new(workspace:WaitForChild("FlightDeck"):WaitForChild("Arrival"))
local rooms = require(script.Parent.Rooms).new(function()
	return http:GenerateGUID(false)
end, function(mode, ps)
	local ids = {}
	for _, p in ipairs(ps) do
		if not clients[p] or not profiles[p.UserId].owned[clients[p].craft] then
			return false
		end
		table.insert(ids, p.UserId)
	end
	return fleet.roster(mode, ids, profiles)
end)
local function identity(p, team, ready)
	local c = clients[p]
	return {
		name = p.DisplayName or p.Name or tostring(p.UserId),
		user = p.UserId,
		craft = c.craft,
		grade = profiles[p.UserId].grade,
		team = team,
		ready = ready == true,
	}
end
local function info(p)
	local c = clients[p]
	local room = rooms.get(p)
	local list = {}
	local loaded = 0
	if room then
		for i, q in ipairs(room.list) do
			table.insert(
				list,
				identity(
					q,
					if room.mode == "Team" or room.mode == "TeamItem" then (i - 1) % 2 + 1 else nil,
					room.ready[q]
				)
			)
		end
	elseif c.stage == "Loading" then
		local m = matches[c.match]
		for _, e in pairs(m.entries) do
			if e.p and not e.left then
				table.insert(list, identity(e.p, e.team, e.ready))
				if e.ready then
					loaded += 1
				end
			end
		end
	end
	news:FireClient(p, {
		stage = c.stage,
		version = c.version,
		ticket = c.ticket,
		loaded = loaded,
		roster = list,
		capacity = cap,
		roomId = room and room.id,
		revision = room and room.rev,
		code = room and room.private and room.code,
		cards = if c.stage == "Lobby" then rooms.cards() else nil,
		match = c.match,
		craft = c.craft,
		course = c.course,
		mode = c.mode,
		room = room and #room.list or 0,
		host = room and room.list[1] == p,
		profile = (function()
			local src = profiles[p.UserId]
			return {
				credits = src.credits,
				hangar = src.hangar,
				active = src.active,
				seasonClaim = src.seasonClaim,
				owned = src.owned,
				xp = src.xp,
				grade = src.grade,
				level = src.level,
				parts = src.parts,
				skin = src.skin,
			}
		end)(),
		notice = c.notice,
	})
	c.notice = nil
end
local function notice(p, msg)
	clients[p].notice = msg
	info(p)
end
local function refresh()
	for p, c in pairs(clients) do
		if c.stage == "Queue" or c.stage == "Lobby" then
			info(p)
		end
	end
end
local function leave(p, disconnect)
	local c = clients[p]
	if not c then
		return
	end
	rooms.leave(p)
	if c.match then
		local m = matches[c.match]
		if m and m.entries[tostring(p.UserId)] then
			m.entries[tostring(p.UserId)].left = true
		end
	end
	c.stage = "Lobby"
	c.version += 1
	c.ticket = nil
	if not disconnect then
		avatars.set(p, true)
	end
	c.match = nil
	c.mask = 0
	table.clear(c.queue)
end
local function init(p)
	if clients[p] or loading[p] then
		return
	end
	local occupants = 0
	for _ in pairs(clients) do
		occupants += 1
	end
	for _ in pairs(loading) do
		occupants += 1
	end
	if occupants >= cap then
		p:Kick("격납고가 가득 찼습니다.")
		return
	end
	loading[p] = true
	local ok, profile = pcall(store.load, p.UserId)
	loading[p] = nil
	if not table.find(players:GetPlayers(), p) then
		return
	end
	if not ok then
		p:Kick("테스트 프로필을 열 수 없습니다. 잠시 후 다시 시도하세요.")
		return
	end
	profiles[p.UserId] = Series.issue(profile)
	clients[p] = {
		stage = "Lobby",
		version = 1,
		craft = profile.active,
		course = "Loop",
		mode = "Trial",
		mask = 0,
		seq = -1,
		queue = {},
		credit = 48,
		last = os.clock(),
		lastCmd = -1,
	}
	avatars.attach(p)
end
local function start(ps, mode, trackKey)
	local ids = {}
	for _, p in ipairs(ps) do
		table.insert(ids, p.UserId)
	end
	if not fleet.roster(if mode == "Survey" then "Trial" else mode, ids, profiles) then
		notice(ps[1], "개인전 2–8명 · 팀전 4/6/8명 · 랭크는 같은 등급")
		return
	end
	seqId += 1
	local uid = http:GenerateGUID(false)
	local t = circuits[trackKey]
	local m = {
		uid = uid,
		waiting = true,
		ticket = seqId,
		deadline = os.clock() + 120,
		entries = {},
		t = t,
		mode = mode,
		key = trackKey,
		age = 0,
		tick = 0,
		acc = 0,
		record = {},
		ghost = nil,
	}
	matches[uid] = m
	local function entrant(id, p, craft, profile, i, bot)
		local cfg = fleet.tune(base, profile, craft, mode == "Rank")
		cfg.laps = if trackKey == "Run" then 1 else 2
		cfg.timeout = 275
		local sim = session(drivers[trackKey], race, keys, cfg, t)
		sim.survey = mode == "Survey"
		if t.sprint then
			sim.race.mode = "Segment"
		end
		local at = t.sample(0)
		local off = (i - (#ps + 1) / 2) * 9
		sim.car.x -= at.dz * off
		sim.car.z += at.dx * off
		sim.car.y = t.ground(sim.car.x, sim.car.z) + cfg.hover
		local e = {
			id = id,
			p = p,
			craft = craft,
			sim = sim,
			cfg = cfg,
			skin = profile.skin,
			trail = profile.trail,
			bot = bot,
			award = false,
			gate = 0,
		}
		if mode == "Team" or mode == "TeamItem" then
			e.team = (i - 1) % 2 + 1
		end
		m.entries[id] = e
		return e
	end
	for i, p in ipairs(ps) do
		local c = clients[p]
		avatars.set(p, false)
		c.ticket = m.ticket
		c.version += 1
		c.stage = "Loading"
		c.match = uid
		c.mask = 0
		table.clear(c.queue)
		entrant(tostring(p.UserId), p, c.craft, profiles[p.UserId], i, false)
	end
	for _, q in ipairs(ps) do
		info(q)
	end
	if mode == "Practice" then
		entrant("pace", nil, "Iris", fleet.profile(), 2, true)
	end
	if mode == "Trial" then
		m.ghost = bests[routes.revision .. ":" .. tostring(ids[1]) .. trackKey]
	end
end
cmd.OnServerEvent:Connect(function(p, op, v, context)
	init(p)
	local c = clients[p]
	if not c or type(op) ~= "string" then
		return
	end
	local now = os.clock()
	if op == "Ready" then
		local m = c.match and matches[c.match]
		if c.stage == "Loading" and m and m.waiting and v == m.uid and context == m.ticket then
			local e = m.entries[tostring(p.UserId)]
			if not e.ready then
				e.ready = true
				for _, entry in pairs(m.entries) do
					if entry.p and not entry.left then
						info(entry.p)
					end
				end
			end
		end
		return
	end
	if op == "Leave" and (c.stage == "Loading" or c.stage == "Race") and context == c.match then
		leave(p)
		info(p)
		return
	end
	if now - c.lastCmd < 0.08 then
		return
	end
	c.lastCmd = now
	if op == "Hello" then
		info(p)
		return
	end
	if c.stage == "Race" then
		local m = matches[c.match]
		if op == "Item" and context == c.match and (m.mode == "Item" or m.mode == "TeamItem") then
			league.item(m.entries[tostring(p.UserId)], m.entries, m.age)
		end
		return
	end
	if c.stage == "Queue" then
		local state, r = rooms.action(p, op, v)
		if state == "launch" then
			start(r.list, r.mode, r.course)
		elseif state == "left" then
			leave(p)
		elseif not state then
			notice(p, r or "요청을 확인해 주세요.")
			return
		end
		refresh()
		return
	end
	if c.stage ~= "Lobby" or context ~= c.version then
		return
	end
	c.version += 1
	local profile = profiles[p.UserId]
	if op == "Craft" and type(v) == "string" and fleet.craft[v] then
		if fleet.switch(profile, v) then
			c.craft = v
		else
			c.notice = "두 번 완주하면 턴이 열립니다."
		end
	elseif op == "Course" and type(v) == "string" and circuits[v] then
		c.course = v
	elseif
		op == "Mode" and table.find({ "Trial", "Practice", "Survey", "Speed", "Team", "Rank", "Item", "TeamItem" }, v)
	then
		c.mode = v
	elseif op == "Shop" and type(v) == "table" then
		local before, grade = profile.credits, profile.grade
		local ok = fleet.shop(profile, v[1], v[2], math.random())
		c.notice = if v[1] == "Promote"
				and profile.credits < before
				and profile.grade == grade
			then "승급 실패 · 120 CR 소비"
			elseif ok then "처리 완료 · " .. string.format("%+d CR", profile.credits - before)
			else "조건 또는 잔액이 부족합니다."
	elseif table.find({ "Quick", "Private", "Public", "Enter", "Code" }, op) then
		local solo = c.mode == "Trial" or c.mode == "Practice" or c.mode == "Survey"
		if solo and op == "Quick" then
			start({ p }, c.mode, c.course)
			return
		end
		if solo and (op == "Public" or op == "Private") then
			notice(p, "멀티플레이 방식을 선택하세요.")
			return
		end
		local r, why =
			rooms.enter(p, { mode = c.mode, course = c.course, grade = profile.grade, route = routes.revision }, op, v)
		if r then
			c.mode = r.mode
			c.course = r.course
			c.stage = "Queue"
			refresh()
		else
			notice(p, why or "참가할 수 없습니다.")
		end
		return
	end
	info(p)
end)
input.OnServerEvent:Connect(function(p, seq, mask, match)
	local c = clients[p]
	if not c or c.stage ~= "Race" or match ~= c.match or c.credit < 1 or not keys.valid(seq, mask, c.seq) then
		return
	end
	c.credit -= 1
	c.seq = seq
	c.last = os.clock()
	if #c.queue < 12 and (#c.queue == 0 and c.mask or c.queue[#c.queue]) ~= mask then
		table.insert(c.queue, mask)
	end
end)
local function tick(m)
	m.tick += 1
	m.age += base.step
	local alive = 0
	local cars = {}
	for _, e in pairs(m.entries) do
		if not e.left then
			if not e.bot then
				alive += 1
			end
			local c = e.p and clients[e.p]
			local mask = 0
			if e.bot then
				mask = league.pilot(e.sim, m.t)
			elseif c then
				c.credit = math.min(48, c.credit + 45 / 60)
				if os.clock() - c.last > 0.65 then
					table.clear(c.queue)
					c.mask = 0
				end
				if #c.queue > 0 then
					c.mask = table.remove(c.queue, 1)
				end
				mask = c.mask
			end
			local old = e.sim.car.kind
			e.sim.tick(mask)
			local car = e.sim.car
			if (e.slow or 0) > m.age then
				car.vx *= 0.986
				car.vz *= 0.986
			end
			if m.mode == "Team" and car.kind == "Boost" and old ~= "Boost" then
				for _, mate in pairs(m.entries) do
					if mate ~= e and mate.team == e.team and not mate.left then
						mate.sim.car.charge = math.min(1, mate.sim.car.charge + 0.12)
					end
				end
			end
			if (m.mode == "Item" or m.mode == "TeamItem") and e.sim.race.passed > e.gate then
				e.gate = e.sim.race.passed
				e.item = e.item or (if e.gate % 2 == 0 then "Shield" else "Pulse")
			end
			if e.sim.race.phase == "Racing" then
				table.insert(cars, car)
			end
		end
	end
	if alive == 0 then
		return false
	end
	for i = 1, #cars do
		for j = i + 1, #cars do
			league.bump(cars[i], cars[j])
		end
	end
	if m.tick % 3 ~= 0 then
		return true
	end
	local standings = {}
	for id, e in pairs(m.entries) do
		local r = e.sim.race
		table.insert(standings, {
			id = id,
			status = if r.phase == "Finished"
				then "Finished"
				elseif e.left then "DNF"
				elseif r.phase == "Countdown" then "Racing"
				else r.phase,
			time = r.finish,
			progress = e.sim.progress(),
		})
	end
	local order = race.ranking(standings)
	local board = {}
	local final = true
	local poses = {}
	local stamp = workspace:GetServerTimeNow() - m.acc
	local scores = league.teamPoints(order, m.entries)
	for rank, row in ipairs(order) do
		local e = m.entries[row.id]
		local s = e.sim.snapshot(0)
		local name = e.name or (e.p and (e.p.DisplayName or e.p.Name)) or (if e.bot then "페이스 기체" else e.id)
		e.name = name
		table.insert(board, {
			id = e.id,
			name = name,
			rank = rank,
			status = row.status,
			finish = row.time,
			team = e.team,
			bot = e.bot,
			craft = e.craft,
		})
		if row.status ~= "Finished" and row.status ~= "DNF" then
			final = false
		end
		s.name = name
		local car = e.sim.car
		local gx, gz = m.t.geo.grade(s.x, s.z)
		s.pitch = math.atan(gx * math.cos(s.yaw) + gz * math.sin(s.yaw))
		s.roll = car.bank
		s.vx = car.vx
		s.vy = car.vy
		s.vz = car.vz
		s.stamp = stamp
		s.rank = rank
		s.id = row.id
		s.team = e.team
		s.model = e.craft
		s.skin = e.skin
		s.trail = e.trail
		s.item = e.item
		s.thrustActive = car.thrustActive
		s.shield = (e.shield or 0) > m.age
		if not e.left then
			table.insert(poses, s)
		end
		if e.p and not e.left and s.phase == "Finished" and not e.award then
			e.award = true
			local purse = profiles[e.p.UserId].credits
			fleet.award(profiles[e.p.UserId], m.uid, rank)
			e.reward = profiles[e.p.UserId].credits - purse
			if m.mode == "Trial" then
				local key = routes.revision .. ":" .. row.id .. m.key
				if not bests[key] or s.finish < bests[key].time then
					bests[key] = { time = s.finish, poses = m.record }
				end
			end
		end
	end
	if m.mode == "Trial" and poses[1] and poses[1].phase == "Racing" and m.tick % 6 == 0 then
		local s = poses[1]
		table.insert(m.record, { s.x, s.y, s.z, s.yaw })
	end
	if final and m.mode ~= "Survey" then
		m.returnAt = m.returnAt or m.age + 18
		if m.age >= m.returnAt then
			for _, e in pairs(m.entries) do
				if e.p and not e.left and clients[e.p] and clients[e.p].match == m.uid then
					leave(e.p)
					notice(e.p, "경기가 종료되어 공용 로비로 복귀했습니다.")
				end
			end
			return false
		end
	end
	local ghost = m.ghost and m.ghost.poses[math.floor(math.max(0, m.age - base.countdown) * 10) + 1]
	for _, e in pairs(m.entries) do
		if e.p and not e.left then
			local car = table.clone(e.sim.car)
			car.path = nil
			frames:FireClient(e.p, {
				match = m.uid,
				id = e.id,
				mode = m.mode,
				course = m.key,
				poses = poses,
				body = car,
				ghost = ghost,
				scores = scores,
				board = board,
				final = final,
				returnIn = if m.returnAt then math.ceil(m.returnAt - m.age) else nil,
				reward = e.reward or 0,
				best = if m.mode == "Trial" and bests[routes.revision .. ":" .. e.id .. m.key]
					then bests[routes.revision .. ":" .. e.id .. m.key].time
					else nil,
				credits = profiles[e.p.UserId].credits,
				ack = clients[e.p].seq,
				cfg = e.cfg,
			})
		end
	end
	return true
end
players.PlayerAdded:Connect(init)
for _, p in ipairs(players:GetPlayers()) do
	init(p)
end
players.PlayerRemoving:Connect(function(p)
	avatars.remove(p)
	leave(p, true)
	if profiles[p.UserId] then
		if save(p.UserId) and adapter then
			local ok, err = pcall(adapter.release, p.UserId)
			if not ok then
				warn(err)
			end
		end
		profiles[p.UserId] = nil
	end
	clients[p] = nil
	refresh()
end)
run.Heartbeat:Connect(function(dt)
	for id, m in pairs(matches) do
		if m.waiting then
			local ready, aborted = true, false
			for _, e in pairs(m.entries) do
				if not e.bot then
					if e.left then
						aborted = true
					elseif not e.ready then
						ready = false
					end
				end
			end
			if aborted or os.clock() >= m.deadline then
				for _, e in pairs(m.entries) do
					if e.p and not e.left and clients[e.p] and clients[e.p].match == id then
						leave(e.p)
						notice(
							e.p,
							"출격 취소 · 대원 이탈 또는 로딩 제한시간. 다시 출격할 수 있습니다."
						)
					end
				end
				matches[id] = nil
				continue
			end
			if not ready then
				continue
			end
			m.waiting = false
			m.acc = 0
			for _, e in pairs(m.entries) do
				if e.p then
					clients[e.p].stage = "Race"
					info(e.p)
				end
			end
		end
		m.acc += math.min(dt, 0.2)
		while m.acc >= base.step do
			m.acc -= base.step
			if not tick(m) then
				matches[id] = nil
				break
			end
		end
	end
end)
if adapter then
	task.spawn(function()
		while true do
			task.wait(35)
			for id in pairs(profiles) do
				save(id)
			end
		end
	end)
	game:BindToClose(function()
		for id in pairs(profiles) do
			if save(id) then
				pcall(adapter.release, id)
			end
		end
	end)
end
net.Parent = rs
print("[GR] FLIGHT DECK READY | Studio candidate | profile adapter active")
