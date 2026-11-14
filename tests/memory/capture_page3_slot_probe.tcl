# Deterministic page-3 probe instrumentation for openMSX 22.0.
#
# All diagnostic evidence is written directly to files. CPU instruction
# tracing uses openMSX's cpu_trace Tcl procedure and debug trace subsystem.

set probe_dir "build/page3-slot-probe"
file mkdir $probe_dir
set ::probe_log_path "$probe_dir/page3_slot_probe_trace.log"
set ::probe_log [open $::probe_log_path w]
fconfigure $::probe_log -buffering line
set ::probe_entry_seen 0
set ::probe_enaslt_seen 0
set ::probe_bios_enaslt_seen 0
set ::probe_reset_seen 0
set ::probe_cpu_trace_active 0

proc probe_log {message} {
    puts $::probe_log $message
    flush $::probe_log
}

proc log_probe_state {label} {
    probe_log "PAGE3_DIAG $label PC=[reg PC] SP=[reg SP] AF=[reg AF] BC=[reg BC] DE=[reg DE] HL=[reg HL]"
    probe_log "PAGE3_DIAG $label SLTTBL_FCC7=[format 0x%02X [debug read memory 0xFCC7]] SLTTBL_FCC8=[format 0x%02X [debug read memory 0xFCC8]]"
    probe_log "PAGE3_DIAG $label STACK_BFED=[format 0x%02X [debug read memory 0xBFED]] STACK_BFEE=[format 0x%02X [debug read memory 0xBFEE]] STACK_BFEF=[format 0x%02X [debug read memory 0xBFEF]]"
}

proc stop_and_save_cpu_trace {reason} {
    if {!$::probe_cpu_trace_active} {
        return
    }
    cpu_trace
    set ::probe_cpu_trace_active 0
    set f [open "$::probe_dir/page3_slot_probe_cpu_trace.log" w]
    fconfigure $f -buffering line
    foreach item {instr PC SP AF BC DE HL A F} {
        puts $f "=== $item ==="
        puts $f [debug trace list $item]
    }
    close $f
    probe_log "PAGE3_DIAG CPU_TRACE_SAVED reason=$reason"
}

proc save_probe_result {reason} {
    stop_and_save_cpu_trace $reason
    set data [debug read_block memory 0xC000 21]
    set f [open "$::probe_dir/page3_slot_probe_result.bin" w]
    fconfigure $f -translation binary -encoding binary
    puts -nonewline $f $data
    close $f

    set t [open "$::probe_dir/page3_slot_probe_result.txt" w]
    puts $t [binary encode hex $data]
    close $t

    probe_log "PAGE3_DIAG RESULT reason=$reason length=[string length $data] hex=[binary encode hex $data]"
    close $::probe_log
    exit
}

proc on_probe_entry {} {
    set ::probe_entry_seen 1
    probe_log "PAGE3_DIAG MAIN_ENTRY_REACHED"
    log_probe_state "MAIN_ENTRY"
    set bios_id [debug breakpoint create -address 0x0024 -once true -command {on_bios_enaslt_entry}]
    set reset_id [debug breakpoint create -address 0x0000 -once true -command {on_reset_vector}]
    set id [debug breakpoint create -address 0x4079 -once true -command {on_enaslt_return}]
    probe_log "PAGE3_DIAG BIOS_ENASLT_BREAKPOINT_ID=$bios_id RESET_BREAKPOINT_ID=$reset_id ENASLT_RETURN_BREAKPOINT_ID=$id"
}

proc on_bios_enaslt_entry {} {
    set ::probe_bios_enaslt_seen 1
    log_probe_state "BIOS_ENASLT_ENTRY"
    probe_log "PAGE3_DIAG CPU_TRACE_START reason=BIOS_ENASLT_ENTRY"
    debug trace drop
    cpu_trace instr PC SP AF BC DE HL A F
    set ::probe_cpu_trace_active 1
    # Bound trace growth if ENASLT loops instead of returning.
    after realtime 1.0 {stop_and_save_cpu_trace "trace_timeout"}
}

proc on_reset_vector {} {
    set ::probe_reset_seen 1
    stop_and_save_cpu_trace "reset_vector"
    probe_log "PAGE3_DIAG RESET_VECTOR"
    log_probe_state "RESET_VECTOR"
}

proc on_enaslt_return {} {
    set ::probe_enaslt_seen 1
    stop_and_save_cpu_trace "enaslt_return"
    probe_log "PAGE3_DIAG ENASLT_RETURN_REACHED"
    log_probe_state "AFTER_ENASLT"
    after realtime 0.5 {save_probe_result "after_enaslt"}
}

proc probe_watchdog {} {
    if {!$::probe_entry_seen} {
        probe_log "PAGE3_DIAG WATCHDOG_NO_ENTRY expected_PC=0x406D"
        log_probe_state "WATCHDOG_NO_ENTRY"
        save_probe_result "watchdog_no_entry"
    } elseif {!$::probe_enaslt_seen} {
        probe_log "PAGE3_DIAG WATCHDOG_FLAGS bios_enaslt_seen=$::probe_bios_enaslt_seen reset_seen=$::probe_reset_seen"
        probe_log "PAGE3_DIAG WATCHDOG_NO_ENASLT_RETURN expected_PC=0x4079"
        log_probe_state "WATCHDOG_NO_ENASLT_RETURN"
        save_probe_result "watchdog_no_enaslt_return"
    }
}

probe_log "PAGE3_DIAG SCRIPT_STARTED machine=[machine]"
probe_log "PAGE3_DIAG INITIAL_PC=[reg PC] SP=[reg SP]"
set entry_id [debug breakpoint create -address 0x406D -once true -command {on_probe_entry}]
probe_log "PAGE3_DIAG ENTRY_BREAKPOINT_ID=$entry_id"
after realtime 15 {probe_watchdog}
probe_log "PAGE3_DIAG WATCHDOG_ARMED seconds=15"
