-- Studio-only development adapter. Copies across the storage boundary; no live DataStore writes.
local S = {}
local function copy(v)
	if type(v) ~= "table" then
		return v
	end
	local r = {}
	for k, x in pairs(v) do
		r[k] = copy(x)
	end
	return r
end
function S.new(F, adapter)
	local memory = {}
	adapter = adapter
		or {
			get = function(id)
				return memory[id]
			end,
			put = function(id, v)
				memory[id] = v
			end,
		}
	local api = {}
	function api.load(id)
		local raw = adapter.get(id)
		if not raw then
			return F.profile()
		end
		if raw.version ~= 0 and raw.version ~= 1 then
			error("Unsupported profile schema")
		end
		local p = F.profile()
		for k in pairs(p) do
			if raw[k] ~= nil then
				p[k] = copy(raw[k])
			end
		end
		p.version = 1
		return p
	end
	function api.save(id, p)
		assert(p.version == 1, "invalid write")
		adapter.put(id, copy(p))
	end
	return api
end
return S
