local lease = require("../passage/client/SceneLease")
local visible, roots, workers, fail, published = 0, 0, 0, 0, {}
local thread, owner = nil, { intact = true }
local io = { workspace = {} }
function io.spawn(f)
	workers += 1
	assert(workers == 1)
	thread = coroutine.create(function()
		f()
		workers -= 1
	end)
end
function io.root()
	roots += 1
	assert(roots == 1)
	return {
		Destroy = function(s)
			assert(not s.dead)
			s.dead = true
			roots -= 1
			if s.Parent then
				visible -= 1
				s.Parent = nil
			end
		end,
	}
end
function io.build(job)
	coroutine.yield()
	if not job.alive then
		error("stale")
	end
	if job.key == "bad" then
		error("failed")
	end
	return {
		stream = function()
			while job.alive do
				coroutine.yield()
			end
		end,
	}
end
function io.publish(job)
	visible += 1
	assert(visible == 1)
	table.insert(published, job.key .. job.match)
end
function io.failed()
	fail += 1
end
function io.retired(j)
	assert(j.root.dead and not j.alive and visible == 0)
end
local function tick()
	local ok, err = coroutine.resume(thread)
	assert(ok, tostring(err))
end
local l = lease.new(io)
assert(roots == 0 and workers == 0)
l.open("Loop", "a")
tick()
l.open("Metro", "b")
l.open("Fjord", "c")
l.open("Loop", "d")
tick()
tick()
assert(#published == 1 and published[1] == "Loopd")
l.open("Loop", "d")
assert(visible == 1)
l.open("Run", "e")
assert(visible == 0)
tick()
tick()
assert(published[2] == "Rune")
l.close()
l.close()
tick()
assert(workers == 0 and roots == 0)
l.open("bad", "f")
tick()
tick()
assert(fail == 1 and workers == 0 and roots == 0)
for _, k in ipairs({ "Metro", "Fjord", "Loop" }) do
	l.open(k, "g")
	tick()
	tick()
	l.close()
	tick()
end
assert(owner.intact and visible == 0 and workers == 0 and roots == 0)
print(
	"PASS coalesced selection, same-theme retry, failure, streaming close, isolated owner; peak live scene/worker=1, garage=0"
)
