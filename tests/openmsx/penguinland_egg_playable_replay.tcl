set throttle off
set speed 500
if {![info exists ::env(PROBE_OUT)]} {error "PROBE_OUT missing"}
set f [open $::env(PROBE_OUT) w]
proc snap {prefix} {
 global f
 puts $f "${prefix}_PC=[reg PC]"
 foreach i {0 1 2 9 10 11 12 13 15 35 36 37 38 39 40 41 42 43 44 45 46 47} {puts $f "${prefix}_ram_$i=[debug read memory [expr {0xD800+$i}]]"}
 foreach {name address} {tl 0x814c tr 0x814d bl 0x816c br 0x816d} {puts $f "${prefix}_pnt_$name=[debug read VRAM $address]"}
 flush $f
}
after time 9.6 {keymatrixdown 8 16}
after time 10.0 {keymatrixup 8 16}
after time 10.1 {keymatrixdown 8 16; keymatrixdown 8 1}
after time 10.2 {keymatrixup 8 1}
after time 10.5 {keymatrixup 8 16}
after time 11.35 {set speed 100}
after time 11.4 {keymatrixdown 8 16}
# The source 8.8 controller coasts after release. Hold LEFT for a fixed
# input interval and let the original deceleration finish naturally.
after time 11.54 {keymatrixup 8 16}
after time 12.4 {snap before}
after time 12.5 {if {$::env(PROBE_SCENARIO) eq "action"} {keymatrixdown 6 2}}
after time 12.7 {keymatrixup 6 2}
after time 19.8 {set speed 100; set throttle on}
after time 20 {snap after}
after time 20.4 {if {[info exists ::env(PROBE_PNG)]} {screenshot $::env(PROBE_PNG)}; close $f; exit}
