-- The hangar is a composited plate behind the live 3D model. No web requests.
local B = {}
local rgb = Color3.fromRGB
local function fallback(root)
	local function tile(x, y, w, h, c, r)
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.Position = UDim2.fromScale(x, y)
		f.Size = UDim2.fromScale(w, h)
		f.BackgroundColor3 = c
		f.Rotation = r or 0
		f.Parent = root
		return f
	end
	local function shade(f, a, b)
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(a, b)
		g.Rotation = 90
		g.Parent = f
	end
	local white = rgb(255, 255, 255)
	local black = rgb(22, 20, 25)
	local amber = rgb(255, 172, 69)
	shade(tile(0, 0, 1, 1, white), rgb(49, 49, 81), rgb(248, 150, 83))
	local sun = tile(0.79, 0.23, 0.16, 0.28, white)
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = sun
	local arc = Instance.new("UICorner")
	arc.CornerRadius = UDim.new(0.5, 0)
	arc.Parent = sun
	shade(sun, rgb(255, 222, 157), rgb(238, 133, 74))
	for j = 0, 19 do
		local h = 0.05 + 0.12 * math.abs(math.sin(j * 8))
		tile(j / 20, 0.63 - h, 0.052, h, rgb(112, 71, 68))
	end
	shade(tile(0, 0.61, 1, 0.39, white), rgb(81, 65, 60), rgb(15, 16, 22))
	tile(0, 0, 0.41, 0.66, black)
	tile(0.35, -0.15, 0.12, 0.85, black, 18)
	tile(0.458, -0.13, 0.005, 0.79, amber, 18)
	tile(0, 0, 1, 0.068, black)
	for j = 0, 6 do
		tile(0.035 + j * 0.056, 0.126, 0.04, 0.006, amber)
	end
	for j = 0, 2 do
		local oval = tile(
			0.28 + j * 0.016,
			0.65 + j * 0.011,
			0.67 - j * 0.032,
			0.22 - j * 0.022,
			if j == 1 then rgb(107, 231, 240) else black
		)
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = oval
	end
end
function B.new(parent)
	local root = Instance.new("Frame")
	root.Name = "Sunset"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = rgb(15, 14, 21)
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Parent = parent
	local cover = Instance.new("ImageLabel")
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundTransparency = 1
	cover.Parent = root
	local image
	local function release()
		if image then
			image:Destroy()
			image = nil
		end
	end
	local disabled = false
	local function show(on, garage)
		root.Visible = on
		if not on then
			release()
			return
		end
		local scale = if garage then 1.39 else 1
		cover.Size = UDim2.fromScale(scale, scale)
		cover.Position = UDim2.fromScale(1 - scale, 1 - scale)
		if disabled or image then
			return
		end
		local ok, err = pcall(function()
			local codec = game:GetService("EncodingService")
			local data = require(script.Parent.Art1) .. require(script.Parent.Art2) .. require(script.Parent.Art3)
			local raw =
				codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(data)), Enum.CompressionAlgorithm.Zstd)
			assert(buffer.len(raw) == 960 * 540 * 4)
			image = assert(game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(960, 540) }))
			image:WritePixelsBuffer(Vector2.zero, Vector2.new(960, 540), raw)
			cover.ImageContent = Content.fromObject(image)
		end)
		if not ok then
			warn("Sunset fallback", err)
			disabled = true
			release()
			fallback(root)
		end
	end
	return {
		show = show,
		destroy = function()
			release()
			root:Destroy()
		end,
	}
end
return B
