-- Public catalog. Only the server calls transact() on authoritative profiles.
local M = {}
M.names = {
	Sable = "밸런스형",
	Iris = "고속형",
	Tern = "선회형",
	Manta = "민첩형",
	Vector = "최고속형",
	Anvil = "안정형",
}
M.tabs = { "기체", "외형", "연출" }
M.books = {
	{
		{ "Iris", 4000, "고속형" },
		{ "Tern", 6500, "선회형" },
		{ "Manta", 9000, "민첩형" },
		{ "Vector", 9000, "최고속형" },
		{ "Anvil", 6500, "안정형" },
		{ "Sable", 0, "밸런스형" },
	},
	{
		{ "Glacier", 1600, "빙하 도장", { 95, 207, 245 }, { 242, 252, 255 } },
		{ "Ember", 1600, "용암 도장", { 184, 49, 34 }, { 255, 178, 41 } },
		{ "Orbit", 1800, "궤도 도장", { 70, 59, 141 }, { 247, 117, 221 } },
		{ "Factory", 0, "기본 도장" },
	},
	{
		{ "Aurora", 1200, "오로라 잔광", { 68, 255, 173 } },
		{ "Solar", 1200, "태양 잔광", { 255, 115, 43 } },
		{ "Nova", 1400, "성운 잔광", { 197, 104, 255 } },
		{ "Plasma", 0, "기본 잔광" },
	},
}
M.index = {}
M.keys = { "craft", "skin", "trail" }
M.cost = { 800, 1400, 2200 }
for i, book in ipairs(M.books) do
	for _, item in ipairs(book) do
		M.index[item[1]] = { tab = i, item = item }
	end
end
function M.new()
	return {
		cr = 12500,
		craft = "Sable",
		skin = "Factory",
		trail = "Plasma",
		owned = { Sable = true, Factory = true, Plasma = true },
		levels = {},
		best = 0,
	}
end
function M.restore(data)
	local p = M.new()
	if type(data) ~= "table" then
		return p
	end
	if type(data.cr) == "number" then
		p.cr = math.clamp(math.floor(data.cr), 0, 999999999)
	end
	if type(data.best) == "number" and data.best > 0 and data.best <= 301 then
		p.best = data.best
	end
	for id, v in pairs(M.index) do
		if type(data.owned) == "table" and data.owned[id] == true then
			p.owned[id] = true
		end
		if p.owned[id] and v.tab == 1 and type(data.levels) == "table" and type(data.levels[id]) == "number" then
			p.levels[id] = math.clamp(math.floor(data.levels[id]), 0, 3)
		end
	end
	for i, key in ipairs(M.keys) do
		local id = data[key]
		if M.index[id] and M.index[id].tab == i and p.owned[id] then
			p[key] = id
		end
	end
	return p
end
function M.transact(p, op, id, rank)
	if type(id) ~= "string" or not M.index[id] then
		return false, "등록되지 않은 상품"
	end
	local record = M.index[id]
	if op == "Buy" then
		if p.owned[id] then
			return false, "이미 보유 중입니다"
		end
		if p.cr < record.item[2] then
			return false, "크레딧이 부족합니다"
		end
		p.cr -= record.item[2]
		p.owned[id] = true
		return true, "구매 완료"
	elseif not p.owned[id] then
		return false, "먼저 구매하세요"
	elseif op == "Equip" then
		p[M.keys[record.tab]] = id
		return true, "장착 완료"
	elseif op == "Upgrade" and record.tab == 1 then
		local level = p.levels[id] or 0
		local cost = M.cost[level + 1]
		if rank ~= level or not cost then
			return false, "강화 단계를 확인하세요"
		end
		if p.cr < cost then
			return false, "크레딧이 부족합니다"
		end
		p.cr -= cost
		p.levels[id] = level + 1
		return true, "드리프트 회수율 강화 완료"
	end
	return false, "잘못된 요청"
end
function M.settle(p, serial, id, list, ledger)
	if serial <= (ledger[id] or 0) then
		return 0, false
	end
	for place, row in ipairs(list) do
		if row.id == id then
			ledger[id] = serial
			if not row.finish then
				return 0, false
			end
			local reward = 1000 + math.max(0, #list - place) * 100
			local record = p.best == 0 or row.finish < p.best
			p.cr += reward
			if record then
				p.best = row.finish
			end
			return reward, record
		end
	end
	return 0, false
end
return M
