/* Ephemeral RNG for bare-metal QEMU runs (no OS /dev/urandom). */
#include "uECC.h"
#include <stdint.h>

static uint64_t rng_state = 0xC0FFEE42DEADBEEFULL;

static int test_rng(uint8_t *dest, unsigned size) {
    for (unsigned i = 0; i < size; ++i) {
        rng_state ^= rng_state >> 12;
        rng_state ^= rng_state << 25;
        rng_state ^= rng_state >> 27;
        dest[i] = (uint8_t)(rng_state * 0x2545F4914F6CDD1DULL >> 56);
    }
    return 1;
}

__attribute__((constructor)) static void init_rng(void) {
    uECC_set_rng(test_rng);
}

/* Explicit init for environments where .init_array is not walked. */
void test_riscv_init(void) {
    uECC_set_rng(test_rng);
}
