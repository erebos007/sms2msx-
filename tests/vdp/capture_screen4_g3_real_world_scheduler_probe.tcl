after realtime 27 {
    set f [open "build/screen4-g3-real-world-scheduler/result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f [debug read_block memory 0xC000 24]
    close $f
    exit
}
