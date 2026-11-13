after realtime 10 {
    set data [debug read_block memory 0xC000 34]
    set f [open "build/vram_bank_isolation_result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f
    set t [open "build/vram_bank_isolation_result.txt" w]
    puts $t [binary encode hex $data]
    close $t
    exit
}
