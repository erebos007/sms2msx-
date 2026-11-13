after realtime 12 {
    set f [open "build/band0-validation/capture.txt" w]
    set markers [debug read_block memory 0xC200 3]
    puts $f "markers=[binary encode hex $markers]"
    set page0 [debug read_block memory 0xC300 2048]
    set q [open "build/band0-validation/band0_actual_page0.bin" w]
    fconfigure $q -translation binary -encoding binary
    puts -nonewline $q $page0
    close $q
    puts $f "page0_ram_size=[string length $page0]"
    set regs [debug read_block {VDP regs} 0 28]
    puts $f "vdp_regs=[binary encode hex $regs]"
    close $f
    exit
}
