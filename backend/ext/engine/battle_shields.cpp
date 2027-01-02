#include <utility>
#include "card.h"
#include "duel.h"
#include "effect.h"
#include "field.h"
#include "interpreter.h"

namespace {

constexpr int TARGET_SURVIVES = 1;
constexpr int ATTACKER_SURVIVES = 2;

bool still_shields(effect* shield, card* fighter, card* opponent) {
	bool limited = shield->is_flag(EFFECT_FLAG_COUNT_LIMIT);
	if(limited && shield->count_limit == 0)
		return false;
	shield->pduel->lua->add_param<LuaParam::EFFECT>(static_cast<effect*>(nullptr));
	shield->pduel->lua->add_param<LuaParam::INT>(REASON_BATTLE);
	shield->pduel->lua->add_param<LuaParam::INT>(opponent->current.controler);
	if(limited)
		return shield->check_value_condition(3);
	auto used = fighter->indestructable_effects.find(shield->id);
	int32_t times_used = used == fighter->indestructable_effects.end() ? 0 : used->second;
	return shield->get_value(3) > times_used;
}

bool survives(card* fighter, card* opponent) {
	if(!fighter->is_destructable_by_battle(opponent))
		return true;
	effect_set shields;
	fighter->filter_effect(EFFECT_INDESTRUCTABLE_COUNT, &shields);
	for(effect* shield : shields) {
		if(still_shields(shield, fighter, opponent))
			return true;
	}
	return false;
}

}

extern "C" int battle_shields(void* handle, uint8_t team, uint32_t sequence) {
	field* table = static_cast<duel*>(handle)->game_field;
	card* attacker = table->core.attacker;
	card* target = table->get_field_card(team, LOCATION_MZONE, sequence);
	if(!attacker || !target)
		return 0;
	card* chosen = std::exchange(table->core.attack_target, target);
	int shields = (survives(target, attacker) ? TARGET_SURVIVES : 0) | (survives(attacker, target) ? ATTACKER_SURVIVES : 0);
	table->core.attack_target = chosen;
	return shields;
}
