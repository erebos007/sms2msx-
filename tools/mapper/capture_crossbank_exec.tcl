after realtime 5 {
 set f [open "result.bin" w]
 fconfigure $f -translation binary -encoding binary
 puts -nonewline $f [debug read_block memory 0xC000 5]
 puts -nonewline $f [debug read_block memory 0xC020 32]
 close $f
 exit
}
