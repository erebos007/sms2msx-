after realtime 10 {
    set data [debug read_block memory 0xC000 6]
    set f [open "build/screen4-g3-sprite-mode2-result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f
    screenshot -raw "build/screen4-g3-sprite-mode2.png"
    exit
}
