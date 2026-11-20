after realtime 4 {
 set f [open "build/runtime-kernel-smoke/result.bin" w]
 fconfigure $f -translation binary -encoding binary
 puts -nonewline $f [debug read_block memory 0xC000 5]
 close $f
 exit
}
