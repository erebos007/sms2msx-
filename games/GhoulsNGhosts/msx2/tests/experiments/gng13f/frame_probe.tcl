# Sample the displayed page and active sprite state at nominal NTSC cadence.
# This is a VRAM/register snapshot, not a rasterized screenshot or tear test.
source [file join [file dirname [info script]] .. .. cache_route.tcl]
set frame_log [open "$::env(LOG).framesample" w]
proc sample_display {} {
 global t frame_log
 if {$t>0 && [b 0xe760] && [debug read {VDP regs} 0]==6} {
  set page [b 0xe761]
  set geometry [binary format c* [list [debug read {VDP regs} 2] [r18] [debug read {VDP regs} 23]]]
  set palette [debug read_block {VDP palette} 0 32]
  set bitmap [debug read_block VRAM [expr {32768*$page}] 24576]
  set sat [debug read_block VRAM 0x1e00 128]
  binary scan $sat cu* cells
  set actors ""
  for {set s 0} {$s<32} {incr s} {
   set i [expr {4*$s}]
   set y [lindex $cells $i]
   if {$y==216} break
   set pattern [expr {([lindex $cells [expr {$i+2}]] & 252)*8}]
   append actors [string range $sat $i [expr {$i+1}]]
   append actors [debug read_block VRAM [expr {0x4000+$pattern}] 32]
   append actors [debug read_block VRAM [expr {0x1c00+16*$s}] 16]
  }
  puts $frame_log [list $t [machine_info time] [zlib crc32 $geometry] [zlib crc32 $bitmap] [zlib crc32 $actors] [zlib crc32 $palette]]
 }
 after time 0.016688 sample_display
}
after time 0.016688 sample_display
