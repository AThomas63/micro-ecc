# RISC-V QEMU test harness (fw-m5001 / xPack riscv-none-elf-gcc toolchain)
#
# Usage:
#   make -C test/riscv              # build all test ELFs
#   make -C test/riscv run          # run under QEMU (GDB-verified pass/fail)
#   make -C test/riscv run-qemu     # run under QEMU only (exit code unreliable)
#   make -C test/riscv clean

RISCV_TC_XPACK ?= /usr/lib/xpack-riscv-none-elf-gcc-14.3.0-1
RISCV_TC ?= $(RISCV_TC_XPACK)

ifneq ($(wildcard $(RISCV_TC_XPACK)),)
  RISCV_TC := $(RISCV_TC_XPACK)
endif

CC := $(RISCV_TC)/bin/riscv-none-elf-gcc
GDB := $(RISCV_TC)/bin/riscv-none-elf-gdb
OBJCOPY := $(RISCV_TC)/bin/riscv-none-elf-objcopy

ROOT := ../..
BUILD := build
CRT0_SRC := $(RISCV_TC)/riscv-none-elf/lib/rv32iac/ilp32/crt0.o
CRT0_WRAP := $(BUILD)/crt0_wrap.o

ARCH_FLAGS := -mabi=ilp32 -march=rv32imac_zicsr_zifencei -mcmodel=medany
CFLAGS := -std=gnu99 -Wall -O2 -g $(ARCH_FLAGS) -I$(ROOT) -nostartfiles
LDFLAGS := $(ARCH_FLAGS) --specs=semihost.specs -T virt.ld $(CRT0_WRAP)

TESTS := public_key_test_vectors ecdsa_test_vectors test_compute \
         test_ecdh test_ecdsa test_compress

QEMU := qemu-system-riscv32 -machine virt -cpu rv32 -bios none -display none -semihosting

.PHONY: all clean run run-qemu $(TESTS)

all: $(addprefix $(BUILD)/,$(addsuffix .elf,$(TESTS)))

$(BUILD):
	mkdir -p $(BUILD)

$(CRT0_WRAP): $(CRT0_SRC) | $(BUILD)
	$(OBJCOPY) --redefine-sym _start=_start_crt0 $< $@

define BUILD_TEST
$(BUILD)/$(1).elf: $(ROOT)/test/$(1).c $(ROOT)/uECC.c test_rng.c start.S virt.ld $(CRT0_WRAP) | $(BUILD)
	$$(CC) $$(CFLAGS) start.S $(ROOT)/test/$(1).c $(ROOT)/uECC.c test_rng.c \
		-o $$@ $$(LDFLAGS)
endef

$(foreach t,$(TESTS),$(eval $(call BUILD_TEST,$(t))))

run-qemu: all
	@pass=0; fail=0; \
	for name in $(TESTS); do \
	  elf="$(BUILD)/$$name.elf"; \
	  echo "=== QEMU $$name ==="; \
	  if $(QEMU) -kernel "$$elf"; then \
	    echo "$$name | PASS (qemu exit 0)"; pass=$$((pass+1)); \
	  else \
	    echo "$$name | FAIL (qemu exit $$?)"; fail=$$((fail+1)); \
	  fi; \
	done; \
	echo "PASS=$$pass FAIL=$$fail"; \
	test $$fail -eq 0

run: all
	@pass=0; fail=0; \
	for name in $(TESTS); do \
	  elf="$(BUILD)/$$name.elf"; \
	  log="$(BUILD)/$$name.gdb.txt"; \
	  echo "=== GDB $$name ==="; \
	  pkill -f "qemu-system-riscv32.*$$name.elf" 2>/dev/null || true; \
	  sleep 0.2; \
	  $(QEMU) -kernel "$$elf" -gdb tcp::1234 -S & \
	  qpid=$$!; sleep 0.5; \
	  $(GDB) -batch -ex "target remote :1234" -ex "set remotetimeout 600" \
	    -ex "break exit" -ex "continue" -ex "info registers a0" \
	    "$$elf" > "$$log" 2>&1 || true; \
	  kill $$qpid 2>/dev/null || true; wait $$qpid 2>/dev/null || true; \
	  rc=$$(grep -oP 'a0\s+\K0x[0-9a-f]+' "$$log" | tail -1 || true); \
	  if [ -z "$$rc" ]; then \
	    echo "$$name | UNKNOWN"; fail=$$((fail+1)); \
	  elif [ $$((rc)) -eq 0 ]; then \
	    echo "$$name | PASS | main_return=0"; pass=$$((pass+1)); \
	  else \
	    echo "$$name | FAIL | main_return=$$((rc))"; fail=$$((fail+1)); \
	  fi; \
	done; \
	echo "PASS=$$pass FAIL=$$fail"; \
	test $$fail -eq 0

clean:
	rm -rf $(BUILD)
