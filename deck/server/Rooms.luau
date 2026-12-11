-- A room is an ephemeral consent roster, not a match. No client-supplied names or teams.
local Rooms = {}
function Rooms.new(guid, eligible)
	local byId, member, codes = {}, {}, {}
	local R = {}
	local function same(r, s)
		return r.mode == s.mode
			and r.course == s.course
			and r.route == s.route
			and (r.mode ~= "Rank" or r.grade == s.grade)
	end
	function R.get(p)
		return member[p]
	end
	function R.take(r)
		byId[r.id] = nil
		codes[r.code] = nil
		for _, p in ipairs(r.list) do
			member[p] = nil
		end
	end
	function R.leave(p)
		local r = member[p]
		if not r then
			return
		end
		table.remove(r.list, table.find(r.list, p))
		r.ready[p] = nil
		member[p] = nil
		r.rev += 1
		if #r.list == 0 then
			R.take(r)
		end
	end
	function R.cards()
		local a = {}
		for _, r in pairs(byId) do
			if not r.private then
				table.insert(
					a,
					{ id = r.id, rev = r.rev, mode = r.mode, course = r.course, grade = r.grade, size = #r.list }
				)
			end
		end
		table.sort(a, function(x, y)
			return x.id < y.id
		end)
		return a
	end
	local function add(p, r, s)
		if member[p] or #r.list >= 8 or not same(r, s) then
			return nil, "정원 또는 참가 조건이 맞지 않습니다."
		end
		table.insert(r.list, p)
		member[p] = r
		r.ready[p] = false
		r.rev += 1
		return r
	end
	function R.enter(p, s, how, v: any)
		if member[p] then
			return nil, "이미 대기 중입니다."
		end
		local r
		if how == "Enter" then
			if type(v) ~= "table" then
				return nil
			end
			r = byId[v.id]
			if not r or r.private or r.rev ~= v.rev then
				return nil, "방 목록이 변경되었습니다."
			end
		elseif how == "Code" then
			if type(v) ~= "string" or #v > 10 then
				return nil
			end
			r = codes[string.upper(v)]
			if not r then
				return nil, "유효한 방 코드가 아닙니다."
			end
		elseif how == "Quick" then
			for _, q in ipairs(R.cards()) do
				local a = byId[q.id]
				if #a.list < 8 and same(a, s) then
					r = a
					break
				end
			end
		elseif how ~= "Public" and how ~= "Private" then
			return nil
		end
		if not r then
			local id = guid()
			local code = string.upper(string.sub(string.gsub(id, "%-", ""), 1, 8))
			while codes[code] do
				code = string.upper(string.sub(string.gsub(guid(), "%-", ""), 1, 8))
			end
			r = {
				id = id,
				code = code,
				rev = 0,
				mode = s.mode,
				course = s.course,
				grade = s.grade,
				route = s.route,
				private = how == "Private",
				list = {},
				ready = {},
			}
			byId[id] = r
			codes[code] = r
		end
		-- Browsing a specific room selects its course/mode. Ranked grade never follows the host.
		if how == "Enter" or how == "Code" then
			s = { mode = r.mode, course = r.course, route = s.route, grade = s.grade }
		end
		return add(p, r, s)
	end
	function R.action(p, op, v)
		local r = member[p]
		if not r or type(v) ~= "table" or v.id ~= r.id or v.rev ~= r.rev then
			return nil, "방 상태가 바뀌었습니다."
		end
		if op == "Leave" then
			R.leave(p)
			return "left"
		end
		if op == "Check" and type(v.value) == "boolean" then
			if r.ready[p] ~= v.value then
				r.ready[p] = v.value
				r.rev += 1
			end
			if #r.list ~= 8 then
				return "changed"
			end
		elseif op ~= "Start" or r.list[1] ~= p then
			return nil, "방장만 출발할 수 있습니다."
		end
		for _, q in ipairs(r.list) do
			if not r.ready[q] then
				return if op == "Check" then "changed" else nil, "모두 준비해야 합니다."
			end
		end
		if not eligible(r.mode, r.list) then
			return nil, "개인 2–8명 · 팀 4/6/8명 · 랭크 동일 등급"
		end
		R.take(r)
		return "launch", r
	end
	return R
end
return Rooms
