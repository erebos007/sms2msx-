# Capture the C000h diagnostic block after the ROM has completed its probe.
after realtime 10 {
    set data [debug read_block memory 0xC000 26]
    set f [open "build/screen5_probe_result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f
    set t [open "build/screen5_probe_result.txt" w]
    puts $t [binary encode hex $data]
    close $t
    exit
}
