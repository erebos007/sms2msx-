source [file join [file dirname [info script]] sprite_split_route.tcl]
set cache_log [open "$::env(LOG).sourcecache" w]
set last_source {}
debug set_bp 0x8000 {$t>0 && [b 0xe760] && [b 0xe707]==32 && [b 0x8001]==0x60} {
 set source [debug read_block VRAM 0x3800 2048][debug read_block memory 0xef00 2048]
 if {$last_source ne "" && [b 0xe7a1]} {
  if {[info exists ::env(GNG_RANGE_CACHE)] && [b 0xe7a1]==2} {
   foreach interval {{224 351} {480 2047} {2272 2399} {2528 4095}} {
    lassign $interval first last
    if {[string range $source $first $last] ne [string range $last_source $first $last]} {error "untracked protected range at $t"}
   }
  } elseif {$source ne $last_source} {error "untracked source at $t"}
 }
 set last_source $source
}
set miss_entry 0x81e1
if {[info exists ::env(MISS_ENTRY)]} {set miss_entry $::env(MISS_ENTRY)}
debug set_bp $miss_entry {$t>0 && [b 0xe760] && [b 0xe707]==32} {
 puts $cache_log [list $t [reg DE]]
}

set pair_return 0x8452
if {[info exists ::env(PAIR_RETURN)]} {set pair_return $::env(PAIR_RETURN)}
debug set_bp $pair_return {$t>0 && [b 0xe760] && [b 0xe707]==32} {
 puts $cache_log [list pair $t [expr {[b 0xe7a3]&1}]]
}