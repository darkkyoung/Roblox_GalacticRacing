-- One owner per match, at most one yielding builder. Release immediately; stale completions may only destroy.
local L = {}
function L.new(io)
	local token, serial, worker = nil, 0, false
	local function retire()
		if token then
			local old = token
			token = nil
			old.alive = false
			old.scene = nil
			old.root:Destroy()
			for _, release in pairs(old.resources) do
				release()
			end
			io.retired(old)
		end
	end
	local function pump()
		if worker then
			return
		end
		worker = true
		io.spawn(function()
			while token do
				local job = token
				local ok, err = pcall(function()
					local scene = io.build(job)
					if not job.alive then
						return
					end
					job.scene = scene
					job.root.Parent = io.workspace
					io.publish(job, scene)
					if job.alive then
						scene.stream(job)
					end
				end)
				if token == job then
					retire()
					if not ok then
						io.failed(job, tostring(err))
					end
				end
			end
			worker = false
		end)
	end
	return {
		open = function(key, match)
			if token and token.key == key and token.match == match then
				return
			end
			retire()
			serial += 1
			token = {
				alive = true,
				resources = {},
				key = key,
				match = match,
				n = serial,
				root = io.root(),
				status = "준비",
			}
			pump()
		end,
		close = retire,
		current = function()
			return token
		end,
		busy = function()
			return worker
		end,
	}
end
return L
