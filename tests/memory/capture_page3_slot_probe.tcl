after realtime 10 {
    set data [debug read_block memory 0xC000 21]
    set f [open "build/page3-slot-probe/page3_slot_probe_result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f
    set t [open "build/page3-slot-probe/page3_slot_probe_result.txt" w]
    puts $t [binary encode hex $data]
    close $t
    exit
}
