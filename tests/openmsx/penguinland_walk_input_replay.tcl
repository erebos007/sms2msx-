# Normal startup and keyboard-only verification of source Penguin_WalkInput.
set throttle off
set speed 500
set f [open $::env(PROBE_OUT) w]
set saw_accel 0
set saw_full 0
set saw_run 0
proc sample_walk {} {
    global f saw_accel saw_full saw_run
    set vx [expr {[debug read memory $::env(PLAYER_VX_ADDR)] |
                  ([debug read memory [expr {$::env(PLAYER_VX_ADDR)+1}]] << 8)}]
    set x [expr {[debug read memory 0xD801]+8}]
    if {$vx == 0x0010} {set saw_accel 1}
    if {$vx == 0x0100} {set saw_full 1}
    if {[debug read memory $::env(RUN_FLAG_ADDR)] == 1} {set saw_run 1}
    puts $f "$x,$vx,[debug read memory $::env(RUN_COUNTER_ADDR)],[debug read memory $::env(RUN_FLAG_ADDR)],[debug read memory $::env(EGG_X_ADDR)]"
    after time 0.002 {sample_walk}
}
after time 11 {sample_walk}
after time 12 {keymatrixdown 8 128}
after time 16.5 {keymatrixup 8 128}
after time 18 {
    set vx [expr {[debug read memory $::env(PLAYER_VX_ADDR)] |
                  ([debug read memory [expr {$::env(PLAYER_VX_ADDR)+1}]] << 8)}]
    set x [expr {[debug read memory 0xD801]+8}]
    set egg [debug read memory $::env(EGG_X_ADDR)]
    if {!$saw_accel || !$saw_full || !$saw_run || $vx != 0 ||
        $x < 210 || $egg < 220} {
        set c67 [debug read memory [expr {$::env(CLASS_ADDR)+8*32+17}]]
        set c79 [debug read memory [expr {$::env(CLASS_ADDR)+9*32+17}]]
        puts stderr "WalkInput failed: accel=$saw_accel full=$saw_full run=$saw_run vx=$vx x=$x egg=$egg classes=$c67/$c79"
        exit 1
    }
    close $f
    exit
}
