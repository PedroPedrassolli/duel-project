#include "card.h"
#include "field.h"

namespace {

bool equip_goes_instead(const card* monster) {
	constexpr uint32_t IN_ITS_PLACE = REASON_DESTROY | REASON_REPLACE;
	for(const card* equip : monster->equiping_cards) {
		if((equip->current.reason & IN_ITS_PLACE) == IN_ITS_PLACE)
			return true;
	}
	return false;
}

}

void find_self_destroyed(field* duel) asm("__wrap__ZN5field23adjust_self_destroy_setEv");
void original_find_self_destroyed(field* duel) asm("__real__ZN5field23adjust_self_destroy_setEv");

void find_self_destroyed(field* duel) {
	original_find_self_destroyed(duel);
	card_set& found = duel->core.self_destroy_set;
	for(auto monster = found.begin(); monster != found.end();)
		monster = equip_goes_instead(*monster) ? found.erase(monster) : std::next(monster);
}
