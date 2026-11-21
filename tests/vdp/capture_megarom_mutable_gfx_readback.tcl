# Capture immediately when the 720-frame run and graphics re-audit finish.
# 0xD81C is written *last*, after results and 5760 graphics comparisons.
set speed 400
proc capture_if_complete {} {
    if {[debug read memory 0xD81C] != 126} {
        after realtime 0.2 capture_if_complete
        return
    }
    foreach {name debuggable addr len} {
        result memory 0xD800 29
        patterns VRAM 0x2000 8192
        colors VRAM 0x6000 8192
    } {
        set f [open "build/megarom-gfx/gfx_audit_$name.bin" w]
        fconfigure $f -translation binary -encoding binary
        puts -nonewline $f [debug read_block $debuggable $addr $len]
        close $f
    }
    exit
}
after realtime 0.2 capture_if_complete
after realtime 30 {puts stderr "Timed out waiting for gfx audit marker"; exit 3}
