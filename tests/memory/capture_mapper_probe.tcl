after realtime 10 {
    set data [debug read_block memory 0xC000 16]
    set f [open "build/mapper_probe_result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f
    set t [open "build/mapper_probe_result.txt" w]
    puts $t [binary encode hex $data]
    close $t
    exit
}
