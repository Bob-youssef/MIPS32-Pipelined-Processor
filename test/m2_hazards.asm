# Milestone 2 test program 1 (hazards), no nops: the hazard unit handles every dependency.
# covers RAW 1/2/3 apart, store data, load-use, beq after ALU (1 and 2 apart),
# beq after lw (right after and 1 apart), taken beq, j, mac -> mac and mac -> add.
# (lw -> mac and mac -> sw are covered by m2_conv)
# expected: $t0=5 $t1=15 $t2=20 $t3=10 $t4=20 $t5=25 $t6=25 $s0=5 $s1=7 $s2=20 $s3=20
#           $s4=1 $s5=110 $s6=115 $s7=0 (every addi $s7 is flushed), ACC=110, dmem[0]=20
# expected cycles: 21 instructions executed, 5 stalls + 5 flushes, 21+4+10 = 35 cycles

        addi $t0, $0, 5         # 0x00  $t0 = 5
        addi $t1, $t0, 10       # 0x04  $t1 = 15     RAW 1 apart on $t0: ForwardAE = 10
        add  $t2, $t0, $t1      # 0x08  $t2 = 20     RAW 2 apart on $t0: ForwardAE = 01, RAW 1 apart on $t1: ForwardBE = 10
        sw   $t2, 0($0)         # 0x0C  mem[0] = 20  store data $t2 1 apart: ForwardBE = 10 into WriteDataE
        sub  $t3, $t1, $t0      # 0x10  $t3 = 10     RAW 3 apart on $t1: register file writes on negedge, read in ID
        lw   $t4, 0($0)         # 0x14  $t4 = 20
        add  $t5, $t4, $t0      # 0x18  $t5 = 25     load-use on $t4: 1 stall, then ForwardAE = 01
        addi $t6, $0, 25        # 0x1C  $t6 = 25
        beq  $t6, $t5, L1       # 0x20  taken        beq after ALU on $t6: 1 stall, then ForwardAD = 1 ($t5 read after WB)
        addi $s7, $0, 999       # 0x24  flushed
L1:     addi $s0, $0, 5         # 0x28  $s0 = 5
        addi $s1, $0, 7         # 0x2C  $s1 = 7
        beq  $s0, $t0, L2       # 0x30  taken        beq with ALU 2 before on $s0: ForwardAD = 1, 0 stalls
        addi $s7, $0, 888       # 0x34  flushed
L2:     lw   $s2, 0($0)         # 0x38  $s2 = 20
        beq  $s2, $t2, L3       # 0x3C  taken        beq right after lw on $s2: 2 stalls
        addi $s7, $0, 777       # 0x40  flushed
L3:     lw   $s3, 0($0)         # 0x44  $s3 = 20
        addi $s4, $0, 1         # 0x48  $s4 = 1
        beq  $s3, $t2, L4       # 0x4C  taken        beq 1 instruction after lw on $s3: 1 stall
        addi $s7, $0, 666       # 0x50  flushed
L4:     j    L5                 # 0x54  -> 0x5C      j in ID: 1 flushed instruction
        addi $s7, $0, 555       # 0x58  flushed
L5:     mac  $s5, $t0, $t1, 0   # 0x5C  $s5 = ACC = 5*15 = 75 (new sum)
        mac  $s5, $t0, $s1, 1   # 0x60  $s5 = ACC = 75 + 5*7 = 110   mac -> mac: ACC is ready, 0 stalls
        add  $s6, $s5, $t0      # 0x64  $s6 = 115    mac -> add on $s5: ForwardAE = 10, 0 stalls
