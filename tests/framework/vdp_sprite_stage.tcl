set renderer SDLGL-PP
set throttle on
set speed 200
set maxframeskip 0
set minframeskip 0
set mute on
set f [open "$::env(OUT).log" w]
set started 0
set done 0
proc tables {x y colour} {
 set pattern [string repeat [binary format c 255] 32]
 append pattern [string repeat [binary format c 0] 2016]
 set inks [string repeat [binary format c $colour] 16]
 append inks [string repeat [binary format c 0] 496]
 set sat [binary format c* [list $y $x 0 0 216]]
 append sat [string repeat [binary format c 0] 123]
 return [list $pattern $inks $sat]
}
proc check_registers {label} {
 puts $::f [list $label [machine_info time] [expr {[debug read {VDP status regs} 2]&1}] [debug read {VDP regs} 5] [debug read {VDP regs} 6] [debug read {VDP regs} 11]]
 flush $::f
}
proc ready {} {
 if {[debug read memory 0xc100]!=165} {after time 0.02 ready;return}
 debug write {VDP regs} 9 [expr {$::env(HZ)==50?2:0}]
 debug write_block {VDP palette} 2 [binary format c* {7 0}]
 debug write_block {VDP palette} 4 [binary format c* {0 7}]
 debug write_block {VDP palette} 16 [binary format c* {112 0}]
 debug write_block VRAM 65536 [string repeat [binary format c 165] 32768]
 debug write_block VRAM 98304 [string repeat [binary format c 17] 32768]
 lassign [tables 32 47 2] ::old_pattern ::old_inks ::old_sat
 debug write_block VRAM 0x4000 $::old_pattern
 debug write_block VRAM 0x1c00 $::old_inks
 debug write_block VRAM 0x1e00 $::old_sat
 lassign [tables 128 95 8] ::new_pattern ::new_inks ::new_sat
 debug write_block memory 0xc400 $::new_pattern
 debug write_block memory 0xcc00 $::new_inks
 debug write_block memory 0xce00 $::new_sat
 after time 0.05 begin
}
proc begin {} {
 screenshot -raw "$::env(OUT)-before.png"
 check_registers before
 debug write memory 0xc101 1
 set ::started 1
}
debug set_bp $::env(PATTERN_DONE) {$started} {check_registers pattern}
debug set_bp $::env(COLOURS_DONE) {$started} {check_registers colours}
debug set_bp $::env(STAGE_DONE) {$started} {
 check_registers staged
 if {[debug read_block VRAM 0x4000 2048] ne $old_pattern || [debug read_block VRAM 0x1c00 512] ne $old_inks || [debug read_block VRAM 0x1e00 128] ne $old_sat} {error "active sprite data overwritten"}
 if {[debug read_block VRAM 0xe800 2048] ne $new_pattern || [debug read_block VRAM 0xe000 512] ne $new_inks || [debug read_block VRAM 0xe200 128] ne $new_sat} {error "staged sprite data mismatch"}
 screenshot -raw "$::env(OUT)-staged.png"
}
debug set_bp $::env(PUBLISH) {$started} {check_registers publish}
debug set_bp $::env(HOLD) {$started && !$done} {
 check_registers committed
 set done 1
 after time 0.05 {
  screenshot -raw "$::env(OUT)-after.png"
  close $f
  exit
 }
}
after time 0.02 ready
after time 8 {if {!$done} {puts $f TIMEOUT;close $f;exit}}
