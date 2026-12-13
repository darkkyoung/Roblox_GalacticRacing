-- P3 stream to feed the Blender preview and export.
local sky = require("../overdrive/client/Hangar")
local image = assert(sky.pixels())
print("P3\n1024 512\n255")
local p = 0
local row = table.create(1024)
for _ = 1, 512 do
	for i = 1, 1024 do
		row[i] =
			string.format("%d %d %d", buffer.readu8(image, p), buffer.readu8(image, p + 1), buffer.readu8(image, p + 2))
		p += 4
	end
	print(table.concat(row, " "))
end
