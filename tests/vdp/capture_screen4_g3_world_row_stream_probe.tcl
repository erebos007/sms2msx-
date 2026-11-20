after realtime 18 {
    set data [debug read_block memory 0xC000 11]
    set f [open "build/screen4-g3-world-row-stream-result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f
    screenshot -raw "build/screen4-g3-world-row-stream.png"
    exit
}
