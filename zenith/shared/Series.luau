-- Zenith. Knots describe gate x, z and outgoing tangent in degrees.
-- A shared tangent on both sides of each gate allows a lane change without a yaw step.
local S = {}
S.keys = { "Loop", "Metro", "Fjord" }
S.venues = {
	Loop = {
		title = "적동 자오선",
		code = "CU / 01",
		sector = "염전 · 집광 시설",
		theme = "Copper",
		difficulty = "쉬움",
		level = 1,
		forks = { [3] = true, [9] = true },
		dives = { [6] = true },
		points = {
			{ -1750, -2740, 0 },
			{ 250, -3040, 0 },
			{ 2250, -2740, 0 },
			{ 4200, -790, 90 },
			{ 3850, 590, 120 },
			{ 2370, 2140, 180 },
			{ -180, 2140, 180 },
			{ -1600, 2730, 168 },
			{ -2550, 2760, 180 },
			{ -4520, 790, 270 },
			{ -4210, -950, 294 },
			{ -3090, -2360, 335 },
		},
		names = {
			"발사 평원",
			"동부 집광대",
			"유리바람 갈림길",
			"주홍 협곡",
			"황혼 교량",
			"낙조 강하",
			"소금 호수",
			"태양 제련소",
			"침식문 갈림길",
			"석양 터널",
			"거울 절벽",
			"귀환 분지",
		},
	},
	Metro = {
		title = "청람 환승구",
		code = "CY / 02",
		sector = "미래 도시 · 고가 환승선",
		theme = "Metro",
		difficulty = "보통",
		level = 2,
		forks = { [3] = true, [10] = true },
		dives = { [8] = true },
		points = {
			{ -2440, -2950, 0 },
			{ -650, -2800, 14 },
			{ 1420, -2380, -9 },
			{ 3770, -30, 99 },
			{ 3230, 950, 146 },
			{ 3200, 1970, 38 },
			{ 3100, 2960, 155 },
			{ 1960, 3120, 180 },
			{ -550, 3120, 180 },
			{ -2540, 2400, 174 },
			{ -4440, 500, 276 },
			{ -3880, -370, -34 },
			{ -2770, -1150, -71 },
			{ -3200, -2200, -93 },
		},
		names = {
			"남항 출발",
			"전력 교량",
			"고속 환승선",
			"광섬유 터널",
			"수직 정원",
			"부두 선회",
			"천문교",
			"하층 승강장",
			"서부 광장",
			"지하철 분기",
			"배전 터널",
			"궤도 정비소",
			"건물 사이",
			"중앙 터미널",
		},
	},
	Fjord = {
		title = "유리빙하 협만",
		code = "GL / 03",
		sector = "설원 · 관측 기지",
		theme = "Fjord",
		difficulty = "어려움",
		level = 3,
		forks = { [5] = true, [12] = true },
		dives = { [3] = true, [10] = true },
		points = {
			{ -2160, -2820, 0 },
			{ -960, -2560, 0 },
			{ -100, -2800, 0 },
			{ 2150, -2800, 0 },
			{ 2870, -2150, 30 },
			{ 2870, 150, 150 },
			{ 2640, 1190, 30 },
			{ 3800, 1540, 48 },
			{ 3520, 2660, 164 },
			{ 1680, 2620, 180 },
			{ -620, 2620, 180 },
			{ -2140, 3050, 165 },
			{ -4060, 1130, 285 },
			{ -3070, 340, -19 },
			{ -3040, -680, -145 },
			{ -3670, -2030, -70 },
		},
		names = {
			"백야 활주로",
			"결빙 협곡",
			"푸른 능선",
			"유빙 교량",
			"빙문 분기",
			"관측소 터널",
			"균열 협곡",
			"해류 만곡",
			"수정 호수",
			"대빙벽 낙차",
			"서리 교량",
			"동결 해협",
			"면도날 협곡",
			"굴절광 터널",
			"빙벽 만곡",
			"기지 귀환",
		},
	},
}
-- Twice differentiable at both ends; falling away from the craft only at the lip.
local function ease(t)
	t = math.clamp(t, 0, 1)
	return t ^ 3 * (10 + t * (-15 + 6 * t))
end
local function terrain(core, def)
	local drops = {}
	for i, p in ipairs(def.points) do
		if def.dives[i] then
			local q = def.points[i + 1]
			local x, z = q[1] - p[1], q[2] - p[2]
			local length = math.sqrt(x * x + z * z)
			local drop = if def.theme == "Copper" then 72 elseif def.theme == "Metro" or i == 3 then 96 else 124
			drops[i] = {
				x = p[1] + x * 0.31,
				z = p[2] + z * 0.31,
				dx = x / length,
				dz = z / length,
				span = if drop == 124 then 186 else 172,
				drop = drop,
			}
		end
	end
	local function surface(x, z)
		local h = if def.theme == "Metro"
			then 44 + 10 * math.sin(x / 610) + 13 * math.cos(z / 680) + 3 * math.sin((x - z) / 470)
			elseif def.theme == "Fjord" then 82
				+ 39 * math.sin((x + z) / 850)
				+ 23 * math.cos((z - 2 * x) / 970)
				+ 10 * math.sin(z / 530)
			else core.surface(x, z)
		for _, d in pairs(drops) do
			local rx, rz = x - d.x, z - d.z
			local u = rx * d.dx + rz * d.dz
			if u > -1220 and u < d.span then
				local v = math.abs(rz * d.dx - rx * d.dz)
				local ascent = ease((u + 1220) / 1120)
				h += d.drop * ascent * (1 - ease(u / d.span)) * (1 - ease((v - 230) / 655))
			end
		end
		return h
	end
	local geo = table.clone(core)
	geo.surface = surface
	geo.grade = function(x, z)
		return (surface(x + 0.25, z) - surface(x - 0.25, z)) * 2, (surface(x, z + 0.25) - surface(x, z - 0.25)) * 2
	end
	return geo, drops
end
function S.track(core, legacy, gates, key)
	local def = assert(S.venues[key])
	local geo, drops = terrain(core, def)
	local t = gates.prepare(core.build(legacy, false, def, geo, drops))
	t.geo = geo
	t.venue = def
	t.dives = drops
	return t
end
S.hulls = {
	Sable = { "Sable", "바스티온", "STABILITY" },
	Iris = { "Iris", "니들", "IMPULSE" },
	Tern = { "Tern", "베일", "BANK" },
	Manta = { "Tern", "만타", "BANK" },
	Vector = { "Iris", "벡터", "IMPULSE" },
	Anvil = { "Sable", "앤빌", "STABILITY" },
}
function S.issue(p)
	for _, id in ipairs({ "Manta", "Vector", "Anvil" }) do
		p.owned[id] = true
	end
	return p
end
function S.fleet(old)
	local f = table.clone(old)
	f.craft = table.clone(f.craft)
	f.ids = table.clone(old.ids)
	for _, id in ipairs({ "Manta", "Vector", "Anvil" }) do
		local h = S.hulls[id]
		local c = table.clone(old.craft[h[1]])
		c.title = h[2] .. " · " .. h[3]
		f.craft[id] = c
		table.insert(f.ids, id)
	end
	function f.profile()
		return S.issue(old.profile())
	end
	function f.tune(base, p, id, rank)
		local c = old.tune(base, p, S.hulls[id][1], rank)
		-- Homologated teams share an ability. Hulls trade acceleration, stability and pulse recovery.
		if id == "Anvil" then
			c.grip *= 1.15
			c.acceleration *= 0.93
			c.response *= 0.94
			c.top *= 1.008
		elseif id == "Vector" then
			c.acceleration *= 1.11
			c.grip *= 0.93
			c.chargeRate *= 0.94
			c.top *= 1.007
		elseif id == "Manta" then
			c.chargeRate *= 1.17
			c.top *= 0.981
			c.grip *= 0.91
			c.response *= 1.08
		end
		c.laps = 1
		return c
	end
	function f.switch(p, id)
		if not p.owned[id] or not f.craft[id] then
			return false
		end
		if old.craft[id] then
			return old.switch(p, id)
		end
		if p.active ~= id then
			p.hangar[p.active] = { level = p.level, grade = p.grade, parts = table.clone(p.parts), skin = p.skin }
			local h = p.hangar[id] or { level = 1, grade = 1, parts = { 0, 0, 0, 0, 0, 0 }, skin = 1 }
			p.active = id
			p.level = h.level
			p.grade = h.grade
			p.parts = table.clone(h.parts)
			p.skin = h.skin
		end
		return true
	end
	return f
end
return S
