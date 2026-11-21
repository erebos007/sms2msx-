if {![info exists ::env(SMS2MSX_C0_RESULT_FILE)]} {
    error "SMS2MSX_C0_RESULT_FILE must point to a writable output file"
}
after time 5 {
  set f [open $::env(SMS2MSX_C0_RESULT_FILE) w]
  for {set i 0} {$i < 5} {incr i} {
    puts $f [debug read memory [expr {0xD800+$i}]]
  }
  close $f
  exit
}
