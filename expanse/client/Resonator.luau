-- Original two-oscillator turbine. Optional v747 API; absence does not block gameplay.
return function(run)
	local sounds = game:GetService("SoundService")
	local folder = Instance.new("Folder")
	folder.Name = "MeridianAudio"
	folder.Parent = sounds
	local writer
	local ok, err = pcall(function()
		writer = Instance.new("AudioStreamWriter")
		writer.Parent = folder
		local output = Instance.new("AudioDeviceOutput")
		output.Parent = folder
		local wire = Instance.new("Wire")
		wire.SourceInstance = writer
		wire.TargetInstance = output
		wire.Parent = folder
		writer:Space()
	end)
	if not ok then
		folder:Destroy()
		warn("[GR] Procedural audio unavailable: " .. tostring(err))
		return function() end
	end
	local speed, burn, amount, phase, subPhase, vol = 0, false, 0, 0, 0, 0
	local attack, beat, noise, wind = 0, 0, 7421, 0
	local conn
	conn = run.Heartbeat:Connect(function(dt)
		-- An unavailable/beta audio graph is disabled on first error, not retried every frame.
		local worked, reason = pcall(function()
			if amount == 0 and vol < 0.0001 then
				return
			end
			local n = math.min(writer:Space(), math.ceil(math.min(dt, 0.06) * 48000) + 256)
			if n < 1 then
				return
			end
			local out = buffer.create(n * 4)
			local freq = 45 + speed * 0.5 + (if burn == "Burn" then 41 elseif burn == "Pulse" then 65 else 0)
			for i = 0, n - 1 do
				attack *= 0.99983
				beat = (beat + 17 / 48000) % 1
				noise = (noise * 48271) % 2147483647
				wind += (noise / 1073741824 - 1 - wind) * 0.14
				phase = (phase + (freq + attack * 67) / 48000) % 1
				subPhase = (subPhase + freq * 1.51 / 48000) % 1
				vol += (amount - vol) * 0.0008
				buffer.writef32(
					out,
					i * 4,
					vol
						* (
							math.sin(phase * 6.283)
							+ 0.30 * math.sin(subPhase * 6.283)
							+ 0.12 * math.sin(phase * 18.85)
							+ wind * (0.14 + attack * 1.5 + (if burn == "Burn" then 0.72 else 0))
							+ (if burn == "Burn" then 0.22 * math.sin(phase * 12.566) * math.sin(beat * 6.283) else 0)
						)
				)
			end
			writer:Write({ out })
		end)
		if not worked then
			conn:Disconnect()
			folder:Destroy()
			warn("[GR] audio suspended: " .. tostring(reason))
		end
	end)
	return function(v, b, fx, on)
		speed = v
		if b == "Pulse" and burn ~= b then
			attack = 1
		end
		burn = b
		amount = if on then (0.035 + math.min(v / 220, 1) * 0.046) * fx else 0
	end
end
