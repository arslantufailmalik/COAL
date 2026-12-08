# ============================================================
# Extended Electricity Bill Calculator in MIPS Assembly
# Final / Terminal Project
# Students: Arslan Tufail (39) & Muhammad Saad uz Zaman Khan (65)
# Features:
#   - Consumer Name + ID
#   - Previous + Current Reading
#   - Late Payment Surcharge 5%
#   - Industrial category
#   - Slab rates shown with each slab
# Runs on QtSpim
# ============================================================

.data
    welcome:        .asciiz "\n===== EXTENDED ELECTRICITY BILL CALCULATOR =====\n"

    prompt_name:    .asciiz "Enter Consumer Name: "
    prompt_id:      .asciiz "Enter Consumer ID: "

    menu:           .asciiz "Select Consumer Type:\n1. Domestic\n2. Commercial\n3. Industrial\n4. Exit\nEnter choice: "

    prompt_prev:    .asciiz "Enter Previous Meter Reading: "
    prompt_curr:    .asciiz "Enter Current Meter Reading: "

    prompt_late:    .asciiz "Apply Late Payment Surcharge 5%?\n1. Yes\n2. No\nEnter choice: "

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

    # Slab labels with rate placeholder style
    label_s1a:      .asciiz "Slab 0-100 (Rate "
    label_s2a:      .asciiz "Slab 101-200 (Rate "
    label_s3a:      .asciiz "Slab 201-300 (Rate "
    label_s4a:      .asciiz "Slab Above 300 (Rate "
    label_s_mid:    .asciiz ") : Rs. "

    label_energy:   .asciiz "Energy Charges    : Rs. "
    label_gst:      .asciiz "GST (17%)         : Rs. "
    label_fixed:    .asciiz "Fixed Charges     : Rs. "
    label_late:     .asciiz "Late Surcharge 5% : Rs. "
    separator:      .asciiz "---------------------------------------------\n"
    label_total:    .asciiz "TOTAL PAYABLE     : Rs. "
    bill_footer:    .asciiz "=============================================\n"

    newline:        .asciiz "\n"
    continue_msg:   .asciiz "\n1. Calculate Another Bill   2. Exit\nEnter choice: "
    invalid_msg:    .asciiz "Invalid choice! Please try again.\n"
    invalid_neg:    .asciiz "Value cannot be negative! Try again.\n"
    invalid_read:   .asciiz "Current reading must be >= Previous reading!\n"

    name_buf:       .space 64

    # Memory storage
    mem_id:         .word 0
    mem_type:       .word 0
    mem_prev:       .word 0
    mem_curr:       .word 0
    mem_units:      .word 0
    mem_s1:         .word 0
    mem_s2:         .word 0
    mem_s3:         .word 0
    mem_s4:         .word 0
    mem_r1:         .word 0
    mem_r2:         .word 0
    mem_r3:         .word 0
    mem_r4:         .word 0
    mem_energy:     .word 0
    mem_gst:        .word 0
    mem_fixed:      .word 0
    mem_sur:        .word 0
    mem_total:      .word 0
    mem_late:       .word 0

    # Rates
    dom_rate1:      .word 8
    dom_rate2:      .word 12
    dom_rate3:      .word 16
    dom_rate4:      .word 20

    com_rate1:      .word 15
    com_rate2:      .word 18
    com_rate3:      .word 22
    com_rate4:      .word 28

    ind_rate1:      .word 20
    ind_rate2:      .word 25
    ind_rate3:      .word 30
    ind_rate4:      .word 35

    fixed_charges:  .word 150
    gst_percent:    .word 17

.text
.globl main

main:
    li $v0, 4
    la $a0, welcome
    syscall

menu_loop:
    # Name
    li $v0, 4
    la $a0, prompt_name
    syscall
    li $v0, 8  #Read string into a buffer.
    la $a0, name_buf
    li $a1, 63
    syscall
    la $t0, name_buf
rm_nl:
    lb $t1, 0($t0)
    beqz $t1, name_ok
    beq $t1, 10, put_null
    addi $t0, $t0, 1
    j rm_nl
put_null:
    sb $zero, 0($t0)
name_ok:

    # ID
    li $v0, 4
    la $a0, prompt_id
    syscall
    li $v0, 5 #Read integer.
    syscall
    sw $v0, mem_id

    # Type
type_menu:
    li $v0, 4
    la $a0, menu
    syscall
    li $v0, 5 #Read integer.
    syscall
    move $t0, $v0
    beq $t0, 1, set_dom
    beq $t0, 2, set_com
    beq $t0, 3, set_ind
    beq $t0, 4, exit_program
    li $v0, 4
    la $a0, invalid_msg
    syscall
    j type_menu

set_dom:
    li $t0, 1
    sw $t0, mem_type
    j get_prev
set_com:
    li $t0, 2
    sw $t0, mem_type
    j get_prev
set_ind:
    li $t0, 3
    sw $t0, mem_type
    j get_prev

    # Previous
get_prev:
    li $v0, 4
    la $a0, prompt_prev
    syscall
    li $v0, 5
    syscall
    move $t0, $v0
    bltz $t0, neg_prev
    sw $t0, mem_prev
    j get_curr
neg_prev:
    li $v0, 4
    la $a0, invalid_neg
    syscall
    j get_prev

    # Current
get_curr:
    li $v0, 4
    la $a0, prompt_curr
    syscall
    li $v0, 5
    syscall
    move $t1, $v0
    bltz $t1, neg_curr
    lw $t0, mem_prev
    blt $t1, $t0, read_err
    sw $t1, mem_curr
    sub $t2, $t1, $t0
    sw $t2, mem_units
    j ask_late
neg_curr:
    li $v0, 4
    la $a0, invalid_neg
    syscall
    j get_curr
read_err:
    li $v0, 4
    la $a0, invalid_read
    syscall
    j get_prev

    # Late
ask_late:
    li $v0, 4
    la $a0, prompt_late
    syscall
    li $v0, 5
    syscall
    beq $v0, 1, late_yes
    beq $v0, 2, late_no
    li $v0, 4
    la $a0, invalid_msg
    syscall
    j ask_late
late_yes:
    li $t0, 1
    sw $t0, mem_late
    j calculate_bill
late_no:
    li $t0, 0
    sw $t0, mem_late
    j calculate_bill

# ============================================================
# CALCULATE
# ============================================================
calculate_bill:
    lw $t9, mem_type
    lw $t8, mem_units

    beq $t9, 1, load_dom
    beq $t9, 2, load_com
    lw $t1, ind_rate1
    lw $t2, ind_rate2
    lw $t3, ind_rate3
    lw $t4, ind_rate4
    j start_slabs
load_dom:
    lw $t1, dom_rate1
    lw $t2, dom_rate2
    lw $t3, dom_rate3
    lw $t4, dom_rate4
    j start_slabs
load_com:
    lw $t1, com_rate1
    lw $t2, com_rate2
    lw $t3, com_rate3
    lw $t4, com_rate4

start_slabs:
    # Save rates for printing
    sw $t1, mem_r1
    sw $t2, mem_r2
    sw $t3, mem_r3
    sw $t4, mem_r4

    move $t0, $t8
    li $s1, 0
    li $s2, 0
    li $s3, 0
    li $s4, 0

    ble $t0, 100, only_s1
    mul $s1, $t1, 100
    addi $t0, $t0, -100
    j slab2
only_s1:
    mul $s1, $t1, $t0
    j energy_done

slab2:
    ble $t0, 100, only_s2
    mul $s2, $t2, 100
    addi $t0, $t0, -100
    j slab3
only_s2:
    mul $s2, $t2, $t0
    j energy_done

slab3:
    ble $t0, 100, only_s3
    mul $s3, $t3, 100
    addi $t0, $t0, -100
    j slab4
only_s3:
    mul $s3, $t3, $t0
    j energy_done

slab4:
    mul $s4, $t4, $t0

energy_done:
    sw $s1, mem_s1
    sw $s2, mem_s2
    sw $s3, mem_s3
    sw $s4, mem_s4

    add $t5, $s1, $s2
    add $t5, $t5, $s3
    add $t5, $t5, $s4
    sw $t5, mem_energy

    lw $t0, gst_percent
    mul $t1, $t5, $t0
    li $t0, 100
    div $t1, $t0
    mflo $t6
    sw $t6, mem_gst

    lw $t7, fixed_charges
    sw $t7, mem_fixed

    add $t0, $t5, $t6
    add $t0, $t0, $t7

    li $t1, 0
    lw $t2, mem_late
    beqz $t2, no_surcharge
    li $t3, 5
    mul $t4, $t0, $t3
    li $t3, 100
    div $t4, $t3
    mflo $t1
no_surcharge:
    sw $t1, mem_sur
    add $t0, $t0, $t1
    sw $t0, mem_total

    jal print_bill
    j ask_continue

# ============================================================
# PRINT BILL (with rates)
# ============================================================
print_bill:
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
    lw $a0, mem_id
    syscall
    li $v0, 4
    la $a0, newline
    syscall

    # Type
    li $v0, 4
    la $a0, label_type
    syscall
    lw $t0, mem_type
    beq $t0, 1, print_dom
    beq $t0, 2, print_com
    li $v0, 4
    la $a0, type_ind
    syscall
    j print_readings
print_dom:
    li $v0, 4
    la $a0, type_dom
    syscall
    j print_readings
print_com:
    li $v0, 4
    la $a0, type_com
    syscall

print_readings:
    li $v0, 4
    la $a0, label_prev
    syscall
    li $v0, 1
    lw $a0, mem_prev
    syscall
    li $v0, 4
    la $a0, newline
    syscall

    li $v0, 4
    la $a0, label_curr
    syscall
    li $v0, 1
    lw $a0, mem_curr
    syscall
    li $v0, 4
    la $a0, newline
    syscall

    li $v0, 4
    la $a0, label_units
    syscall
    li $v0, 1
    lw $a0, mem_units
    syscall
    li $v0, 4
    la $a0, newline
    syscall

    li $v0, 4
    la $a0, separator
    syscall

    # ---- Slab 1 with rate ----
    li $v0, 4
    la $a0, label_s1a
    syscall
    li $v0, 1
    lw $a0, mem_r1
    syscall
    li $v0, 4
    la $a0, label_s_mid
    syscall
    li $v0, 1
    lw $a0, mem_s1
    syscall
    li $v0, 4
    la $a0, newline
    syscall

    # ---- Slab 2 with rate ----
    li $v0, 4
    la $a0, label_s2a
    syscall
    li $v0, 1
    lw $a0, mem_r2
    syscall
    li $v0, 4
    la $a0, label_s_mid
    syscall
    li $v0, 1
    lw $a0, mem_s2
    syscall
    li $v0, 4
    la $a0, newline
    syscall

    # ---- Slab 3 with rate ----
    li $v0, 4
    la $a0, label_s3a
    syscall
    li $v0, 1
    lw $a0, mem_r3
    syscall
    li $v0, 4
    la $a0, label_s_mid
    syscall
    li $v0, 1
    lw $a0, mem_s3
    syscall
    li $v0, 4
    la $a0, newline
    syscall

    # ---- Slab 4 with rate ----
    li $v0, 4
    la $a0, label_s4a
    syscall
    li $v0, 1
    lw $a0, mem_r4
    syscall
    li $v0, 4
    la $a0, label_s_mid
    syscall
    li $v0, 1
    lw $a0, mem_s4
    syscall
    li $v0, 4
    la $a0, newline
    syscall

    # Energy
    li $v0, 4
    la $a0, label_energy
    syscall
    li $v0, 1
    lw $a0, mem_energy
    syscall
    li $v0, 4
    la $a0, newline
    syscall

    # GST
    li $v0, 4
    la $a0, label_gst
    syscall
    li $v0, 1
    lw $a0, mem_gst
    syscall
    li $v0, 4
    la $a0, newline
    syscall

    # Fixed
    li $v0, 4
    la $a0, label_fixed
    syscall
    li $v0, 1
    lw $a0, mem_fixed
    syscall
    li $v0, 4
    la $a0, newline
    syscall

    # Late
    lw $t0, mem_late
    beqz $t0, skip_late
    li $v0, 4
    la $a0, label_late
    syscall
    li $v0, 1
    lw $a0, mem_sur
    syscall
    li $v0, 4
    la $a0, newline
    syscall
skip_late:

    li $v0, 4
    la $a0, separator
    syscall

    # Total
    li $v0, 4
    la $a0, label_total
    syscall
    li $v0, 1
    lw $a0, mem_total
    syscall
    li $v0, 4
    la $a0, newline
    syscall

    li $v0, 4
    la $a0, bill_footer
    syscall
    jr $ra

# ============================================================
ask_continue:
    li $v0, 4
    la $a0, continue_msg
    syscall
    li $v0, 5
    syscall
    beq $v0, 1, menu_loop

exit_program:
    li $v0, 10
    syscall
