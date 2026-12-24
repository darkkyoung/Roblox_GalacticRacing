local M = require("../v021/shared/Market")
local C = require("../v021/shared/Circuit")
local P = require("../v021/shared/Pilot")(require("../src/shared/Tune"), require("../overdrive/shared/Contact"))
local heat = require("../v021/server/Heat")(
	C,
	P,
	function() end,
	require("../overdrive/shared/Ignition"),
	require("../overdrive/server/Wake")
)
local p = M.new()
assert(p.cr == 12500 and p.craft == "Sable" and p.owned.Sable)
assert(not M.transact(p, "Equip", "Iris"))
assert(not M.transact(p, "Upgrade", "Iris", 0))
assert(not M.transact(p, "Buy", {}))
assert(not M.transact(p, "Grant", "Iris"))
for _, id in ipairs({ "Iris", "Ember", "Aurora" }) do
	assert(M.transact(p, "Buy", id))
	assert(not M.transact(p, "Buy", id))
	assert(M.transact(p, "Equip", id))
end
assert(p.cr == 5700 and p.craft == "Iris" and p.skin == "Ember" and p.trail == "Aurora")
assert(not M.transact(p, "Buy", "Anvil"))
assert(not M.transact(p, "Upgrade", "Ember", 0))
for level = 0, 2 do
	assert(M.transact(p, "Upgrade", "Iris", level))
	assert(not M.transact(p, "Upgrade", "Iris", level))
end
assert(not M.transact(p, "Upgrade", "Iris", 3))
assert(p.cr == 1300 and p.levels.Iris == 3)
local prev = M.restore(p)
assert(prev.owned.Iris and prev.levels.Iris == 3 and prev.trail == "Aurora" and prev.cr == p.cr)
local cleaned = M.restore({ cr = -2, craft = "Iris", trail = "Sable", levels = { Iris = 5, Sable = 8 } })
assert(
	cleaned.cr == 0
		and cleaned.craft == "Sable"
		and cleaned.trail == "Plasma"
		and cleaned.levels.Sable == 3
		and not cleaned.levels.Iris
)
local ledger = {}
local rows = { { id = 2, finish = 140.3 }, { id = 3, finish = 155.9 }, { id = 4 } }
local cr, best = M.settle(p, 12, 2, rows, ledger)
assert(cr == 1200 and best and p.best == 140.3)
assert(M.settle(p, 12, 2, rows, ledger) == 0 and M.settle(p, 11, 2, rows, ledger) == 0)
assert(M.settle(p, 12, 4, rows, ledger) == 0 and p.cr == 2500)
rows[1].finish = 150
local cash, better = M.settle(p, 13, 2, rows, ledger)
assert(cash == 1200 and not better and p.best == 140.3)
rows[1].finish = 132
assert(M.settle(p, 14, 2, rows, ledger) == 1200 and p.best == 132)
assert(M.restore(p).best == 132)
for id = 1, 3 do
	heat.join(1, "A", id, "Iris", true, nil, p)
	assert(not heat.byId[1])
end
heat.join(1, "A", 4, "Iris", true, nil, p)
heat.join(2, "B", 4, "Sable", false)
heat.join(3, "C", 4, "Sable", true)
assert(heat.byId[1] ~= heat.byId[2] and heat.byId[1] ~= heat.byId[3])
for _ = 1, 61 do
	heat.step()
end
local s = heat.byId[1].list[1].s
assert(s.level == 3 and s.trail == "Aurora" and s.skin == "Ember" and P.pack(s).level == 3)
assert(heat.byId[2].phase == "Queue" and heat.byId[3].phase == "Load")
print(
	"PASS purchases, rank checks, profile recovery, DNF, one payout, records, cosmetics, single course and solo queue isolation"
)
