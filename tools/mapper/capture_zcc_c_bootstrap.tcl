after realtime 8 {
 set f [open "zcc-result.bin" w]
 fconfigure $f -translation binary -encoding binary
 puts -nonewline $f [debug read_block memory 0xC000 3]
 close $f
 exit
}
