-- Three venues, six homologated hulls. Never select a course from client coordinates.
local S = {}
S.keys = { "Loop", "Metro", "Fjord", "Run" }
S.venues = {
	Loop = { title = "적동 자오선", code = "CU / 01", sector = "염전 · 집광 시설", theme = "Copper" },
	Run = { title = "자오선 스프린트", code = "CU / 01S", sector = "염전 · 편도 7구간", theme = "Copper" },
	Metro = {
		title = "청람 환승구",
		code = "CY / 02",
		sector = "미래 도시 · 고가 환승선",
		theme = "Metro",
		forks = { [3] = true, [7] = true },
		points = {
			{ -1780, -980 },
			{ -540, -1410 },
			{ 1250, -1410 },
			{ 2030, -860 },
			{ 1630, -40 },
			{ 2110, 910 },
			{ 780, 1350 },
			{ -640, 940 },
			{ -1880, 1250 },
			{ -2130, 130 },
		},
		names = {
			"남항 출발",
			"전력 회랑",
			"교차 항로",
			"수직 정원",
			"부두 선회",
			"천문교",
			"도심 지름길",
			"서부 광장",
			"배전탑",
			"터미널",
		},
	},
	Fjord = {
		title = "유리빙하 협만",
		code = "GL / 03",
		sector = "설원 · 관측 기지",
		theme = "Fjord",
		forks = { [2] = true, [5] = true },
		points = {
			{ -1570, -1070 },
			{ -220, -1440 },
			{ 1270, -1010 },
			{ 2120, -180 },
			{ 1610, 760 },
			{ 640, 1430 },
			{ -340, 1110 },
			{ -1160, 1410 },
			{ -2120, 590 },
			{ -1830, -180 },
		},
		names = {
			"백야 활주로",
			"빙하 분기",
			"푸른 능선",
			"유빙 호수",
			"빙문 협로",
			"전파 관측소",
			"횡단 설원",
			"동결 대지",
			"빙벽 만곡",
			"기지 귀환",
		},
	},
}
local function surface(theme, x, z)
	if theme == "Metro" then
		return 29 + 8 * math.sin(x / 560) + 9 * math.cos(z / 610) + 4 * math.sin((x - z) / 350)
	end
	return 46 + 25 * math.sin((x + z) / 670) + 19 * math.cos((z - 2 * x) / 820) + 9 * math.sin(z / 290)
end
local function grade(theme, x, z)
	if theme == "Metro" then
		local b = 4 / 350 * math.cos((x - z) / 350)
		return 8 / 560 * math.cos(x / 560) + b, -9 / 610 * math.sin(z / 610) - b
	end
	local a = 25 / 670 * math.cos((x + z) / 670)
	local b = 19 / 820 * math.sin((z - 2 * x) / 820)
	return a + 2 * b, a - b + 9 / 290 * math.cos(z / 290)
end
function S.track(core, legacy, gates, key)
	local def = assert(S.venues[key])
	local geo = table.clone(core)
	if def.points then
		geo.surface = function(x, z)
			return surface(def.theme, x, z)
		end
		geo.grade = function(x, z)
			return grade(def.theme, x, z)
		end
	end
	local t = gates.prepare(core.build(legacy, key == "Run", def, geo))
	t.geo = geo
	t.venue = def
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
		return old.tune(base, p, S.hulls[id][1], rank)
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
