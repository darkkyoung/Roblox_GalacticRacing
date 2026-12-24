local S = require("../v022/shared/Shipyard")
for _, id in ipairs(S.ids) do
	local m = S.ship(id)
	print("SHIP", id)
	for k, c in pairs(m.colors) do
		print("C", k, table.unpack(c))
	end
	for _, v in ipairs(m.v) do
		print("V", table.unpack(v))
	end
	for _, f in ipairs(m.faces) do
		print("F", table.unpack(f))
	end
end
