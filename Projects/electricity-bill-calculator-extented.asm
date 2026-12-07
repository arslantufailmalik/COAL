# ============================================================
# Extended Electricity Bill Calculator in MIPS Assembly
# Final Semester Project
# Students: Arslan Tufail (39) & Muhammad Saad uz Zaman Khan (65)
# Features:
#   - Consumer Name & ID
#   - Previous + Current Meter Reading (auto units)
#   - 3 Categories: Domestic, Commercial, Industrial
#   - Late Payment Surcharge 5%
#   - Detailed professional bill
# Runs on QtSpim
# ============================================================

.data
    # ========== Messages ==========
    welcome:        .asciiz "\n===== EXTENDED ELECTRICITY BILL CALCULATOR =====\n"
    
    prompt_name:    .asciiz "Enter Consumer Name: "
    prompt_id:      .asciiz "Enter Consumer ID (number): "
    
    menu_type:      .asciiz "\nSelect Consumer Type:\n1. Domestic\n2. Commercial\n3. Industrial\nEnter choice: "
    
    prompt_prev:    .asciiz "Enter Previous Meter Reading: "
    prompt_curr:    .asciiz "Enter Current Meter Reading: "
    
    prompt_late:    .asciiz "Apply Late Payment Surcharge 5%?\n1. Yes\n2. No\nEnter choice: "
    
    # Bill labels
    bill_header:    .asciiz "\n============== ELECTRICITY BILL ==============\n"
    label_name:     .asciiz "Consumer Name     : "
    label_id:       .asciiz "Consumer ID       : "
    label_type:     .asciiz "Consumer Type     : "
    type_dom:       .asciiz "Domestic\n"
    type_com:       .asciiz "Commercial\n"
    type_ind:       .asciiz "Industrial\n"
    
    label_prev:     .asciiz "Previous Reading  : "
    label_curr:     .asciiz "Current Reading   : "
    label_units:    .asciiz "Units Consumed    : "
    
    label_slab1:    .asciiz "Slab 0-100        : Rs. "
    label_slab2:    .asciiz "Slab 101-200      : Rs. "
    label_slab3:    .asciiz "Slab 201-300      : Rs. "
    label_slab4:    .asciiz "Slab Above 300    : Rs. "
    
    label_energy:   .asciiz "Energy Charges    : Rs. "
    label_gst:      .asciiz "GST (17%)         : Rs. "
    label_fixed:    .asciiz "Fixed Charges     : Rs. "
    label_late:     .asciiz "Late Surcharge 5% : Rs. "
    separator:      .asciiz "---------------------------------------------\n"
    label_total:    .asciiz "TOTAL PAYABLE     : Rs. "
    bill_footer:    .asciiz "=============================================\n"
    
    newline:        .asciiz "\n"
    continue_msg:   .asciiz "\n1. Generate Another Bill   2. Exit\nEnter choice: "
    invalid_msg:    .asciiz "Invalid choice! Try again.\n"
    invalid_reading:.asciiz "Error: Current reading must be >= Previous reading!\n"
    invalid_neg:    .asciiz "Error: Value cannot be negative!\n"
    
    # Buffers
    name_buf:       .space 64
    
    # Rates - Domestic
    dom_r1:         .word 8
    dom_r2:         .word 12
    dom_r3:         .word 16
    dom_r4:         .word 20
    
    # Rates - Commercial
    com_r1:         .word 15
    com_r2:         .word 18
    com_r3:         .word 22
    com_r4:         .word 28
    
    # Rates - Industrial
    ind_r1:         .word 20
    ind_r2:         .word 25
    ind_r3:         .word 30
    ind_r4:         .word 35
    
    fixed_charges:  .word 150
    gst_percent:    .word 17

.text
.globl main

# ============================================================
# MAIN
# ============================================================
main:
    li $v0, 4
    la $a0, welcome
    syscall

main_loop:
    # ----- 1. Get Consumer Name -----
    li $v0, 4
    la $a0, prompt_name
    syscall
    
    li $v0, 8                   # read string
    la $a0, name_buf
    li $a1, 64
    syscall
    
    # Remove trailing newline from name
    la $t0, name_buf
remove_nl:
    lb $t1, 0($t0)
    beqz $t1, name_done
    beq $t1, 10, replace_nl      # newline?
    addi $t0, $t0, 1
    j remove_nl
replace_nl:
    sb $zero, 0($t0)
name_done:

    # ----- 2. Get Consumer ID -----
    li $v0, 4
    la $a0, prompt_id
    syscall
    li $v0, 5
    syscall
    move $s6, $v0               # $s6 = Consumer ID

    # ----- 3. Select Consumer Type -----
type_menu:
    li $v0, 4
    la $a0, menu_type
    syscall
    li $v0, 5
    syscall
    move $s7, $v0               # $s7 = type (1/2/3)
    
    blt $s7, 1, type_error
    bgt $s7, 3, type_error
    j get_readings

type_error:
    li $v0, 4
    la $a0, invalid_msg
    syscall
    j type_menu

# ----- 4. Get Meter Readings -----
get_readings:
    # Previous Reading
    li $v0, 4
    la $a0, prompt_prev
    syscall
    li $v0, 5
    syscall
    move $s0, $v0               # $s0 = previous
    
    bltz $s0, neg_error1
    j get_current

neg_error1:
    li $v0, 4
    la $a0, invalid_neg
    syscall
    j get_readings

get_current:
    li $v0, 4
    la $a0, prompt_curr
    syscall
    li $v0, 5
    syscall
    move $s1, $v0               # $s1 = current
    
    bltz $s1, neg_error2
    blt $s1, $s0, reading_error   # current < previous?
    
    sub $s2, $s1, $s0           # $s2 = units = current - previous
    j ask_surcharge

neg_error2:
    li $v0, 4
    la $a0, invalid_neg
    syscall
    j get_current

reading_error:
    li $v0, 4
    la $a0, invalid_reading
    syscall
    j get_readings

# ----- 5. Late Payment Surcharge? -----
ask_surcharge:
    li $v0, 4
    la $a0, prompt_late
    syscall
    li $v0, 5
    syscall
    move $s5, $v0               # $s5 = 1 (yes) or 2 (no)
    
    beq $s5, 1, calculate
    beq $s5, 2, calculate
    
    li $v0, 4
    la $a0, invalid_msg
    syscall
    j ask_surcharge

# ============================================================
# CALCULATE BILL
# ============================================================
calculate:
    # Clear slab amounts
    li $t5, 0                   # slab1
    li $t6, 0                   # slab2
    li $t7, 0                   # slab3
    li $t8, 0                   # slab4
    
    # Load rates according to type
    beq $s7, 1, load_dom
    beq $s7, 2, load_com
    # else industrial
    lw $a1, ind_r1
    lw $a2, ind_r2
    lw $a3, ind_r3
    lw $t0, ind_r4
    j do_slabs

load_dom:
    lw $a1, dom_r1
    lw $a2, dom_r2
    lw $a3, dom_r3
    lw $t0, dom_r4
    j do_slabs

load_com:
    lw $a1, com_r1
    lw $a2, com_r2
    lw $a3, com_r3
    lw $t0, com_r4

do_slabs:
    move $t1, $s2               # remaining units
    
    # Slab 1: 0-100
    ble $t1, 100, only_s1
    mul $t5, $a1, 100
    sub $t1, $t1, 100
    j s2
only_s1:
    mul $t5, $a1, $t1
    j energy_done

s2: # Slab 2: 101-200
    ble $t1, 100, only_s2
    mul $t6, $a2, 100
    sub $t1, $t1, 100
    j s3
only_s2:
    mul $t6, $a2, $t1
    j energy_done

s3: # Slab 3: 201-300
    ble $t1, 100, only_s3
    mul $t7, $a3, 100
    sub $t1, $t1, 100
    j s4
only_s3:
    mul $t7, $a3, $t1
    j energy_done

s4: # Slab 4: Above 300
    mul $t8, $t0, $t1

energy_done:
    # Total Energy
    add $s3, $t5, $t6
    add $s3, $s3, $t7
    add $s3, $s3, $t8           # $s3 = Energy Charges
    
    # GST = Energy * 17 / 100
    lw $t2, gst_percent
    mul $t3, $s3, $t2
    li $t4, 100
    div $t3, $t4
    mflo $s4                    # $s4 = GST
    
    # Fixed
    lw $t9, fixed_charges
    
    # Subtotal = Energy + GST + Fixed
    add $t3, $s3, $s4
    add $t3, $t3, $t9           # $t3 = subtotal
    
    # Late Surcharge?
    li $s8, 0                   # default surcharge = 0
    bne $s5, 1, no_surcharge
    
    # 5% of subtotal
    li $t2, 5
    mul $t4, $t3, $t2
    li $t2, 100
    div $t4, $t2
    mflo $s8                    # $s8 = surcharge amount

no_surcharge:
    # TOTAL = subtotal + surcharge
    add $s9, $t3, $s8           # $s9 = TOTAL PAYABLE
    
    # Save slab values for printing
    move $t5, $t5               # already in t5-t8
    # We need to keep them - they are still valid
    
    jal print_bill
    j ask_continue

# ============================================================
# PRINT BILL
# ============================================================
print_bill:
    # Header
    li $v0, 4
    la $a0, bill_header
    syscall
    
    # Name
    li $v0, 4
    la $a0, label_name
    syscall
    li $v0, 4
    la $a0, name_buf
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    
    # ID
    li $v0, 4
    la $a0, label_id
    syscall
    li $v0, 1
    move $a0, $s6
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    
    # Type
    li $v0, 4
    la $a0, label_type
    syscall
    beq $s7, 1, p_dom
    beq $s7, 2, p_com
    li $v0, 4
    la $a0, type_ind
    syscall
    j p_readings
p_dom:
    li $v0, 4
    la $a0, type_dom
    syscall
    j p_readings
p_com:
    li $v0, 4
    la $a0, type_com
    syscall

p_readings:
    # Previous
    li $v0, 4
    la $a0, label_prev
    syscall
    li $v0, 1
    move $a0, $s0
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    
    # Current
    li $v0, 4
    la $a0, label_curr
    syscall
    li $v0, 1
    move $a0, $s1
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    
    # Units
    li $v0, 4
    la $a0, label_units
    syscall
    li $v0, 1
    move $a0, $s2
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    
    # Separator
    li $v0, 4
    la $a0, separator
    syscall
    
    # Note: slab values were in $t5-$t8 but may be overwritten.
    # We recalculate quickly for display (simple approach)
    # For clean code we re-use the same logic briefly is complex.
    # Instead we print using saved energy and note slabs.
    # Better: we kept $t5-$t8 until here in original flow.
    # In this version they may be lost - so we print energy only
    # and show slab breakdown by re-computing quickly.
    
    # Re-compute slabs for display (safe)
    move $a0, $s2               # units
    move $a1, $s7               # type
    jal compute_slabs_for_print # returns nothing, prints slabs
    
    # Energy
    li $v0, 4
    la $a0, label_energy
    syscall
    li $v0, 1
    move $a0, $s3
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    
    # GST
    li $v0, 4
    la $a0, label_gst
    syscall
    li $v0, 1
    move $a0, $s4
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    
    # Fixed
    li $v0, 4
    la $a0, label_fixed
    syscall
    li $v0, 1
    lw $a0, fixed_charges
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    
    # Late Surcharge (only if applied)
    beqz $s8, skip_late_print
    li $v0, 4
    la $a0, label_late
    syscall
    li $v0, 1
    move $a0, $s8
    syscall
    li $v0, 4
    la $a0, newline
    syscall
skip_late_print:

    # Separator + Total
    li $v0, 4
    la $a0, separator
    syscall
    
    li $v0, 4
    la $a0, label_total
    syscall
    li $v0, 1
    move $a0, $s9
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    
    li $v0, 4
    la $a0, bill_footer
    syscall
    
    jr $ra

# ============================================================
# Helper: compute and print slab amounts
# $a0 = units, $a1 = type
# ============================================================
compute_slabs_for_print:
    # Load rates
    beq $a1, 1, cs_dom
    beq $a1, 2, cs_com
    lw $t1, ind_r1
    lw $t2, ind_r2
    lw $t3, ind_r3
    lw $t4, ind_r4
    j cs_start
cs_dom:
    lw $t1, dom_r1
    lw $t2, dom_r2
    lw $t3, dom_r3
    lw $t4, dom_r4
    j cs_start
cs_com:
    lw $t1, com_r1
    lw $t2, com_r2
    lw $t3, com_r3
    lw $t4, com_r4

cs_start:
    move $t0, $a0               # remaining
    li $t5, 0
    li $t6, 0
    li $t7, 0
    li $t8, 0
    
    ble $t0, 100, cs_only1
    mul $t5, $t1, 100
    sub $t0, $t0, 100
    j cs2
cs_only1:
    mul $t5, $t1, $t0
    j cs_print
cs2:
    ble $t0, 100, cs_only2
    mul $t6, $t2, 100
    sub $t0, $t0, 100
    j cs3
cs_only2:
    mul $t6, $t2, $t0
    j cs_print
cs3:
    ble $t0, 100, cs_only3
    mul $t7, $t3, 100
    sub $t0, $t0, 100
    j cs4
cs_only3:
    mul $t7, $t3, $t0
    j cs_print
cs4:
    mul $t8, $t4, $t0

cs_print:
    # Print slab1
    li $v0, 4
    la $a0, label_slab1
    syscall
    li $v0, 1
    move $a0, $t5
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    
    # slab2
    li $v0, 4
    la $a0, label_slab2
    syscall
    li $v0, 1
    move $a0, $t6
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    
    # slab3
    li $v0, 4
    la $a0, label_slab3
    syscall
    li $v0, 1
    move $a0, $t7
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    
    # slab4
    li $v0, 4
    la $a0, label_slab4
    syscall
    li $v0, 1
    move $a0, $t8
    syscall
    li $v0, 4
    la $a0, newline
    syscall
    
    jr $ra

# ============================================================
# Continue or Exit
# ============================================================
ask_continue:
    li $v0, 4
    la $a0, continue_msg
    syscall
    li $v0, 5
    syscall
    beq $v0, 1, main_loop

exit_program:
    li $v0, 10
    syscall
