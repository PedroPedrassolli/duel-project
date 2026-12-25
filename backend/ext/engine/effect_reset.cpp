#include <unordered_set>
#include <vector>
#include "card.h"
#include "effect.h"
#include "field.h"

namespace {

using EffectSet = std::unordered_set<effect*>;

template<typename Ends>
void remove_ended(field* duel, const EffectSet& waiting, Ends ends) {
	for(effect* candidate : std::vector<effect*>(waiting.begin(), waiting.end())) {
		bool already_gone = waiting.count(candidate) == 0;
		if(already_gone || !ends(candidate))
			continue;
		if(candidate->is_flag(EFFECT_FLAG_FIELD_ONLY))
			duel->remove_effect(candidate);
		else
			candidate->handler->remove_effect(candidate);
	}
}

}

void end_phase_effects(field* duel, uint32_t phase) asm("__wrap__ZN5field11reset_phaseEj");
void end_chain_effects(field* duel) asm("__wrap__ZN5field11reset_chainEv");
void original_reset_chain(field* duel) asm("__real__ZN5field11reset_chainEv");

void end_phase_effects(field* duel, uint32_t phase) {
	remove_ended(duel, duel->effects.pheff, [phase](effect* candidate) { return candidate->reset(phase, RESET_PHASE); });
}

void end_chain_effects(field* duel) {
	remove_ended(duel, duel->effects.cheff, [](effect*) { return true; });
	original_reset_chain(duel);
}
