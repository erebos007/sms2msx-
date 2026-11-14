# Deterministic page-3 probe instrumentation for openMSX 22.0.
#
# Do not infer execution from a timer-only memory read. We first prove that
# the Z80 reaches the ROM entry point, then observe the return from ENASLT.
# The ROM layout currently places main at 0x406D and the instruction after
# CALL 0x0024 at 0x4079 (verified from the build's documented layout).

set probe_dir "build/page3-slot-probe"
file mkdir $probe_dir
set ::probe_entry_seen 0
set ::probe_enaslt_seen 0

proc log_probe_state {label} {
    puts "PAGE3_DIAG $label PC=[reg PC] SP=[reg SP] AF=[reg AF] BC=[reg BC] DE=[reg DE] HL=[reg HL]"
    puts "PAGE3_DIAG $label RSLREG_SHADOW_FCC8=[format 0x%02X [debug read memory 0xFCC8]]"
    flush stdout
}

proc save_probe_result {reason} {
    set data [debug read_block memory 0xC000 21]
    set f [open "build/page3-slot-probe/page3_slot_probe_result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f

    set t [open "build/page3-slot-probe/page3_slot_probe_result.txt" w]
    puts $t [binary encode hex $data]
    close $t

    puts "PAGE3_DIAG RESULT reason=$reason length=[string length $data] hex=[binary encode hex $data]"
    flush stdout
    exit
}

proc on_probe_entry {} {
    set ::probe_entry_seen 1
    puts "PAGE3_DIAG MAIN_ENTRY_REACHED"
    log_probe_state "MAIN_ENTRY"
    debug breakpoint create -address 0x4079 -once true -command {on_enaslt_return}
}

proc on_enaslt_return {} {
    set ::probe_enaslt_seen 1
    puts "PAGE3_DIAG ENASLT_RETURN_REACHED"
    log_probe_state "AFTER_ENASLT"
    puts "PAGE3_DIAG RSLREG_AFTER_ENASLT=[format 0x%02X [debug read memory 0xFCC8]]"
    # The probe writes its status/pattern into C000-C014 immediately after
    # returning from ENASLT. Sample after 0.5 host seconds, not at boot time.
    after realtime 0.5 {save_probe_result "after_enaslt"}
}

proc probe_watchdog {} {
    if {!$::probe_entry_seen} {
        puts "PAGE3_DIAG WATCHDOG main entry 0x406D was NOT reached"
        log_probe_state "WATCHDOG_NO_ENTRY"
        save_probe_result "watchdog_no_entry"
    } elseif {!$::probe_enaslt_seen} {
        puts "PAGE3_DIAG WATCHDOG main reached but ENASLT return 0x4079 was NOT reached"
        log_probe_state "WATCHDOG_NO_ENASLT_RETURN"
        save_probe_result "watchdog_no_enaslt_return"
    }
}

puts "PAGE3_DIAG instrumentation armed; waiting for PC=0x406D"
flush stdout
debug breakpoint create -address 0x406D -once true -command {on_probe_entry}
after realtime 15 {probe_watchdog}
