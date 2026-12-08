source [file join [file dirname [info script]] penguinland_telemetry.tcl]
set throttle off
set speed 500
if {![info exists ::env(B2_PROBE_OUT)]} { error "missing B2_PROBE_OUT" }
after time 30 {
 set throttle on
 set speed 100
 after realtime 0.6 {
  set f [open $::env(B2_PROBE_OUT) w]
  puts $f "pc=[reg PC]"
  for {set i 0} {$i < 35} {incr i} {
   puts $f [format "ram_%02d=%d" $i [debug read memory [pl_result_addr $i]]]
  }
  puts $f "vdp_r23=[debug read {VDP regs} 23]"
  foreach {label address} {pnt20_tl 0x8244 pnt20_tr 0x8245 pnt20_bl 0x8264 pnt20_br 0x8265 pnt40_tl 0x804a pnt40_tr 0x804b pnt40_bl 0x806a pnt40_br 0x806b} {
   puts $f "$label=[debug read VRAM $address]"
  }
  if {[info exists ::env(B2_PROBE_PNG)]} { screenshot -raw $::env(B2_PROBE_PNG) }
  close $f
  exit
 }
}