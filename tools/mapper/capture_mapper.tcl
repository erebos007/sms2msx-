after realtime 9 {
  set f [open "mapper-result.bin" w]
  fconfigure $f -translation binary -encoding binary
  puts -nonewline $f [debug read_block memory 0xC000 6]
  puts -nonewline $f [debug read_block memory 0xC020 32]
  close $f
  exit
}
