after realtime 10 {
  set f [open "build/screen4-g3-frame-scheduler/result.bin" w]
  fconfigure $f -translation binary -encoding binary
  puts -nonewline $f [debug read_block memory 0xC000 18]
  close $f
  exit
}
