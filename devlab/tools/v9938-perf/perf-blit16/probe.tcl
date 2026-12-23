set throttle off
set renderer none
set mute on
set fh [open $::env(TRACE) w]
set f [open $::env(INITIAL) rb]
fconfigure $f -translation binary -encoding binary
set initial [read $f]
close $f
set oracle [open $::env(EXPECTED) rb]
fconfigure $oracle -translation binary -encoding binary
set steps [open $::env(STEPS) rb]
fconfigure $steps -translation binary -encoding binary
proc byte {a} {debug read memory $a}
proc word {a} {expr {[byte $a]+256*[byte [expr {$a+1}]]}}
proc log_event {event args} {
 global fh
 puts $fh [join [concat [list $event [word 0xc000] [machine_info time]] $args] "\t"]
}
debug set_bp $::env(CASE) {} {
 debug write_block VRAM 0 $initial
 log_event case
}
debug set_bp $::env(PLAN) {} {
 log_event plan [byte 0xc007] [expr {[byte [expr {$::env(BBASE)-1}]]==165 && [byte [expr {$::env(BBASE)+63}]]==165}]
}
debug set_bp $::env(BEFORE) {} {
 log_event before [word 0xc010] [word 0xc012] [word 0xc014] [word 0xc016] [word 0xc018] [word 0xc01a] [byte 0xc01d] [byte 0xc01e]
}
debug set_bp $::env(SUBMIT) {} {log_event submit}
debug set_bp $::env(COMPLETE) {} {
 log_event complete [word 0xc020] [expr {([debug read "VDP status regs" 2]&1)==0}] [expr {[debug read_block VRAM 0 131072] eq [read $steps 131072]}]
}
debug set_bp $::env(FINAL) {} {
 set id [word 0xc000]
 seek $oracle [expr {$id*131072}] start
 set want [read $oracle 131072]
 log_event final [expr {[debug read_block VRAM 0 131072] eq $want}] [expr {[byte [expr {$::env(BBASE)-1}]]==165 && [byte [expr {$::env(BBASE)+63}]]==165}]
}
debug set_bp $::env(DONE) {} {log_event done;close $fh;close $oracle;close $steps;exit}
after time 120 {log_event timeout;close $fh;exit}
