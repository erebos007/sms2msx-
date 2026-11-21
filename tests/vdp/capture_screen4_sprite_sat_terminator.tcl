set speed 400
after realtime 2 {
    set f [open "build/sprite-sat-sweep/current_result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f [debug read_block memory 0xC000 4]
    close $f
    screenshot -raw "build/sprite-sat-sweep/current.png"
    exit
}
