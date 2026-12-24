-- Small set of reusable PBR masters. A rejected property or exhausted budget keeps native play available.
local R = require(game:GetService("ReplicatedStorage"):WaitForChild("Apex"):WaitForChild("Relief"))
local asset = game:GetService("AssetService")
local S = {}
local cache = {}
function S.get(key)
	if cache[key] then
		return cache[key].flat
	end
	local row = { refs = {} }
	cache[key] = row
	local ok, err = pcall(function()
		local baked = R.make(key)
		local function image(buf)
			local size = Vector2.new(R.size, R.size)
			local im = assert(asset:CreateEditableImage({ Size = size }), "material budget")
			table.insert(row.refs, im)
			im:WritePixelsBuffer(Vector2.zero, size, buf)
			return Content.fromObject(im)
		end
		row.flat = image(if key == "caustic" then baked.albedo else baked.flat)
		if key == "caustic" then
			return
		end
		row.maps =
			{ ColorMap = image(baked.albedo), NormalMap = image(baked.normal), RoughnessMap = image(baked.rough) }
		if key == "alloy" then
			row.maps.MetalnessMap = image(baked.metal)
		end
	end)
	if not ok then
		warn("Redwash albedo fallback", key, err)
	end
	return row.flat
end
function S.apply(part, key, tint)
	local row = cache[key]
	if not row or not row.maps then
		return false
	end
	if row.template == nil then
		row.template = false
		local ok, template = pcall(function()
			return asset:CreateSurfaceAppearanceAsync(row.maps)
		end)
		if ok and template then
			row.template = template
		else
			warn("Redwash relief bake", key)
		end
	end
	if not row.template then
		return false
	end
	local coat = row.template:Clone()
	pcall(function()
		coat.Color = tint
	end)
	coat.Parent = part
	return true
end
return S
