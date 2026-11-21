set throttle on
set speed 100
set out_dir "build/penguin-jump-capture"
file mkdir $out_dir
proc snap {name} {
 set f [open "build/penguin-jump-capture/$name.bin" w]
 fconfigure $f -translation binary -encoding binary
 puts -nonewline $f [debug read_block memory 0xD800 16]
 close $f
 screenshot -raw "build/penguin-jump-capture/$name.png"
}
after realtime 7.0 {snap before}
after realtime 7.2 {keymatrixdown 8 1}
after realtime 7.55 {snap rising}
after realtime 7.65 {keymatrixup 8 1}
after realtime 8.5 {snap settling; exit}
after realtime 13 {exit 3}
