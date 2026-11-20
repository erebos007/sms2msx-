set speed 400
after realtime 9 {
 set f [open "build/megarom-gfx/result.bin" w]
 fconfigure $f -translation binary -encoding binary
 puts -nonewline $f [debug read_block memory 0xD800 21]
 close $f
 exit
}
