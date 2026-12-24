local F = {}
F.craft = {
	Sable = { title = "세이블", top = 1, grip = 1, acc = 1, special = 0.7 },
	Iris = { title = "아이리스", top = 0.975, grip = 1.12, acc = 1.06, special = 1.2 },
	Tern = { title = "턴", top = 1.035, grip = 0.94, acc = 0.965, special = 0.4 },
}
F.ids = { "Sable", "Iris", "Tern" }
F.grades = { "Common", "Rare", "Epic", "Legendary", "Unique" }
F.parts = { "drive", "injector", "stator", "foil", "cooler", "cell" }
function F.profile()
	return {
		version = 1,
		hangar = {},
		active = "Sable",
		credits = 0,
		premium = 0,
		xp = 0,
		grade = 1,
		level = 1,
		parts = { 0, 0, 0, 0, 0, 0 },
		receipts = {},
		skin = 1,
		seasonClaim = false,
		trail = "Ion",
		owned = { Sable = true, Iris = true },
	}
end
-- Store each owned chassis independently. Shared currency and receipts stay on the pilot.
function F.switch(p, id)
	if not F.craft[id] or not p.owned[id] then
		return false
	end
	if p.active == id then
		return true
	end
	p.hangar[p.active] = { level = p.level, grade = p.grade, parts = table.clone(p.parts), skin = p.skin }
	local v = p.hangar[id] or { level = 1, grade = 1, parts = { 0, 0, 0, 0, 0, 0 }, skin = 1 }
	p.level = v.level
	p.grade = v.grade
	p.parts = table.clone(v.parts)
	p.skin = v.skin
	p.active = id
	return true
end
function F.award(p, id, rank)
	if p.receipts[id] then
		return false
	end
	p.receipts[id] = true
	p.credits += 50 + math.max(0, 9 - rank) * 5
	p.xp += 25
	if p.xp >= 50 then
		p.owned.Tern = true
	end
	return true
end
function F.shop(p, op, i, roll)
	if op == "Season" and p.xp >= 75 and not p.seasonClaim then
		p.seasonClaim = true
		p.trail = "Amber"
		p.credits += 75
		return true
	end
	if op == "Skin" then
		p.skin = p.skin % 3 + 1
		return true
	end
	if op == "Level" and p.level < 10 and p.credits >= 80 then
		p.credits -= 80
		p.level += 1
		return true
	end
	if
		op == "Part"
		and type(i) == "number"
		and i % 1 == 0
		and i >= 1
		and i <= 6
		and p.parts[i] < 5
		and p.credits >= 60
	then
		p.credits -= 60
		p.parts[i] += 1
		return true
	end
	if op == "Promote" and p.grade < 5 and p.level >= 3 and p.credits >= 120 then
		p.credits -= 120
		if roll < 0.65 then
			p.grade += 1
			p.level = 1
		end
		return true
	end
	return false
end
function F.tune(base, p, id, ranked)
	local c = table.clone(base)
	local h = assert(F.craft[id])
	local level = if ranked then 1 else p.level
	c.top *= h.top * (1 + 0.018 * (p.grade - 1) + 0.003 * (level - 1) + p.parts[1] * 0.004)
	c.acceleration *= h.acc * (1 + 0.007 * p.parts[2])
	c.grip *= h.grip * (1 + 0.008 * p.parts[3])
	c.slideSteering *= 1 + 0.004 * p.parts[4]
	c.boostTime += 0.015 * p.parts[5]
	c.chargeRate *= 1 + 0.008 * p.parts[6]
	return c
end
function F.roster(mode, ids, profiles)
	if #ids == 0 or #ids > 8 then
		return false
	end
	if mode == "Trial" or mode == "Practice" then
		return #ids == 1
	end
	if mode == "Team" or mode == "TeamItem" then
		return #ids >= 4 and #ids % 2 == 0
	end
	if mode == "Rank" then
		for _, id in ipairs(ids) do
			if profiles[id].grade ~= profiles[ids[1]].grade then
				return false
			end
		end
	end
	return #ids >= 2 and (mode == "Speed" or mode == "Item" or mode == "Rank")
end
return F
