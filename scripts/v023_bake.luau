-- Export the exact 96x96 material bytes for the optional Blender proof.
local R = require("../v023/shared/Relief")
for _, key in ipairs({ "sand", "stone", "alloy", "caustic" }) do
	local maps = R.make(key)
	for _, k in ipairs({ "albedo", "rough", "normal", "metal", "ao" }) do
		if key == "caustic" and k ~= "albedo" then
			continue
		end
		local data = maps[k]
		local h = {}
		for i = 0, buffer.len(data) - 1 do
			h[i + 1] = string.format("%02x", buffer.readu8(data, i))
		end
		print(key .. k, table.concat(h))
	end
end
