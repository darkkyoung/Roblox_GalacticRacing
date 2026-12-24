-- Keep image ownership on the client. Images and meshes have independent limits.
local Film = {}
local Strata = require(script.Parent.Strata)
local cache, unavailable = {}, {}
local tiles = { road = true, stone = true, sand = true, alloy = true }
local function contact()
	local raw = buffer.create(128 * 48 * 4)
	for y = 0, 47 do
		for x = 0, 127 do
			local r = ((x - 63.5) / 63.5) ^ 2 + ((y - 23.5) / 23.5) ^ 2
			buffer.writeu8(raw, (y * 128 + x) * 4 + 3, math.floor(182 * math.max(0, 1 - r) ^ 2))
		end
	end
	return raw, 128, 48
end
local function decode(key)
	if key == "Shadow" then
		return contact()
	end
	local codec = game:GetService("EncodingService")
	local s = require(script.Parent["Media" .. key])
	local raw = codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(s)), Enum.CompressionAlgorithm.Zstd)
	if tiles[key] then
		return raw, 128, 128
	end
	return raw, 704, 352
end
function Film.get(key)
	if key == "sand" or key == "stone" or key == "alloy" then
		local c = Strata.get(key)
		if c then
			return c
		end
	end
	if cache[key] then
		return cache[key].content
	end
	if unavailable[key] then
		return nil
	end
	local image
	local ok, result = pcall(function()
		local raw, w, h = decode(key)
		assert(buffer.len(raw) == w * h * 4)
		local size = Vector2.new(w, h)
		image = assert(game:GetService("AssetService"):CreateEditableImage({ Size = size }), "image budget")
		image:WritePixelsBuffer(Vector2.zero, size, raw)
		return Content.fromObject(image)
	end)
	if not ok then
		if image then
			image:Destroy()
		end
		unavailable[key] = true
		warn("[v0.23] image fallback", key, result)
		return nil
	end
	cache[key] = { image = image, content = result }
	return result
end
function Film.releasePortraits()
	for key, row in pairs(cache) do
		if not tiles[key] then
			row.image:Destroy()
			cache[key] = nil
		end
	end
	table.clear(unavailable)
end
local textureEnabled = true
function Film.surface(p, key, face, scale, alpha)
	if not textureEnabled or not key then
		return
	end
	local content = Film.get(key)
	if not content then
		return
	end
	local t = Instance.new("Texture")
	local ok = pcall(function()
		t.ColorMapContent = content
		t.Face = face
		t.StudsPerTileU = scale
		t.StudsPerTileV = scale
		t.Transparency = alpha
		t.Parent = p
	end)
	if not ok then
		t:Destroy()
		textureEnabled = false
		warn("[v0.23] using material surfaces")
		return nil
	end
	return t
end
return Film
