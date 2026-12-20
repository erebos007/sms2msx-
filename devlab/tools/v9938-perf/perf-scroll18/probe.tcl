set throttle off
set renderer none
set mute on
set fh [open $::env(TRACE) w]
fconfigure $fh -buffering line
proc read_binary {path} {
 set f [open $path rb];set s [read $f];close $f;return $s
}
set world [read_binary $::env(WORLD)]
set colors [read_binary $::env(COLORS)]
set patterns [read_binary $::env(PATTERNS)]
set template [read_binary $::env(SAT)]
for {set origin 0} {$origin<256} {incr origin 16} {
 set data ""
 set cut [expr {$origin/2}]
 for {set y 0} {$y<212} {incr y} {
  set row [string range $world [expr {$y*128}] [expr {$y*128+127}]]
  append data [string range $row $cut end]
  if {$cut} {append data [string range $row 0 [expr {$cut-1}]]}
 }
 set expected($origin) $data
}
set started 0
proc byte {a} {debug read memory $a}
proc word {a} {expr {[byte $a]+256*[byte [expr {$a+1}]]}}
proc vs {a} {debug read "VDP status regs" $a}
proc vr {a} {debug read "VDP regs" $a}
proc bytes {a n} {
 set result {}
 for {set i 0} {$i<$n} {incr i} {lappend result [byte [expr {$a+$i}]]}
 return $result
}
proc cache_ok {} {
 global expected
 for {set p 0} {$p<3} {incr p} {
  if {[byte [expr {0xc033+$p}]]} {
   set o [byte [expr {0xc030+$p}]]
   if {![info exists expected($o)] || [debug read_block VRAM [expr {32768*$p}] 27136] ne $expected($o)} {return 0}
  }
 }
 return 1
}
proc sources_ok {} {
 global world colors patterns
 expr {[debug read_block VRAM 98304 27136] eq $world && [debug read_block VRAM 128000 512] eq $colors && [debug read_block VRAM 129024 96] eq $patterns}
}
# Expected SAT independent of RAM buffer. Actual hardware registers checked.
proc sat_ok {} {
 global template
 set fine [byte 0xc00a]
 if {$fine>127} {incr fine -256}
 set coarse [byte 0xc007]
 set data $template
 for {set n 0} {$n<28} {incr n} {
  set x [expr {($n<14?24:248)+$fine}]
  set i [expr {4*$n+1}]
  set data [string replace $data $i $i [binary format c $x]]
 }
 set data [string replace $data 112 113 [binary format cc [expr {[byte 0xc00d]-1}] [expr {([byte 0xc008]+112-$coarse)&255}]]]
 set data [string replace $data 117 117 [binary format c [expr {([byte 0xc00e]-$coarse)&255}]]]
 expr {[debug read_block VRAM 128512 128] eq $data && [vr 5]==239 && [vr 6]==63 && [vr 11]==3 && ([vr 1]&2)==2 && ([vr 8]&2)==0 && [vr 23]==0 && ([vr 18]&15)==($fine&15) && [vr 2]==31+32*[byte 0xc006]}
}
proc cmd_ok {} {
 set p [byte 0xc017];set o [byte 0xc016];set line [byte 0xc018];set h [byte 0xc019];set part [byte 0xc01a]
 set sx [expr {$part?0:$o}]
 set dx [expr {$part?256-$o:0}]
 set w [expr {$part?$o:256-$o}]
 set want [list $sx 0 $line 3 [expr {$dx&255}] 0 $line $p [expr {$w&255}] [expr {$w>>8}] $h 0 0 0 208]
 set actual {};for {set j 32} {$j<=46} {incr j} {lappend actual [vr $j]}
 expr {$actual eq $want && $p!=[byte 0xc006] && ![byte [expr {0xc033+$p}]] && $h>0 && $line+$h<=212 && $w>0}
}
proc part_ok {} {
 global expected
 set p [byte 0xc017];set o [byte 0xc016];set y [byte 0xc018];set h [byte 0xc019];set part [byte 0xc01a]
 set x [expr {$part?(256-$o)/2:0}]
 set w [expr {$part?$o/2:(256-$o)/2}]
 set exp $expected($o)
 for {set i $y} {$i<$y+$h} {incr i} {
  set off [expr {$i*128+$x}]
  if {[debug read_block VRAM [expr {$p*32768+$off}] $w] ne [string range $exp $off [expr {$off+$w-1}]]} {return 0}
 }
 expr {([vs 2]&1)==0}
}
proc log_event {event {special 1}} {
 global fh
 set meta [list [word 0xc000] [word 0xc002] [word 0xc004] {*}[bytes 0xc006 11] [word 0xc011] {*}[bytes 0xc013 8] [word 0xc01b] [word 0xc01d] [word 0xc01f] [word 0xc021] [word 0xc023] [word 0xc025] {*}[bytes 0xc030 6] [expr {[vs 2]&1}] [vr 2] [vr 18] [debug read "PSG regs" 8]]
 puts $fh [join [concat [list $event [machine_info time]] $meta [list [cache_ok] [sources_ok] $special]] "\t"]
}
debug set_bp $::env(START) {} {
 set started 1
 log_event start [sat_ok]
 keymatrixdown 8 128
 if {$::env(PROFILE) eq "fast"} {keymatrixdown 8 1}
}
foreach {symbol event} {ADMIT admit CANCEL cancel BAND band} {
 debug set_bp $::env($symbol) {} [list if {$started} [list log_event $event]]
}
debug set_bp $::env(SUBMIT) {} {if {$started} {log_event submit [cmd_ok]}}
debug set_bp $::env(COMPLETE) {} {if {$started} {log_event complete [part_ok]}}
debug set_bp $::env(CACHE) {} {if {$started} {log_event cache}}
debug set_bp $::env(FENCE) {} {if {$started} {log_event fence [expr {([vs 2]&1)==0 && ![byte 0xc014]}]}}
debug set_bp $::env(PUB) {} {
 if {$started} {
  log_event pub [sat_ok]
  set n [word 0xc000]
  if {$n in {16 17 18 32 33 60 128 260 500 700}} {
   set file [open "$::env(CAPTURE)-$n.bin" wb]
   puts -nonewline $file [debug read_block VRAM [expr {32768*[byte 0xc006]}] 27136]
   puts -nonewline $file [debug read_block VRAM 128512 128]
   close $file
  }
  if {$n==$::env(TICKS)} {log_event end;close $fh;exit}
 }
}
debug set_bp $::env(HOLD) {} {
 if {$started} {
  log_event hold
  if {[word 0xc000]==$::env(TICKS)} {log_event end;close $fh;exit}
 }
}
debug set_bp $::env(TICK) {} {
 if {$started} {
  log_event tick
  set n [word 0xc000]
  if {$n in {18 60 420 800}} {keymatrixup 8 128;keymatrixdown 8 16}
  if {$n in {34 66 460}} {keymatrixup 8 16;keymatrixdown 8 128}
  if {$n==860} {keymatrixup 8 16}
  if {$n==100} {keymatrixdown 8 64}
  if {$n==116} {keymatrixup 8 64}
  if {$n==130} {keymatrixdown 8 32}
  if {$n==146} {keymatrixup 8 32}
 }
}
after time 60 {if {$started} {log_event timeout};close $fh;exit}
