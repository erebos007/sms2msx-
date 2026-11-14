# Capture the result block after the ROM has executed the complete 55-band test.
after realtime 130 {
    set data [debug read_block memory 0xE000 14]
    set f [open "build/penguinland_55band_result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f
    set t [open "build/penguinland_55band_result.txt" w]
    puts $t [binary encode hex $data]
    close $t
    exit
}
