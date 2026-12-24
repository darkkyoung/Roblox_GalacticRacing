-- Cosmetic only. Fixed world-space pool; detached streaks stay on their original patch of terrain.
local M = {}
function M.new()
	local jets = {}
	local motes = {}
	local cursor, counter, clock, live = 0, 0, 0, false
	local holder = Instance.new("Folder")
	holder.Name = "IonSlipstream"
	holder.Parent = workspace
	for i = 1, 16 do
		local p = Instance.new("Part")
		p.Name = "GroundFlow"
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Transparency = 1
		p.Parent = holder
		motes[i] = { p = p, life = 0 }
	end
	local cyan = ColorSequence.new(Color3.fromRGB(225, 255, 255), Color3.fromRGB(36, 166, 248))
	local amber = ColorSequence.new(Color3.fromRGB(255, 246, 197), Color3.fromRGB(255, 94, 45))
	local core = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(152, 239, 255))
	local alpha = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.07),
		NumberSequenceKeypoint.new(0.58, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	local tint = {
		Copper = Color3.fromRGB(235, 187, 126),
		Metro = Color3.fromRGB(104, 205, 229),
		Fjord = Color3.fromRGB(244, 252, 255),
	}
	local function mount(m, n)
		local list = {}
		jets[m] = list
		for _, side in ipairs({ -1, 1 }) do
			local a = Instance.new("Attachment")
			a.Position = Vector3.new(side * n[1], -0.12, n[2])
			a.Parent = m.PrimaryPart
			local b = Instance.new("Attachment")
			b.Parent = m.PrimaryPart
			for layer = 1, 2 do
				local beam = Instance.new("Beam")
				beam.Name = if layer == 1 then "IonEnvelope" else "HotCore"
				beam.Attachment0 = a
				beam.Attachment1 = b
				beam.Enabled = false
				beam.FaceCamera = true
				beam.Transparency = alpha
				beam.LightEmission = 1
				beam.Segments = 1
				beam.Color = if layer == 1 then cyan else core
				beam.Parent = m.PrimaryPart
				table.insert(list, { a = a, b = b, beam = beam, layer = layer })
			end
		end
	end
	local function jet(m, p, burn, low)
		for _, j in ipairs(jets[m] or {}) do
			local on = p > 0.016 and (not low or j.layer == 1)
			j.beam.Enabled = on
			if on then
				j.b.Position = j.a.Position + Vector3.new(0, 0, 0.28 + p * (if burn then 6.7 else 4.7))
				j.beam.Width0 = (if j.layer == 1 then 0.68 else 0.28) * (0.55 + 0.45 * p)
				j.beam.Width1 = 0.025
				j.beam.Color = if j.layer == 2 then core elseif burn then amber else cyan
			end
		end
	end
	local function reset()
		for m in pairs(jets) do
			jet(m, 0, false, false)
		end
		if live then
			for _, v in ipairs(motes) do
				v.life = 0
				v.p.Transparency = 1
			end
		end
		live = false
		clock = 0
	end
	local function ground(dt, q, p, surface, theme, low)
		if p < 0.035 then
			if live then
				for _, v in ipairs(motes) do
					v.life = 0
					v.p.Transparency = 1
				end
				live = false
				clock = 0
			end
			return
		end
		live = true
		clock += math.min(0.08, dt) * (if low then 12 else 37) * p
		local cap = if low then 6 else 16
		for j, v in ipairs(motes) do
			if v.life > 0 then
				v.life = math.max(0, if j > cap then 0 else v.life - dt)
				v.p.Transparency = 1 - math.min(1, v.life * 6) * 0.66 * p
			end
		end
		while clock >= 1 do
			clock -= 1
			counter += 1
			cursor = cursor % cap + 1
			local v = motes[cursor]
			local ahead = 14 + (counter * 17) % 29
			local side = (5 + (counter * 7) % 14) * (if counter % 2 == 0 then 1 else -1)
			local speed = math.max(1, q.speed)
			local dx, dz = q.vx / speed, q.vz / speed
			local x, z = q.x + ahead * dx - side * dz, q.z + ahead * dz + side * dx
			local pos = Vector3.new(x, surface(x, z) + 0.32, z)
			v.life = 0.4
			v.p.CFrame = CFrame.lookAt(pos, Vector3.new(x + dx, surface(x + dx, z + dz) + 0.32, z + dz))
			v.p.Size = Vector3.new(0.12, 0.09, 1 + p * 5)
			v.p.Color = tint[theme]
			v.p.Transparency = 1 - 0.66 * p
		end
	end
	return {
		mount = mount,
		jet = jet,
		ground = ground,
		reset = reset,
		release = function(m)
			jets[m] = nil
		end,
		releaseAll = function()
			table.clear(jets)
		end,
		destroy = function()
			reset()
			holder:Destroy()
			table.clear(jets)
		end,
	}
end
return M
