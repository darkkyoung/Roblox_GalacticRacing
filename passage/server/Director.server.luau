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
local profiles, clients, rooms, matches, bests = {}, {}, {}, {}, {}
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
local function info(p)
	local c = clients[p]
	local room = c.room and rooms[c.room]
	news:FireClient(p, {
		stage = c.stage,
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
local function removeRoom(p)
	local c = clients[p]
	local r = rooms[c.room]
	if r then
		local k = table.find(r.list, p)
		if k then
			table.remove(r.list, k)
		end
		if #r.list == 0 then
			rooms[c.room] = nil
		else
			for _, v in ipairs(r.list) do
				info(v)
			end
		end
	end
	c.room = nil
end
local function leave(p)
	local c = clients[p]
	if not c then
		return
	end
	removeRoom(p)
	if c.match then
		local m = matches[c.match]
		if m and m.entries[tostring(p.UserId)] then
			m.entries[tostring(p.UserId)].left = true
		end
	end
	c.stage = "Lobby"
	c.match = nil
	c.mask = 0
	table.clear(c.queue)
end
local function init(p)
	if clients[p] or loading[p] then
		return
	end
	loading[p] = true
	local ok, profile = pcall(store.load, p.UserId)
	loading[p] = nil
	if not ok then
		p:Kick("테스트 프로필을 열 수 없습니다. 잠시 후 다시 시도하세요.")
		return
	end
	profiles[p.UserId] = Series.issue(profile)
	clients[p] = {
		stage = "Lobby",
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
		c.room = nil
		c.stage = "Loading"
		c.match = uid
		c.mask = 0
		table.clear(c.queue)
		entrant(tostring(p.UserId), p, c.craft, profiles[p.UserId], i, false)
		info(p)
	end
	if mode == "Practice" then
		entrant("pace", nil, "Iris", fleet.profile(), 2, true)
	end
	if mode == "Trial" then
		m.ghost = bests[routes.revision .. ":" .. tostring(ids[1]) .. trackKey]
	end
end
cmd.OnServerEvent:Connect(function(p, op, v)
	init(p)
	local c = clients[p]
	if not c then
		return
	end
	local now = os.clock()
	if op == "Ready" and c.stage == "Loading" and v == c.match then
		local m = matches[c.match]
		if m and m.waiting then
			m.entries[tostring(p.UserId)].ready = true
		end
		return
	end
	if type(op) ~= "string" or (op ~= "Leave" and now - c.lastCmd < 0.10) then
		return
	end
	c.lastCmd = now
	if op == "Hello" then
		info(p)
		return
	end
	if op == "Leave" then
		if c.stage == "Lobby" then
			return
		end
		leave(p)
		info(p)
		return
	end
	if op == "Item" and c.match then
		local m = matches[c.match]
		if m and (m.mode == "Item" or m.mode == "TeamItem") then
			league.item(m.entries[tostring(p.UserId)], m.entries, m.age)
		end
		return
	end
	if c.stage == "Queue" and op == "Start" then
		local r = rooms[c.room]
		if r and r.list[1] == p then
			local ids = {}
			for _, q in ipairs(r.list) do
				table.insert(ids, q.UserId)
			end
			if fleet.roster(c.mode, ids, profiles) then
				rooms[c.room] = nil
				start(r.list, c.mode, c.course)
			else
				notice(p, "시작 인원 부족 · 팀전은 양팀 동수")
			end
		end
		return
	end
	if c.stage ~= "Lobby" then
		return
	end
	if op == "Craft" and type(v) == "string" and fleet.craft[v] then
		if fleet.switch(profiles[p.UserId], v) then
			c.craft = v
		else
			c.notice = "두 번 완주하여 턴 해금"
		end
	elseif op == "Course" and type(v) == "string" and circuits[v] then
		c.course = v
	elseif
		op == "Mode" and table.find({ "Trial", "Practice", "Speed", "Item", "Team", "TeamItem", "Rank", "Survey" }, v)
	then
		c.mode = v
	elseif op == "Shop" and type(v) == "table" then
		fleet.shop(profiles[p.UserId], v[1], v[2], math.random())
	elseif op == "Join" then
		if c.mode == "Trial" or c.mode == "Practice" or c.mode == "Survey" then
			start({ p }, c.mode, c.course)
			return
		end
		local k = routes.revision
			.. ":"
			.. c.mode
			.. ":"
			.. c.course
			.. (if c.mode == "Rank" then ":" .. profiles[p.UserId].grade else "")
		local r = rooms[k] or { list = {} }
		rooms[k] = r
		if #r.list >= 8 then
			return
		end
		table.insert(r.list, p)
		c.room = k
		c.stage = "Queue"
		if #r.list == 8 then
			rooms[k] = nil
			start(r.list, c.mode, c.course)
		else
			for _, q in ipairs(r.list) do
				info(q)
			end
		end
		return
	else
		return
	end
	info(p)
end)
input.OnServerEvent:Connect(function(p, seq, mask)
	local c = clients[p]
	if not c or c.stage ~= "Race" or c.credit < 1 or not keys.valid(seq, mask, c.seq) then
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
	local order = league.order(m.entries, m.t, race)
	local poses = {}
	local stamp = workspace:GetServerTimeNow() - m.acc
	local scores = league.teamPoints(order, m.entries)
	for rank, row in ipairs(order) do
		local e = m.entries[row.id]
		local s = e.sim.snapshot(0)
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
			fleet.award(profiles[e.p.UserId], m.uid, rank)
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
	leave(p)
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
print("[GR] MERIDIAN READY | Studio candidate | profile adapter active")
