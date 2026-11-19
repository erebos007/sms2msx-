after realtime 32.01 {
    screenshot -raw build/screen4-r19-irq-split.png
    set data [debug read_block memory 0xC000 9]
    set f [open "build/screen4-r19-irq-result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f
    set regs [debug read_block {VDP regs} 0 28]
    set rf [open "build/screen4-r19-irq-regs.bin" w]
    fconfigure $rf -translation binary -encoding binary
    puts -nonewline $rf $regs
    close $rf
    exit
}
