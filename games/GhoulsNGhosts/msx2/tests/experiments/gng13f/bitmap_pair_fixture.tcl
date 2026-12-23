# Isolated injected painter fixture. Exercise mixed singles/pairs, odd and
# even alignment, atlas-row boundary, overlapping rectangles and all slots.
source [file join [file dirname [info script]] bitmap_pair_route.tcl]
set fixture_stage 0
set fixture_log [open "$::env(LOG).fixture" w]
set fixture_cells {
 {40 40 128} {41 49 130} {41 41 128} {42 45 132}
 {52 100 134} {52 92 132} {72 120 184} {72 112 182}
 {90 132 138} {90 124 136} {90 140 142} {90 132 140}
 {112 60 144} {114 70 148} {128 246 150} {128 238 148}
}
proc write_blob {name data} {
 set fd [open "$::env(LOG).$name" wb]
 puts -nonewline $fd $data
 close $fd
}
debug set_bp 0xec48 {$t>0 && [b 0xe760] && [b 0xe791] && [b 0xe7a5] && [b 0xe790]==0 && ![status] && $fixture_stage==0} {
 set fixture_stage 1
 set fixture_page [b 0xe761]
 set before [debug read_block VRAM [expr {32768*$fixture_page}] 24576]
 write_blob before $before
 write_blob atlas [debug read_block VRAM 122880 4096]
 set cells {}
 foreach cell $fixture_cells {
  lassign $cell y x tile
  lappend cells $y [expr {($x-[b 0xe777]+8)&255}] $tile
  puts $fixture_log [list cell $y $x $tile]
 }
 lappend cells 208
 debug write_block memory 0xc200 [binary format c* $cells]
}
debug set_bp 0xec4b {$fixture_stage==1 && [b 0xe760]} {
 require_pair [expr {[b 0xe790]==16 && [w 0xe7ae]==0x8a24}] "fixture slot count/mask"
 puts $fixture_log [list mask [w 0xe7ae] [b 0xe790] [binary encode hex [debug read_block memory 0xe7b0 32]]]
 set fixture_stage 2
}
proc fixture_after {} {
 if {$::fixture_stage!=2 || [status]} {return}
 require_pair [expr {[b 0xe761]==$::fixture_page}] "fixture front changed"
 write_blob after [debug read_block VRAM [expr {32768*$::fixture_page}] 24576]
 set ::fixture_stage 3
}
# Last blit must finish before the first following restore or another command.
debug set_bp 0xa41a {$fixture_stage==2 && [b 0xe707]==33} {fixture_after}
debug set_bp 0xec28 {$fixture_stage==2} {fixture_after}
debug set_bp 0x1984 {$fixture_stage==2} {fixture_after}
debug set_bp $::env(PAIR_CLEAR) {$fixture_stage==3 && [b 0xe707]==33} {
 require_pair [expr {![status] && [b 0xe790]==0 && [b 0xe761]==$fixture_page}] "fixture restore boundary"
 set restored [debug read_block VRAM [expr {32768*$fixture_page}] 24576]
 require_pair [expr {$restored eq $before}] "fixture front restore"
 write_blob restored $restored
 puts $fixture_log PASS
 close $fixture_log
 exit
}
