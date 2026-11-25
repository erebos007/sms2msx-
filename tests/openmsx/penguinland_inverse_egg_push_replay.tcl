# Integrated ABI check for Egg_Roll 1590h. This debugger-positioned replay is
# a focused transition test; normal-start input-only replays remain acceptance.
set throttle off
set speed 500
set f [open $::env(PROBE_OUT) w]

proc write16 {address value} {
    debug write memory $address [expr {$value & 255}]
    debug write memory [expr {$address+1}] [expr {($value >> 8) & 255}]
}
proc write32 {address value} {
    write16 $address [expr {$value & 65535}]
    write16 [expr {$address+2}] [expr {($value >> 16) & 65535}]
}
proc read16 {address} {
    return [expr {[debug read memory $address] |
                  ([debug read memory [expr {$address+1}]] << 8)}]
}
proc read32 {address} {
    return [expr {[read16 $address] | ([read16 [expr {$address+2}]] << 16)}]
}

proc sample_inverse {} {
    global f
    set egg_x [expr {[read16 [expr {$::env(EGG_STRUCT_ADDR)+1}]] >> 8}]
    if {$egg_x < 184} {
        set player_fp [read32 $::env(PENGUIN_ADDR)]
        set player_x [expr {$player_fp >> 8}]
        set egg_vx [read16 $::env(EGG_VX_ADDR)]
        set overruns [read16 $::env(LINE_OVERRUN_ADDR)]
        puts $f "$player_x,$egg_x,$egg_vx,$overruns"
        if {$player_x >= 168 || $egg_x >= 184 || $overruns != 0} {
            puts stderr "Inverse egg push missing: player=$player_x egg=$egg_x vx=$egg_vx overruns=$overruns"
            exit 1
        }
        close $f
        exit
    }
    after time 0.0002 {sample_inverse}
}

after time 12 {
    # Player box top-left (168,64), source anchor (176,80), grounded state 2.
    write32 $::env(PENGUIN_ADDR) [expr {168 << 8}]
    write32 [expr {$::env(PENGUIN_ADDR)+4}] [expr {64 << 8}]
    debug write memory [expr {$::env(PENGUIN_ADDR)+8}] 0
    debug write memory [expr {$::env(PENGUIN_ADDR)+9}] 0
    debug write memory [expr {$::env(PENGUIN_ADDR)+10}] 1
    write16 $::env(PLAYER_VX_ADDR) 0
    # Grounded egg state 12 at source anchor (184,80), rolling left 1 px.
    debug write memory $::env(EGG_STRUCT_ADDR) 0x12
    write16 [expr {$::env(EGG_STRUCT_ADDR)+1}] 0xb800
    debug write memory [expr {$::env(EGG_STRUCT_ADDR)+3}] 80
    write16 $::env(EGG_VX_ADDR) 0xff00
    sample_inverse
}
after time 14 {puts stderr "Inverse egg push replay timeout"; exit 1}
