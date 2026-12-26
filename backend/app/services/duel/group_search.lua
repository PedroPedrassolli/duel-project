local MAX_STEPS = 20000
local DISTINCT = {}

local original_dpcheck = Auxiliary.dpcheck

function Auxiliary.dpcheck(value)
	local check = original_dpcheck(value)
	DISTINCT[check] = value
	return check
end

Auxiliary.dncheck = Auxiliary.dpcheck(Card.GetCode)

local function key_of(group)
	local ids = {}
	for card in group:Iter() do
		ids[#ids + 1] = card:GetCardID()
	end
	return table.concat(ids, ",")
end

local function searcher(effect, player, min, max, check)
	local known = {}
	local budget = { steps = 0 }

	local function fits(card, chosen, pool)
		if #chosen >= max or budget.steps >= MAX_STEPS then
			return false
		end
		chosen:AddCard(card)
		local key = key_of(chosen) .. "|" .. card:GetCardID()
		local result = known[key]
		if result == nil then
			budget.steps = budget.steps + 1
			local stop = false
			result = true
			if check then
				result, stop = check(chosen, effect, player, pool, card)
			end
			if stop then
				result = false
			elseif #chosen < min or (#chosen < max and not result) then
				result = pool:IsExists(fits, 1, chosen, chosen, pool)
			end
			if result or budget.steps < MAX_STEPS then
				known[key] = result or false
			end
		end
		chosen:RemoveCard(card)
		return result
	end

	return fits, budget
end

local function exists(group, fits)
	local pool = group:Clone()
	for card in group:Iter() do
		if fits(card, Group.CreateGroup(), pool) then
			return true
		end
		pool:RemoveCard(card)
	end
	return false
end

function Auxiliary.SelectUnselectGroup(group, effect, player, min, max, check, chk, chooser, hint, finish, stop, cancelable)
	min = min or 1
	max = max or #group
	local distinct = DISTINCT[check]
	local enough = #group >= min and not (distinct and group:GetClassCount(distinct) < min)
	local fits, budget = searcher(effect, player, min, max, check)
	if chk == 0 then
		return enough and exists(group, fits)
	end

	local chosen = Group.CreateGroup()
	while enough do
		budget.steps = 0
		local ready = #chosen >= min and (not finish or finish(chosen, effect, player, group))
		local options = group:Filter(fits, chosen, chosen, group)
		if (stop and stop(chosen, effect, player, options)) or #options <= 0 or #chosen >= max then
			break
		end
		Duel.Hint(HINT_SELECTMSG, chooser, hint or 0)
		local card = options:SelectUnselect(chosen, chooser, ready, ready or (cancelable and #chosen == 0), min, max)
		if not card then
			break
		end
		if chosen:IsContains(card) then
			chosen:RemoveCard(card)
		else
			chosen:AddCard(card)
		end
	end
	return chosen
end

local original_select_mix = Fusion.SelectMix
local MIXES = setmetatable({}, { __mode = "k" })

function Fusion.SelectMix(card, player, pool, chosen, ...)
	local known = MIXES[chosen] or {}
	MIXES[chosen] = known
	local key = key_of(chosen + card)
	if known[key] == nil then
		known[key] = original_select_mix(card, player, pool, chosen, ...) or false
	end
	return known[key]
end
