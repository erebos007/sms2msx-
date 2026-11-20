after realtime 13 {
 set f [open "result.bin" w]
 fconfigure $f -translation binary -encoding binary
 puts -nonewline $f [debug read_block memory 0xC000 14]
 close $f
 exit
}
