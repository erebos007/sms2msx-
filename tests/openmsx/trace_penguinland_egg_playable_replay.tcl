# Attach snapshot extraction to the existing PR46 deterministic input replay.
# Memory addresses are explicit linker-map symbols, provided by the caller;
# no modification of gameplay RAM or code is performed.
foreach required {SMS2MSX_ROOT PROBE_OUT PROBE_SCENARIO TRACE_SNAPSHOT_ADDR TRACE_EVENTS_ADDR TRACE_SNAPSHOT_OUT TRACE_EVENTS_OUT} {
    if {![info exists ::env($required)]} { error "Missing $required" }
}
source [file join $::env(SMS2MSX_ROOT) tests openmsx penguinland_egg_playable_replay.tcl]
proc pl_trace_dump_hex {filename addr len} {
    set out [open $filename w]
    for {set i 0} {$i < $len} {incr i} {
        puts -nonewline $out [format %02x [debug read memory [expr {$addr + $i}]]]
    }
    puts $out ""
    close $out
}
proc pl_trace_capture_stable {} {
    set addr $::env(TRACE_SNAPSHOT_ADDR)
    if {[debug read memory $addr] != 0xa7 ||
        ([debug read memory [expr {$addr+2}]] & 1)} {
        after time 0.001 {pl_trace_capture_stable}
        return
    }
    pl_trace_dump_hex $::env(TRACE_SNAPSHOT_OUT) $::env(TRACE_SNAPSHOT_ADDR) 64
    pl_trace_dump_hex $::env(TRACE_EVENTS_OUT) $::env(TRACE_EVENTS_ADDR) 192
}
after time 20.05 {pl_trace_capture_stable}
