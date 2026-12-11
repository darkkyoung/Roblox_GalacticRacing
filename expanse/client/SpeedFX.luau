-- Original, pooled edge streaks; no uploaded textures. Camera post-effect never parents to Lighting.
local M = {}
function M.new(screen)
	local layer = Instance.new("Frame")
	layer.Name = "PeripheralFlow"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.Active = false
	layer.ClipsDescendants = true
	layer.ZIndex = 0
	layer.Visible = false
	layer.Parent = screen
	local bars = {}
	for i = 1, 20 do
		local p = Instance.new("Frame")
		p.BorderSizePixel = 0
		p.ZIndex = 0
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.BackgroundColor3 = if i % 3 == 0 then Color3.fromRGB(123, 216, 224) else Color3.fromRGB(220, 224, 212)
		p.Parent = layer
		bars[i] = p
	end
	local taper = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.58, 0.37),
		NumberSequenceKeypoint.new(0.88, 0),
		NumberSequenceKeypoint.new(1, 0.66),
	})
	for _, p in ipairs(bars) do
		local grad = Instance.new("UIGradient")
		grad.Transparency = taper
		grad.Parent = p
	end
	local previous, kick = nil, 0
	local cam, blur, age
	age = 0
	local function reset()
		layer.Visible = false
		previous = nil
		kick = 0
		age = 0
		if blur then
			blur.Enabled = false
			blur.Size = 0
		end
	end
	local function attach(c)
		if cam == c then
			return false
		end
		if blur then
			blur:Destroy()
			blur = nil
		end
		cam = c
		reset()
		if c then
			blur = Instance.new("BlurEffect")
			blur.Name = "MeridianLens"
			blur.Size = 0
			blur.Enabled = false
			blur.Parent = c
		end
		return true
	end
	local function draw(dt, amount, power, blurOn, linesOn, low, state, turn)
		if blur then
			blur.Size = if blurOn then amount else 0
			blur.Enabled = blurOn and amount > 0.08
		end
		layer.Visible = linesOn and power > 0.014
		if not layer.Visible then
			return
		end
		local size = layer.AbsoluteSize
		local w, h = size.X, size.Y
		if state == "Pulse" and previous ~= state then
			kick = 1
		end
		previous = state
		kick *= math.exp(-math.min(dt, 0.15) * 8)
		age += math.min(dt, 0.15) * (0.30 + power * (if state == "Burn" then 2.05 else 1.34) + kick * 2.2)
		for i, p in ipairs(bars) do
			p.Visible = (not low or i % 2 == 0)
				and i <= (if state == "Cruise" then 8 elseif state == "Pulse" then 16 else 20)
			if not p.Visible then
				continue
			end
			local cycle = (age * (0.84 + i % 5 * 0.08) + i * 0.618) % 1
			local a = i * 2.39996
			local vx, vz = math.cos(a), math.sin(a)
			local edge = math.max(math.abs(vx), math.abs(vz))
			local r = 0.385 + 0.175 * cycle ^ 1.65
			local x, z = vx / edge * r, vz / edge * r
			p.Position = UDim2.fromScale(0.5 + x, 0.5 + z)
			p.Rotation = math.deg(math.atan2((z + 0.045) * h, (x + math.clamp(turn or 0, -0.55, 0.55) * 0.32) * w))
			if state then
				p.BackgroundColor3 = if state == "Burn"
					then Color3.fromRGB(251, 196, 122)
					elseif state == "Pulse" then Color3.fromRGB(137, 232, 255)
					else Color3.fromRGB(207, 225, 231)
			end
			p.Size = UDim2.fromOffset(
				math.min(w, h)
					* (0.008 + (if state == "Burn"
						then 0.115
						elseif state == "Pulse" then 0.085 + kick * 0.045
						else 0.052) * power)
					* (0.55 + cycle),
				if low then 1 else 1.5
			)
			p.BackgroundTransparency = 1 - 0.53 * power * math.sin(math.pi * cycle) ^ 2
		end
	end
	return {
		attach = attach,
		draw = draw,
		reset = reset,
		destroy = function()
			attach(nil)
			layer:Destroy()
		end,
	}
end
return M
