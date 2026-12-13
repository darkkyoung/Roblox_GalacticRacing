local shipyard = require("../airframes/shared/Shipyard")
for _, id in ipairs(shipyard.ids) do
	local data = shipyard.ship(id)
	print("SHIP", id, table.unpack(shipyard.sockets[id]))
	local names = {}
	for name in pairs(data.colors) do
		table.insert(names, name)
	end
	table.sort(names)
	for _, k in ipairs(names) do
		print("MAT", k, table.unpack(data.colors[k]))
	end
	for _, v in ipairs(data.v) do
		print("V", table.unpack(v))
	end
	for _, f in ipairs(data.faces) do
		print("F", table.unpack(f))
	end
end
