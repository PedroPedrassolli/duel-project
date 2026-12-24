#include <sys/mman.h>
#include <cstddef>
#include <cstdlib>
#include <cstring>
#include <new>

extern "C" {
void* __real_malloc(size_t);
void* __real_calloc(size_t, size_t);
void* __real_realloc(void*, size_t);
void __real_free(void*);
}

namespace {

constexpr size_t STEP = 16;
constexpr size_t SMALL_KINDS = 64;
constexpr size_t KINDS = SMALL_KINDS + 24;

struct Arena {
	size_t capacity;
	size_t used;
	void* saved;
	void* free_blocks[KINDS];
};

struct alignas(STEP) Header {
	size_t kind;
};

thread_local Arena* active = nullptr;

size_t kind_for(size_t size) {
	if(size <= STEP * SMALL_KINDS)
		return size == 0 ? 0 : (size - 1) / STEP;
	size_t kind = SMALL_KINDS;
	while(size > (STEP * SMALL_KINDS * 2) << (kind - SMALL_KINDS))
		++kind;
	return kind;
}

size_t size_of(size_t kind) {
	return kind < SMALL_KINDS ? (kind + 1) * STEP : (STEP * SMALL_KINDS * 2) << (kind - SMALL_KINDS);
}

bool owns(void* block) {
	char* start = reinterpret_cast<char*>(active);
	return active && block >= start && block < start + active->capacity;
}

void* take(size_t size) {
	size_t kind = kind_for(size);
	if(kind >= KINDS)
		return nullptr;
	if(void* block = active->free_blocks[kind]) {
		std::memcpy(&active->free_blocks[kind], block, sizeof(void*));
		return block;
	}
	size_t total = sizeof(Header) + size_of(kind);
	if(active->used + total > active->capacity)
		return nullptr;
	auto header = reinterpret_cast<Header*>(reinterpret_cast<char*>(active) + active->used);
	active->used += total;
	header->kind = kind;
	return header + 1;
}

void give_back(void* block) {
	size_t kind = (static_cast<Header*>(block) - 1)->kind;
	std::memcpy(block, &active->free_blocks[kind], sizeof(void*));
	active->free_blocks[kind] = block;
}

}

extern "C" {

void* __wrap_malloc(size_t size) {
	return active ? take(size) : __real_malloc(size);
}

void __wrap_free(void* block) {
	if(owns(block))
		give_back(block);
	else
		__real_free(block);
}

void* __wrap_calloc(size_t count, size_t size) {
	if(!active)
		return __real_calloc(count, size);
	void* block = take(count * size);
	return block ? std::memset(block, 0, count * size) : nullptr;
}

void* __wrap_realloc(void* block, size_t size) {
	if(!active || (block && !owns(block)))
		return __real_realloc(block, size);
	if(!block)
		return take(size);
	size_t old_size = size_of((static_cast<Header*>(block) - 1)->kind);
	if(size <= old_size && size > old_size / 2)
		return block;
	void* moved = take(size);
	if(moved) {
		std::memcpy(moved, block, size < old_size ? size : old_size);
		give_back(block);
	}
	return moved;
}

int arena_open(size_t capacity) {
	void* block = mmap(nullptr, capacity, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
	if(active || block == MAP_FAILED)
		return 0;
	active = static_cast<Arena*>(block);
	active->capacity = capacity;
	active->used = (sizeof(Arena) + STEP - 1) / STEP * STEP;
	return 1;
}

size_t arena_save() {
	__real_free(active->saved);
	size_t used = active->used;
	void* copy = __real_malloc(used);
	active->saved = copy;
	std::memcpy(copy, active, used);
	return used;
}

void arena_rewind() {
	std::memcpy(active, active->saved, static_cast<Arena*>(active->saved)->used);
}

void arena_close() {
	__real_free(active->saved);
	munmap(active, active->capacity);
	active = nullptr;
}

}

void* operator new(size_t size) {
	void* block = __wrap_malloc(size);
	if(!block)
		throw std::bad_alloc();
	return block;
}

void operator delete(void* block) noexcept {
	__wrap_free(block);
}

void operator delete(void* block, size_t) noexcept {
	__wrap_free(block);
}
