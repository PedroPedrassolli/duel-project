local STRANGER = 40640057

GXRehearsal = {}

local function disguise(card, attack, defense)
	card:Recreate(STRANGER, 0, nil, TYPE_MONSTER + TYPE_EFFECT, 4, ATTRIBUTE_DARK, RACE_FIEND, attack, defense, 0, 0, 0, true)
end

function GXRehearsal.hide(team)
	pcall(Duel.ShuffleDeck, 0)
	pcall(Duel.ShuffleDeck, 1)
	for card in Duel.GetMatchingGroup(Card.IsFacedown, team, 0, LOCATION_MZONE, nil):Iter() do
		disguise(card, 1400, 1500)
	end
	local card = Duel.GetFieldGroup(team, 0, LOCATION_HAND):GetFirst()
	if card then
		disguise(card, 1700, 1000)
	end
end
