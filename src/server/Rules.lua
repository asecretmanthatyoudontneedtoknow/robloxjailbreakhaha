local Rules = {}

Rules.rows = 6
Rules.columns = 9
Rules.passageSize = 3
Rules.brickHealth = 5
Rules.brickPay = 6
Rules.cachePay = 16

Rules.tools = {
	{ name = "Ложка", power = 1, cooldown = 0.36, cost = 0 },
	{ name = "Лом", power = 2, cooldown = 0.31, cost = 12 },
	{ name = "Кувалда", power = 4, cooldown = 0.27, cost = 30 },
}

function Rules.newWall(cacheIndex)
	local wall = {}
	for index = 1, Rules.rows * Rules.columns do
		wall[index] = Rules.brickHealth
	end
	return { health = wall, cache = cacheIndex, removed = 0, best = 0 }
end

function Rules.index(row, column)
	return (row - 1) * Rules.columns + column
end

function Rules.bestPassage(health)
	local width = Rules.passageSize
	local best = 0
	for left = 1, Rules.columns - width + 1 do
		local cleared = 0
		for row = 1, width do
			for column = left, left + width - 1 do
				if health[Rules.index(row, column)] == 0 then
					cleared += 1
				end
			end
		end
		best = math.max(best, cleared)
	end
	return best
end

function Rules.hit(wall, index, tool)
	local previous = wall.health[index]
	if not previous or previous == 0 then
		return nil
	end
	local remaining = math.max(previous - tool.power, 0)
	wall.health[index] = remaining
	if remaining > 0 then
		return remaining, 0, false
	end
	wall.removed += 1
	wall.best = Rules.bestPassage(wall.health)
	local foundCache = index == wall.cache
	return remaining, Rules.brickPay + (foundCache and Rules.cachePay or 0), foundCache
end

function Rules.purchase(profile, level)
	local choice = Rules.tools[level]
	if not choice or level <= profile.level then
		return false, "Этот инструмент уже не нужен."
	end
	if profile.coins < choice.cost then
		return false, string.format("Нужно ещё %d жет. за %s.", choice.cost - profile.coins, choice.name)
	end
	profile.coins -= choice.cost
	profile.level = level
	return true, choice.name .. " теперь у тебя!"
end

return Rules
