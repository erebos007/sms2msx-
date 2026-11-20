set speed 400
after realtime 17 {
 set f [open "build/banked-world/row_result.bin" w]
 fconfigure $f -translation binary -encoding binary
 puts -nonewline $f [debug read_block memory 0xD800 13]
 close $f
 exit
}
