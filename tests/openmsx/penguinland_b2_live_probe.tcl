source [file join [file dirname [info script]] penguinland_telemetry.tcl]
# Real MSX keyboard edges (CTRL = matrix row6 bit1, SPACE = row8 bit0).
# The only synthetic element is player placement when TEST_POSITION was built.
set throttle off
set speed 500
if {![info exists ::env(B2_LIVE_RESULT)]} {error "B2_LIVE_RESULT missing"}
set scenario [expr {[info exists ::env(B2_LIVE_SCENARIO)] ? $::env(B2_LIVE_SCENARIO) : "ctrl"}]
switch -- $scenario {
 ctrl {
  after time 11 {keymatrixdown 6 2}
  after time 14 {keymatrixup 6 2}
 }
 a_held {
  after time 9 {keymatrixdown 8 1}
  after time 11 {keymatrixdown 6 2}
  after time 14 {keymatrixup 6 2}
  after time 15 {keymatrixup 8 1}
 }
 hold {
  after time 11 {keymatrixdown 6 2}
  after time 19 {keymatrixup 6 2}
 }
 none {}
 default {error "unsupported live Button2 test scenario"}
}
after time 22 {
 set f [open $::env(B2_LIVE_RESULT) w]
 for {set i 0} {$i < 48} {incr i} {
  puts $f [format "ram_%02d=%d" $i [debug read memory [pl_result_addr $i]]]
 }
 foreach {label address} {pnt_tl 0x814c pnt_tr 0x814d pnt_bl 0x816c pnt_br 0x816d} {
  puts $f "$label=[debug read VRAM $address]"
 }
 close $f
 exit
}