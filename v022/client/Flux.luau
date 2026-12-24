-- Ship-local nozzle beams, short free wake, and bounded world-space pools.
-- All event particles are inert decorations. Nothing here participates in contact.
local M = {}
local V = Vector3.new
local function part(group, name)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Transparency = 1
	p.Parent = group
	return p
end
function M.new()
	local jets, motes, particles = {}, {}, {}
	local cursor, clock, pulse, seed, slot = 0, 0, 0, 0, 0
	local holder = Instance.new("Folder")
	holder.Name = "OverdriveVFX"
	holder.Parent = workspace
	for i = 1, 14 do
		motes[i] = { p = part(holder, "GroundFlow"), life = 0 }
	end
	for i = 1, 32 do
		particles[i] = { p = part(holder, "Pulse"), life = 0 }
	end
	local blast = part(holder, "Shockfront")
	blast.Shape = Enum.PartType.Ball
	local flash = 0
	local white = Color3.fromRGB(245, 255, 255)
	local blue = Color3.fromRGB(47, 192, 255)
	local gold = Color3.fromRGB(255, 153, 55)
	local cyan = ColorSequence.new(white, Color3.fromRGB(19, 138, 253))
	local amber = ColorSequence.new(white, Color3.fromRGB(255, 91, 29))
	local core = ColorSequence.new(white, Color3.fromRGB(145, 239, 255))
	local alpha = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.02),
		NumberSequenceKeypoint.new(0.44, 0.20),
		NumberSequenceKeypoint.new(1, 1),
	})
	local smoke = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.54),
		NumberSequenceKeypoint.new(0.27, 0.70),
		NumberSequenceKeypoint.new(1, 1),
	})
	local tint = { Copper = Color3.fromRGB(248, 197, 121), Metro = Color3.fromRGB(113, 222, 240), Fjord = white }
	local function mount(m, n, paint)
		local custom = paint and ColorSequence.new(white, Color3.fromRGB(table.unpack(paint)))
		local list = {}
		jets[m] = list
		for _, s in ipairs({ -1, 1 }) do
			local function socket(pos)
				local a = Instance.new("Attachment")
				a.Position = pos
				a.Parent = m.PrimaryPart
				return a
			end
			local root = V(s * n[1], -0.12, n[2])
			local a, b, tip = socket(root), socket(root), socket(root)
			local function plume(out, c, name)
				local beam = Instance.new("Beam")
				beam.Name = name
				beam.Enabled = false
				beam.Attachment0 = a
				beam.Attachment1 = out
				beam.FaceCamera = true
				beam.LightEmission = 0.74
				beam.Segments = 2
				beam.Transparency = alpha
				beam.Color = c
				beam.Width1 = 0.035
				beam.Parent = m.PrimaryPart
				return beam
			end
			local wake = Instance.new("Trail")
			wake.Name = "IonWake"
			wake.Enabled = false
			wake.Attachment0 = socket(root + V(0, 0.24, 0))
			wake.Attachment1 = socket(root - V(0, 0.24, 0))
			wake.Lifetime = 0.17
			wake.MinLength = 0.15
			wake.MaxLength = 31
			wake.FaceCamera = true
			wake.LightEmission = 0.68
			wake.Transparency = smoke
			wake.Color = cyan
			wake.Parent = m.PrimaryPart
			table.insert(list, {
				root = root,
				hue = custom,
				side = s,
				tip = b,
				tipCore = tip,
				wake = wake,
				flame = plume(b, cyan, "IonEnvelope"),
				white = plume(tip, core, "HotCore"),
			})
		end
	end
	local function jet(m, p, kind, low)
		local list = jets[m]
		if not list then
			return
		end
		-- At the usual cruise input of speed / 850 the plume is 1.5 studs.
		-- Full thrust projects 7.6 studs from each actual hull socket.
		local on = p > 0.015
		local burn = p > 0.65
		for _, j in ipairs(list) do
			if j.on ~= on or j.low ~= low or j.burn ~= burn or j.kind ~= kind then
				j.flame.Enabled = on
				j.white.Enabled = on and not low
				j.wake.Enabled = on and burn and not low
				if not on then
					j.wake:Clear()
				end
				local color = j.hue or (if kind == "Pad" then amber else cyan)
				j.flame.Color = color
				j.wake.Color = color
				j.on, j.low, j.burn, j.kind = on, low, burn, kind
			end
			if on then
				local wave = math.sin(pulse * 33 + j.side * 0.5) * 0.045 + math.cos(pulse * 47) * 0.036
				local length = (0.24 + p * (if burn then 10.1 else 6.30)) * (1 + wave)
				j.tip.Position = j.root + V(j.side * 0.047 * p, 0, length)
				j.tipCore.Position = j.root + V(0, 0, length * (0.65 - wave))
				j.flame.Width0 = (0.48 + 1.28 * p) * (1 - wave)
				j.white.Width0 = 0.24 + 0.47 * p
			end
		end
	end
	local function burst(position, kind)
		local wreck = kind == "Wreck"
		local returning = kind == "Return"
		local groundHit = kind == "Land"
		local count = if wreck then 27 elseif returning then 18 elseif groundHit then 14 else 6
		if wreck or returning then
			flash = 1
			blast.Color = if wreck then gold else blue
			blast.CFrame = CFrame.new(position)
		end
		for i = 1, count do
			slot = slot % #particles + 1
			local u = particles[slot]
			local a = 2.399963 * i
			local f = (i * 0.754877) % 1
			local speed = if groundHit then 18 + 8 * f else 10 + 25 * f
			u.anchor = position
			u.gravity = if returning then 0 elseif wreck then 48 else 31
			u.duration = if wreck then 0.46 + 0.32 * f elseif returning then 0.39 + 0.22 * f else 0.15 + 0.20 * f
			if returning then
				u.anchor += V(4.5 * math.cos(a), -2.0, 4.5 * math.sin(a))
				u.velocity = V(-5.8 * math.cos(a), 6 + 6 * f, -5.8 * math.sin(a))
			else
				local vertical = if wreck then -3 + 22 * ((0.3721 * i) % 1) elseif groundHit then 3 else 8 * f
				u.velocity = V(speed * math.cos(a), vertical, speed * math.sin(a))
			end
			u.life = u.duration
			local w = if wreck then 0.10 + 0.25 * f else 0.054 + 0.09 * f
			u.p.Size = V(w, w, if returning then 2.1 elseif wreck then 1.2 + f * 2.3 else 0.8 + f)
			u.p.Color = if i % 3 == 0 then white elseif wreck or kind == "Scrape" then gold else blue
		end
	end
	local function update(dt)
		pulse += dt
		if flash > 0 then
			flash = math.max(0, flash - dt * 4)
			local scale = 2 + 11 * (1 - flash)
			blast.Size = V(scale, scale, scale)
			blast.Transparency = 1 - 0.75 * flash ^ 2
		end
		for _, u in ipairs(particles) do
			if u.life > 0 then
				u.life = math.max(0, u.life - dt)
				local t = u.duration - u.life
				local pos = u.anchor + u.velocity * t - V(0, 0.5 * u.gravity * t * t, 0)
				u.p.CFrame = CFrame.lookAt(pos, pos + u.velocity - V(0, u.gravity * t, 0))
				u.p.Transparency = 1 - math.min(0.98, u.life / u.duration * 1.6)
			end
		end
	end
	local function reset()
		for m in pairs(jets) do
			jet(m, 0, "None", false)
		end
		for _, pool in ipairs({ motes, particles }) do
			for _, u in ipairs(pool) do
				u.life = 0
				u.p.Transparency = 1
			end
		end
		blast.Transparency = 1
		pulse, clock, flash = 0, 0, 0
	end
	local function ground(dt, q, p, surface, theme, low, effectsOn)
		update(dt)
		local slide = if effectsOn == false then 0 else math.clamp(q.skid or 0, 0, 1)
		if q.boost <= 0 then
			p = math.max(p, slide * 0.73)
		else
			slide = 0
		end
		if q.air or (q.wreck or 0) > 0 or q.speed < 45 then
			p = 0
		end
		local cap = if low then 6 else #motes
		for j, v in ipairs(motes) do
			if v.life > 0 then
				v.life = math.max(0, if j > cap or p < 0.035 then 0 else v.life - dt)
				v.p.Transparency = 1 - math.min(1, v.life * 6) * 0.66 * p
			end
		end
		if p < 0.035 then
			return
		end
		clock += math.min(0.08, dt) * (if low then 12 else 35) * p
		while clock >= 1 do
			clock -= 1
			seed += 1
			cursor = cursor % cap + 1
			local v = motes[cursor]
			local ahead = if slide > 0.1 then -5 - (seed * 17) % 9 else 15 + (seed * 17) % 29
			local side = (if slide > 0.1 then 3 + (seed * 7) % 5 else 5 + (seed * 7) % 9)
				* (if seed % 2 == 0 then 1 else -1)
			local dx, dz = q.vx / q.speed, q.vz / q.speed
			if dx * dx + dz * dz < 0.1 then
				continue
			end
			local x, z = q.x + ahead * dx - side * dz, q.z + ahead * dz + side * dx
			local bottom, nextY = surface(x, z), surface(x + dx, z + dz)
			if not bottom or not nextY then
				continue
			end
			v.life = 0.38
			v.p.CFrame = CFrame.lookAt(V(x, bottom + 0.32, z), V(x + dx, nextY + 0.32, z + dz))
			v.p.Size = if slide > 0.1 then V(0.23, 0.13, 1.4 + slide * 4) else V(0.12, 0.09, 1 + p * 5)
			v.p.Color = if slide > 0.1 then (if seed % 3 == 0 then white else gold) else tint[theme] or white
			v.p.Transparency = 1 - 0.66 * p
		end
	end
	return {
		mount = mount,
		jet = jet,
		ground = ground,
		reset = reset,
		burst = burst,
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
