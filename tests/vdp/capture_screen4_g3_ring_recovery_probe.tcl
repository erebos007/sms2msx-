after realtime 9 {
    set f [open "build/screen4-g3-ring-recovery/result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f [debug read_block memory 0xC000 13]
    close $f
    exit
}
