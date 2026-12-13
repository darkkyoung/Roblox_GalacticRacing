local k = ... or "Loop"
local legacy = require("../src/shared/Track")
local t = require("../passage/shared/Routes").build(
	require("../expanse/shared/Series").track(
		require("../expanse/shared/Course"),
		legacy,
		require("../expanse/shared/Sectors"),
		k
	),
	legacy
)
for _, s in ipairs(t.ribbon) do
	if s.j == 4 and (s.kind == "Bridge" or s.kind == "Tunnel") then
		local p = t.sectors[s.i].main.rows
		local a, b = p[3], p[9]
		print(s.kind, a.x, t.geo.surface(a.x, a.z) + 8, a.z, b.x, t.geo.surface(b.x, b.z) + 7, b.z)
	end
end
