source [file join [file dirname [info script]] sprite_split_route.tcl]
set cache_log [open "$::env(LOG).sourcecache" w]
set last_source {}
debug set_bp 0x8000 {$t>0 && [b 0xe760] && [b 0xe707]==32 && [b 0x8001]==0x60} {
 set source [debug read_block VRAM 0x3800 2048][debug read_block memory 0xef00 2048]
 if {$last_source ne "" && [b 0xe7a1] && $source ne $last_source} {error "untracked source at $t"}
 set last_source $source
}
debug set_bp 0x81e1 {$t>0 && [b 0xe760] && [b 0xe707]==32} {
 puts $cache_log [list $t [reg DE]]
}

debug set_bp 0x8452 {$t>0 && [b 0xe760] && [b 0xe707]==32} {
 puts $cache_log [list pair $t [b 0xe7a3]]
}