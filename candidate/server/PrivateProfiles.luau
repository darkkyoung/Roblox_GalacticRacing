-- Opt-in for an owner's separate private QA place only; candidate contains no allowlisted PlaceId.
-- Lease identity and version fence stale concurrent writers. A failed call never certifies a save.
local M = {}
function M.new(ds, clock, token, waitFn)
	local prefix = "pilot:"
	local api = {}
	local function update(id, fn)
		local err = ""
		for n = 1, 3 do
			local ok, result = pcall(function()
				return ds:UpdateAsync(prefix .. id, fn)
			end)
			if ok then
				return result
			end
			err = tostring(result)
			if n < 3 then
				waitFn(n * 0.3)
			end
		end
		error("private QA store unavailable: " .. err)
	end
	function api.get(id)
		local now = clock()
		local row = update(id, function(v)
			if v and (v.version ~= 1 or (v.owner ~= token and (v.expires or 0) > now)) then
				return nil
			end
			return { version = 1, owner = token, expires = now + 120, profile = v and v.profile }
		end)
		assert(row and row.owner == token, "private QA profile busy or unsupported")
		return row.profile
	end
	function api.put(id, p)
		local row = update(id, function(v)
			if not v or v.owner ~= token then
				return nil
			end
			return { version = 1, owner = token, expires = clock() + 120, profile = p }
		end)
		assert(row and row.owner == token, "private QA lease lost")
	end
	function api.release(id)
		update(id, function(v)
			if not v or v.owner ~= token then
				return nil
			end
			return { version = 1, expires = 0, profile = v.profile }
		end)
	end
	return api
end
return M
