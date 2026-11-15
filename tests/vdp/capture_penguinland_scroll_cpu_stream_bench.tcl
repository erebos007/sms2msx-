# Capture the CPU-stream 40-byte scrolling benchmark result.
after realtime 130 {
    set data [debug read_block memory 0xE000 40]
    set f [open "build/penguinland_scroll_cpu_stream_bench_result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f
    set t [open "build/penguinland_scroll_cpu_stream_bench_result.txt" w]
    puts $t [binary encode hex $data]
    close $t
    file mkdir "build/screenshots"
    screenshot -raw "build/screenshots/penguinland-scroll-cpu-stream-bench.png"
    exit
}
