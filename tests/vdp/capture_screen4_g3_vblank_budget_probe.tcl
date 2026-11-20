# Delayed capture after the 688-frame deterministic diagnostic finishes.
after realtime 18 {
    set data [debug read_block memory 0xC000 24]
    set f [open "build/screen4-g3-vblank-budget/result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f
    exit
}
