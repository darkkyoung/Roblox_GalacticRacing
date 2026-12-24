-- Accelerating ink wedges. One small, procedural white mask shared by the
-- pool. The gradient fallback keeps the launch playable without image access.
local M = {}
local function prepare()
	local image
	local ok, content = pcall(function()
		local w, h = 256, 24
		image = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(w, h) })
		if not image then
			return nil
		end
		local pixels = buffer.create(w * h * 4)
		for x = 0, w - 1 do
			local radius = (0.30 + 11.7 * x / (w - 1))
			for y = 0, h - 1 do
				local alpha = math.clamp(radius + 0.5 - math.abs(y + 0.5 - h / 2), 0, 1)
				local offset = 4 * (y * w + x)
				buffer.writeu32(pixels, offset, 0xFFFFFF)
				buffer.writeu8(pixels, offset + 3, math.floor(255 * alpha + 0.5))
			end
		end
		image:WritePixelsBuffer(Vector2.new(0, 0), Vector2.new(w, h), pixels)
		local data = Content.fromObject(image)
		local test = Instance.new("ImageLabel")
		local supported = pcall(function()
			test.ImageContent = data
		end)
		test:Destroy()
		if supported then
			return data
		end
		return nil
	end)
	if ok and content then
		return image, content
	end
	if image then
		image:Destroy()
	end
	return nil, nil
end
local counts = { Cruise = 10, Draft = 21, Pad = 38, Launch = 44, Boost = 52, Wreck = 0 }
function M.new(screen)
	local layer = Instance.new("Frame")
	layer.Name = "IonRays"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.Active = false
	layer.ClipsDescendants = true
	layer.ZIndex = 0
	layer.Visible = false
	layer.Parent = screen
	local rays = {}
	local mask, content = prepare()
	local alpha = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.35, 0.46),
		NumberSequenceKeypoint.new(0.9, 0.035),
		NumberSequenceKeypoint.new(1, 0),
	})
	local white = Color3.fromRGB(251, 255, 255)
	local cyan = Color3.fromRGB(115, 230, 255)
	local anchor = Vector2.new(0.5, 0.5)
	for i = 1, 52 do
		local p = Instance.new(if content then "ImageLabel" else "Frame")
		local ink = if i % 7 == 0 then Color3.fromRGB(63, 167, 255) elseif i % 3 == 0 then cyan else white
		if content then
			p.BackgroundTransparency = 1
			p.ImageContent = content
			p.ImageColor3 = ink
		else
			p.BackgroundColor3 = ink
			local taper = Instance.new("UIGradient")
			taper.Transparency = alpha
			taper.Parent = p
		end
		p.AnchorPoint = anchor
		p.BorderSizePixel = 0
		p.Visible = false
		p.ZIndex = 0
		p.Parent = layer
		-- Golden-angle distribution means lower ray counts still cover every edge.
		local a = i * 2.399963 + (i % 3 - 1) * 0.035
		local vx, vz = math.cos(a), math.sin(a)
		local edge = 2 * math.max(math.abs(vx), math.abs(vz))
		rays[i] = {
			node = p,
			x = vx / edge,
			y = vz / edge,
			rate = 1.38 + 0.17 * (i % 7),
			phase = (i * 0.754877) % 1,
			weight = (i * 0.31722) % 1,
		}
	end
	local cam, blur, last
	local spin, kick = 0, 0
	local function reset()
		layer.Visible = false
		last = nil
		spin, kick = 0, 0
		if blur then
			blur.Enabled = false
			blur.Size = 0
		end
	end
	local function attach(camera)
		if cam == camera then
			return false
		end
		if blur then
			blur:Destroy()
			blur = nil
		end
		cam = camera
		reset()
		if cam then
			blur = Instance.new("BlurEffect")
			blur.Name = "ODOptics"
			blur.Size = 0
			blur.Enabled = false
			blur.Parent = cam
		end
		return true
	end
	local function draw(dt, amount, power, blurOn, linesOn, low, state, turn, q)
		local active = state == "Boost" or state == "Launch" or state == "Pad"
		if active and last ~= state and power > 0 then
			kick = 1
		end
		last = state
		kick *= math.exp(-math.min(dt, 0.15) * 7)
		if blur then
			-- Uniform blur is a brief soft accent only. Rays provide direction.
			blur.Size = if blurOn then math.clamp(amount * 0.55 + 0.85 * kick, 0, 1.8) else 0
			blur.Enabled = blurOn and blur.Size > 0.08
		end
		layer.Visible = linesOn and power > 0.014 and state ~= "Wreck"
		if not layer.Visible then
			return
		end
		local size = layer.AbsoluteSize
		local w, h = size.X, size.Y
		if math.min(w, h) < 1 then
			return
		end
		local count = counts[state] or 10
		if low then
			count = math.floor(count * 0.5)
		end
		if q and q.air and active then
			kick = math.max(kick, 0.11)
		end
		local strength = math.clamp(power + 0.33 * kick, 0, 1)
		spin += math.min(dt, 0.10) * (0.37 + strength + kick * 0.4)
		local px = 0.5 + math.clamp(turn or 0, -1, 1) * 0.052
		local py = 0.444
		for i, r in ipairs(rays) do
			local p = r.node
			p.Visible = i <= count
			if i > count then
				continue
			end
			local t = (spin * r.rate + r.phase) % 1
			local fade = math.min(1, 14 * t, 6 * (1 - t))
			local dx, dz = (0.5 + r.x - px) * w, (0.5 + r.y - py) * h
			local extent = math.sqrt(dx * dx + dz * dz)
			-- Angle is measured in pixels after aspect correction. The broad end
			-- remains outside the screen by a full stroke even during fade-out.
			local sizeUnit = math.min(w, h)
			local heavy = i % 6 == 1
			local weight = if heavy then 0.85 + 0.15 * r.weight else 0.18 + 0.66 * r.weight
			local punch = if active then math.max(strength, 0.68) else strength
			local reach = (0.12 + 0.30 * punch + 0.11 * kick) * (0.53 + 0.47 * weight)
			local coverage = math.min(0.49, reach * (0.18 + 0.82 * (1 - t ^ 1.75)))
			local thickness = math.max(1, sizeUnit * (0.0016 + 0.021 * weight ^ 2 * punch) * (0.75 + 0.35 * fade))
			if not content then
				thickness *= 0.82
			end
			local margin = 0.035 + (thickness + 3) / math.max(1, extent)
			local span = extent * (coverage + margin)
			local center = 1 + (margin - coverage) * 0.5
			p.Position = UDim2.fromOffset(px * w + dx * center, py * h + dz * center)
			p.Size = UDim2.fromOffset(span, thickness)
			p.Rotation = math.deg(math.atan2(dz, dx))
			local opacity = 1 - math.clamp(fade * punch * (0.81 + 0.32 * weight), 0, 1)
			if content then
				p.ImageTransparency = opacity
			else
				p.BackgroundTransparency = opacity
			end
		end
	end
	return {
		attach = attach,
		draw = draw,
		reset = reset,
		destroy = function()
			attach(nil)
			layer:Destroy()
			if mask then
				mask:Destroy()
				mask = nil
			end
		end,
	}
end
return M
