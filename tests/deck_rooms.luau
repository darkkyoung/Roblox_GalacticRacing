local n = 0
local R = require("../deck/server/Rooms").new(function()
	n += 1
	return tostring(n)
end, function(_, p)
	return #p >= 2
end)
local function cfg(g, version)
	return { mode = "Rank", course = "Loop", grade = g, route = version or "passage-1" }
end
local r = assert(R.enter(1, cfg(2), "Public"))
assert(not R.enter(1, cfg(2), "Quick"))
assert(not R.enter(2, cfg(1), "Enter", { id = r.id, rev = r.rev }))
assert(not R.enter(2, cfg(2, "prior"), "Enter", { id = r.id, rev = r.rev }))
local other = assert(R.enter(9, cfg(1), "Quick"))
assert(other ~= r)
R.leave(9)
for i = 2, 8 do
	assert(R.enter(i, cfg(2), "Enter", { id = r.id, rev = r.rev }) == r)
end
assert(not R.enter(9, cfg(2), "Enter", { id = r.id, rev = r.rev }))
local alt = R.enter(9, cfg(2), "Quick")
assert(alt ~= r)
assert(not R.action(9, "Start", { id = r.id, rev = r.rev }))
assert(not R.action(1, "Start", { id = r.id, rev = r.rev }))
for i = 1, 8 do
	local state = R.action(i, "Check", { id = r.id, rev = r.rev, value = true })
	assert(state == (if i == 8 then "launch" else "changed"))
end
assert(#R.cards() == 1)
assert(not R.action(1, "Start", { id = r.id, rev = r.rev }))
print(
	"PASS full room rollover, join exclusivity, grade and route revision isolation, private authority, consent and exactly one launch"
)
