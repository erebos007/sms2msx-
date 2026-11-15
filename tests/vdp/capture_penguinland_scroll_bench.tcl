# Capture the 84-byte scrolling benchmark result after all five speed profiles.
after realtime 130 {
    set data [debug read_block memory 0xE000 84]
    set f [open "build/penguinland_scroll_bench_result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f
    set t [open "build/penguinland_scroll_bench_result.txt" w]
    puts $t [binary encode hex $data]
    close $t
    file mkdir "build/screenshots"
    screenshot -raw "build/screenshots/penguinland-scroll-bench.png"
    exit
}
