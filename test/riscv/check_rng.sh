#!/bin/bash
set -euo pipefail
export PATH=/usr/lib/xpack-riscv-none-elf-gcc-14.3.0-1/bin:$PATH
ELF="/home/andrew-thomas/micro-ecc/test/riscv/build/test_ecdh.elf"

pkill -f qemu-system-riscv32 2>/dev/null || true
sleep 0.2
qemu-system-riscv32 -machine virt -cpu rv32 -bios none -display none -semihosting \
  -kernel "$ELF" -gdb tcp::1234 -S &
QPID=$!
sleep 0.5

riscv-none-elf-gdb -batch \
  -ex "target remote :1234" \
  -ex "break main" \
  -ex "continue" \
  -ex "print uECC_get_rng()" \
  -ex "break uECC_make_key" \
  -ex "continue" \
  -ex "finish" \
  -ex "print \$a0" \
  "$ELF" > /home/andrew-thomas/micro-ecc/test/riscv/build/rng_check.txt 2>&1

kill $QPID 2>/dev/null || true
cat /home/andrew-thomas/micro-ecc/test/riscv/build/rng_check.txt
