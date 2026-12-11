# Milestone 2 test program 2: 1-D convolution with mac, no nops.
# y[n] = x[n]*h[0] + x[n+1]*h[1] + x[n+2]*h[2] + x[n+3]*h[3], n = 0..4
# dmem is preloaded from conv_dmem.hex: x[0..7] = 1..8 at 0..28, h[0..3] = 2, 1, 3, -1 at 32..44
# expected: dmem[16..20] (bytes 64..80) = 9, 14, 19, 24, 29
#           $s0=20 $s1=20 $s2=29 $s3=84 $s4=2 $s5=1 $s6=3 $s7=-1 $t0=5 $t1=6 $t2=7 $t3=8 $t7=29, ACC=29
# expected cycles: 7 + 4*13 + 12 + 1 = 72 instructions executed, 10 stalls + 5 flushes, 72+4+15 = 91 cycles

        lw   $s4, 32($0)        # 0x00  $s4 = h[0] = 2
        lw   $s5, 36($0)        # 0x04  $s5 = h[1] = 1
        lw   $s6, 40($0)        # 0x08  $s6 = h[2] = 3
        lw   $s7, 44($0)        # 0x0C  $s7 = h[3] = -1
        addi $s0, $0, 0         # 0x10  $s0 = x pointer = 0
        addi $s1, $0, 20        # 0x14  $s1 = end of the x pointer (5 outputs * 4)
        addi $s3, $0, 64        # 0x18  $s3 = y pointer = 64
loop:   lw   $t0, 0($s0)        # 0x1C  $t0 = x[n]
        lw   $t1, 4($s0)        # 0x20  $t1 = x[n+1]
        mac  $0, $t0, $s4, 0    # 0x24  ACC = x[n]*h[0]           $t0 from lw 2 before: ForwardAE = 01, 0 stalls
        mac  $0, $t1, $s5, 1    # 0x28  ACC += x[n+1]*h[1]        $t1 from lw 2 before: ForwardAE = 01; mac -> mac 0 stalls
        lw   $t2, 8($s0)        # 0x2C  $t2 = x[n+2]
        mac  $0, $t2, $s6, 1    # 0x30  ACC += x[n+2]*h[2]        lw -> mac on $t2: 1 stall, then ForwardAE = 01
        lw   $t3, 12($s0)       # 0x34  $t3 = x[n+3]
        mac  $s2, $t3, $s7, 1   # 0x38  $s2 = ACC += x[n+3]*h[3]  lw -> mac on $t3: 1 stall, then ForwardAE = 01
        sw   $s2, 0($s3)        # 0x3C  y[n] = $s2                mac -> sw on $s2: ForwardBE = 10, 0 stalls
        addi $s0, $s0, 4        # 0x40  x pointer += 4
        addi $s3, $s3, 4        # 0x44  y pointer += 4
        beq  $s0, $s1, done     # 0x48  taken after 5 outputs     $s0 from addi 2 before: ForwardAD = 1, 0 stalls
        j    loop               # 0x4C  -> 0x1C (4 times)         j in ID: 1 flushed instruction
done:   addi $t7, $s2, 0        # 0x50  $t7 = y[4] = 29           (the taken beq flushes the j once)
