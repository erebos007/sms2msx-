set throttle off
set renderer none
set mute on
set t 0
set started 0
set cachelog [open "$::env(LOG).cache" w]
set initialized 0
set marker [string repeat [binary format c 165] 24576]
set audit [expr {[info exists ::env(AUDIT)] && $::env(AUDIT)==1}]
set inj 0
set prev 8
set f [open $::env(LOG) w]
set cam [open "$::env(LOG).camera" w]
set stripes [open "$::env(LOG).stripes" w]
set rebase [open "$::env(LOG).rebase" w]
set pages [open "$::env(LOG).pages" wb]
set prevpage {}
set trace [open "$::env(LOG).trace" wb]
proc b {a} {debug read memory $a}
proc w {a} {expr {[b $a]+256*[b [expr {$a+1}]]}}
proc status {} {expr {[debug read {VDP status regs} 2]&1}}
proc r18 {} {debug read {VDP regs} 18}
debug set_bp 0x4414 {!$inj && [b 0]==195} {set inj 1; debug write memory 0xc06b $::env(ZONE)}
debug set_bp 0xb7a9 {!$started && [b 0xc049]==90} {set started 1; keymatrixdown 8 129; after time 0.4 {keymatrixup 8 1}}
debug set_bp 0x1984 {$started && [b 0]==195} {
 incr t
 if {[b 0xe760]} {
  if {!$initialized} {set initialized 1; if {$audit} {debug write_block VRAM 32768 $marker}}
  if {$audit && [debug read_block VRAM 32768 24576] ne $marker} {error "page1 overwritten at $t"}
  puts $cachelog [list $t [machine_info time] [b 0xe780] [b 0xff88] [w 0xe762] [w 0xc05e]]
 }
 set held 8
 if {($t>=200 && $t<260)||($t>=600 && $t<650)} {set held 4}
 if {($t-1) in {0 50 100 177 227 286 336 377 436 477 536 550 600 677}} {set held [expr {$held|32}]}
 if {$::env(ZONE)==1 && $t%18<3} {set held [expr {$held|16}]}
 debug write memory 0xc12f $held
 debug write memory 0xc130 [expr {$held & ~$prev}]
 set prev $held
 puts -nonewline $trace [debug read_block memory 0xc049 1]
 puts -nonewline $trace [debug read_block memory 0xc300 1152]
 if {$t==800} {close $cachelog; close $f; close $cam; close $stripes; close $rebase; close $trace; close $pages; exit}
}
debug set_bp $::env(ADJUST_OK) {$t>0 && [b 0xe760]} {
 puts $f [list $t [status] [r18] [expr {[reg A]&15}] [b 0xe769] [w 0xe762] [w 0xe786]]
}
debug set_bp 0xeb4f {$t>0 && [b 0xe760]} {
 set tag [list [w 0xe762] [b 0xe761]]
 if {$tag ne $prevpage} {
  set prevpage $tag
  puts -nonewline $pages [debug read_block memory 0xe761 3]
  puts -nonewline $pages [debug read_block {VDP regs} 0 3]
  puts -nonewline $pages [debug read_block VRAM [expr {32768*[b 0xe761]}] 24576]
  puts -nonewline $pages [debug read_block memory 0xe790 64]
  puts -nonewline $pages [debug read_block VRAM 129024 2048]
  puts -nonewline $pages [debug read_block VRAM 20480 10240]
 }
 puts $cam [list $t [machine_info time] [w 0xc05e] [w 0xe786] [w 0xe762] [r18] [b 0xe777] [b 0xe761] [b 0xe769] [b 0xe76a]]
}
after time 80 {close $cachelog; close $f; close $cam; close $stripes; close $rebase; close $trace; close $pages; exit}

debug set_bp 0xff5c {$t>0 && [b 0xe760] && [reg HL]==0xff15} {
 puts $stripes [list $t [status] [w 0xc05e] [w 0xe762] [b 0xff17] [b 0xff1b] [b 0xff1f]]
}

# Capture the valid SAT shadow immediately before and after the page rebase.
# Map addresses FBC9 (helper) and FD98 (return) are checked for these builds.
debug set_bp 0xfbc9 {$t>0 && [b 0xe760]} {
 set rebase_before [list $t [b 0xe778] [w 0xe764] [w 0xe762] [b 0xe736] [binary encode hex [debug read_block memory 0xfb00 128]] [binary encode hex [debug read_block VRAM 0x1e00 128]]]
}
debug set_bp 0xfd98 {$t>0 && [b 0xe760] && [info exists rebase_before]} {
 puts $rebase [concat $rebase_before [list [b 0xe736] [binary encode hex [debug read_block memory 0xfb00 128]] [binary encode hex [debug read_block VRAM 0x1e00 128]]]]
 unset rebase_before
}

debug set_bp 0xec28 {$t>0 && [b 0xe760] && [b 0xe78e]} {
 puts $cachelog [list present $t [machine_info time]]
}
set proof [open "$::env(LOG).hidden" w]
set pending_copy 0
set skip_count 0
proc assert_hidden {ok msg} {if {!$ok} {puts $::proof [list FAIL $::t $msg];flush $::proof;error $msg}}
debug set_bp 0xff5c {$t>0 && [b 0xe760] && [reg HL]==0xff15 && [b 0xe790]>0} {
 assert_hidden [expr {!$pending_copy && ![status] && [b 0xe7a3]==0 && [b 0xe7a4]==[b 0xe761]}] "stripe ownership"
 set pending_copy 1
 set source [b 0xe761]
 set target [expr {$source^1}]
 set sx [b 0xff15]
 set dx [b 0xff19]
 set sy [b 0xff17]
 set ny [b 0xff1f]
 set n [b 0xe790]
 set original [debug read_block VRAM [expr {32768*$source}] 24576]
 set backup [debug read_block VRAM 129024 2048]
 set records [debug read_block memory 0xe7b0 [expr {2*$n}]]
 # Independently restore all overlays on a host copy in reverse order.
 set clean $original
 for {set j [expr {$n-1}]} {$j>=0} {incr j -1} {
  binary scan [string range $records [expr {2*$j}] [expr {2*$j+1}]] cu2 xy
  lassign $xy x y
  for {set row 0} {$row<16} {incr row} {
   set a [expr {128*($y+$row)+$x/2}]
   set s [expr {128*$row+8*$j}]
   set clean [string replace $clean $a [expr {$a+4}] [string range $backup $s [expr {$s+4}]]]
  }
 }
 set expected ""
 for {set y $sy} {$y<$sy+$ny} {incr y} {
  set a [expr {128*$y+$sx/2}]
  append expected [string range $clean $a [expr {$a+119}]]
 }
 set t0 [machine_info time]
 set c0 $t
 set issued 0
 set skip_count 0
 puts $proof [list begin $t $t0 $source $sx $sy $ny $n]
}
debug set_bp 0xab67 {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 assert_hidden [expr {$pending_copy && ![status] && [b 0xe761]==$source && [b 0xe790]==$n && [b 0xe7a3]>0}] "cleanup ownership"
 incr issued
 puts $proof [list issue $t [status] [binary encode hex [debug read_block memory 0xe792 15]]]
}
debug set_bp 0xab82 {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 assert_hidden [expr {$pending_copy && ![status] && [b 0xe761]==$source && [b 0xe790]==$n}] "finish ownership"
 assert_hidden [expr {[debug read_block VRAM [expr {32768*$source}] 24576] eq $original}] "front altered during hidden copy"
 assert_hidden [expr {[debug read_block VRAM 129024 2048] eq $backup}] "backup altered during copy"
 set actual ""
 for {set y $sy} {$y<$sy+$ny} {incr y} {
  append actual [debug read_block VRAM [expr {32768*$target+128*$y+$dx/2}] 120]
 }
 assert_hidden [expr {$actual eq $expected}] "hidden overlap mismatch"
 puts $proof [list finish $t [machine_info time] $issued [expr {$t-$c0}] $skip_count [string length $actual]]
 set pending_copy 0
 flush $proof
}
debug set_bp 0xeeec {$t>0 && [b 0xe760] && [b 0xe7a3]} {
 assert_hidden $pending_copy "skip without copy"
 incr skip_count
 puts $proof [list layered $t [status] [b 0xe7a3]]
}
# Actual game hook while a hidden transaction is pending. No synthetic ticks.
debug set_bp 0x1984 {$started && [b 0xe760] && [b 0xe7a3]} {
 puts $proof [list live $t [machine_info time] [status] [b 0xe7a3]]
}

debug set_bp 0xabb9 {$t>0 && [b 0xe760] && [b 0xe707]==33} {
 set before_filter [binary encode hex [debug read_block memory 0xc200 192]]
 set saved_ix [reg IX]
 set saved_sp [reg SP]
 set saved_corr [b 0xe777]
}
debug set_bp 0xec4b {$t>0 && [b 0xe760] && [b 0xe7a3] && [info exists before_filter]} {
 puts $proof [list filter $t $saved_corr $saved_ix [reg IX] $saved_sp [expr {[reg SP]-4}] $before_filter [binary encode hex [debug read_block memory 0xc200 192]]]
 unset before_filter
}
