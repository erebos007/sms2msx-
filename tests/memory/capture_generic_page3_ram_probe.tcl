# Capture the generic MSX2 page-3 RAM probe result block.
after realtime 10 {
    set data [debug read_block memory 0xC000 24]
    set f [open "build/generic_page3_ram_probe_result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f
    set t [open "build/generic_page3_ram_probe_result.txt" w]
    puts $t [binary encode hex $data]
    close $t
    exit
}
