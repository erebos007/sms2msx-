set speed 400
after realtime 12 {
 set f [open "build/megarom-gfx/mutable_result.bin" w]
 fconfigure $f -translation binary -encoding binary
 puts -nonewline $f [debug read_block memory 0xD800 24]
 close $f
 exit
}
