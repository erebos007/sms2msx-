set throttle on
set speed 100
set out_dir "build/penguin-playable-capture"
file mkdir $out_dir
proc save_playable {phase} {
  set dir "build/penguin-playable-capture"
  set f [open "$dir/$phase.bin" w]
  fconfigure $f -translation binary -encoding binary
  puts -nonewline $f [debug read_block memory 0xD800 32]
  close $f
  screenshot -raw "$dir/$phase.png"
}
after realtime 7.0 {save_playable base}
after realtime 7.2 {catch {keymatrixdown 8 128} r; puts stderr "KEYDOWN: $r"}
after realtime 9.4 {save_playable held}
after realtime 9.6 {catch {keymatrixup 8 128} r; puts stderr "KEYUP: $r"}
after realtime 10.4 {save_playable released; exit}
after realtime 18 {exit 3}
