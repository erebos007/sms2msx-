after realtime 5 {
    set data [debug read_block memory 0xC000 34]
    set f [open "build/screen4-vram-bank-result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f
    screenshot -raw "build/screen4-vram-bank-smoke.png"
    exit
}
