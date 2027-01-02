#include "card.h"
#include "duel.h"
#include "effect.h"
#include "field.h"

namespace {

constexpr int32_t ON_ATTACKER[] = { EFFECT_CANNOT_ATTACK, EFFECT_CANNOT_ATTACK_ANNOUNCE, EFFECT_ATTACK_COST };

effect* blocker_of(field* table, card* attacker) {
	for(int32_t code : ON_ATTACKER) {
		if(effect* found = attacker->is_affected_by_effect(code))
			return found;
	}
	uint8_t team = attacker->current.controler;
	if(effect* found = table->is_player_affected_by_effect(team, EFFECT_CANNOT_ATTACK_ANNOUNCE))
		return found;
	bool has_target = false;
	for(card* target : table->player[1 - team].list_mzone) {
		if(!target)
			continue;
		has_target = true;
		if(effect* found = target->is_affected_by_effect(EFFECT_CANNOT_BE_BATTLE_TARGET, attacker))
			return found;
		if(effect* found = attacker->is_affected_by_effect(EFFECT_CANNOT_SELECT_BATTLE_TARGET, target))
			return found;
	}
	return has_target ? nullptr : attacker->is_affected_by_effect(EFFECT_CANNOT_DIRECT_ATTACK);
}

}

extern "C" uint32_t attack_blocker(void* handle, uint8_t team, uint32_t sequence) {
	field* table = static_cast<duel*>(handle)->game_field;
	card* attacker = table->get_field_card(team, LOCATION_MZONE, sequence);
	if(!attacker || !attacker->is_position(POS_FACEUP_ATTACK) || attacker->announce_count > 0)
		return 0;
	effect* blocker = blocker_of(table, attacker);
	return blocker && blocker->owner ? blocker->owner->data.code : 0;
}
