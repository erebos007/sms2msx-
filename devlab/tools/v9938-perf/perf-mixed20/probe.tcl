set throttle off
set renderer none
set mute on
set fh [open $::env(TRACE) w]
fconfigure $fh -buffering line
proc binread {path} {set f [open $path rb];set s [read $f];close $f;return $s}
set atlas [binread $::env(ATLAS)]
set map [binread $::env(MAP)]
set colors [binread $::env(COLORS)]
set patterns [binread $::env(PATTERNS)]
set template [binread $::env(SAT)]
set bitmap [binread $::env(BITMAP)]
binary scan $map cu* tilemap
# independent map oracle: 16 strips per view, world wraps at 128 strips.
for {set origin 0} {$origin<128} {incr origin} {
 set tiles {}
 for {set k 0} {$k<16} {incr k} {lappend tiles [lindex $tilemap [expr {($origin+$k)&127}]]}
 set data ""
 for {set y 0} {$y<212} {incr y} {
  foreach t $tiles {
   set start [expr {$y*128+$t*8}]
   append data [string range $atlas $start [expr {$start+7}]]
  }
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
proc overlay_expected {tag x} {
 global expected bitmap composite
 set k "$tag,$x"
 if {[info exists composite($k)]} {return $composite($k)}
 set data $expected($tag)
 for {set y 0} {$y<16} {incr y} {
  set off [expr {(64+$y)*128+$x/2}]
  binary scan [string range $data $off [expr {$off+7}]] cu* dst
  binary scan [string range $bitmap [expr {$y*8}] [expr {$y*8+7}]] cu* src
  set out {}
  foreach a $dst b $src {
   set hi [expr {$b&240}]
   set lo [expr {$b&15}]
   lappend out [expr {($hi?$hi:$a&240)|($lo?$lo:$a&15)}]
  }
  set data [string replace $data $off [expr {$off+7}] [binary format c* $out]]
 }
 set composite($k) $data
 return $data
}
proc page_expected {p} {
 global expected
 set tag [byte [expr {0xc030+$p}]]
 if {[byte [expr {0xc200+$p}]]} {
  return [overlay_expected $tag [byte [expr {0xc203+$p}]]]
 }
 return $expected($tag)
}
proc cache_ok {} {
 for {set p 0} {$p<3} {incr p} {
  if {[byte [expr {0xc033+$p}]]} {
   # Only current bitmap writer may be transient. All other valid pages exact.
   if {[byte 0xc014]==2 && [byte 0xc24b]==$p} continue
   if {[debug read_block VRAM [expr {32768*$p}] 27136] ne [page_expected $p]} {return 0}
  }
 }
 return 1
}
proc sources_ok {} {
 global atlas colors patterns bitmap map
 if {$::env(PROFILE) eq "ascii8" && [debug read_block memory 0xc300 256] ne "$map$bitmap"} {return 0}
 if {![expr {[debug read_block VRAM 98304 27136] eq $atlas && [debug read_block VRAM 126976 512] eq $colors && [debug read_block VRAM 128000 512] eq $colors && [debug read_block VRAM 129024 128] eq $patterns}]} {return 0}
 for {set y 0} {$y<16} {incr y} {
  if {[debug read_block VRAM [expr {736*128+$y*128}] 8] ne [string range $bitmap [expr {$y*8}] [expr {$y*8+7}]]} {return 0}
 }
 return 1
}
proc sat_ref {table} {
 global template
 set data [string range $template [expr {$table*128}] [expr {$table*128+127}]]
 set fine [byte 0xc00a]
 if {$fine>127} {incr fine -256}
 set coarse [expr {16*[byte 0xc007]}]
 for {set n 0} {$n<16} {incr n} {
  set x [expr {($n<8?24:248)+$fine}]
  set i [expr {4*$n+1}]
  set data [string replace $data $i $i [binary format c $x]]
 }
 set playerx [expr {([word 0xc060]+112-$coarse)&255}]
 set data [string replace $data 64 65 [binary format cc [expr {[byte 0xc07d]-1}] $playerx]]
 set tx [expr {([word 0xc062]-$coarse)&2047}]
 if {$tx<256} {
  set data [string replace $data 68 69 [binary format cc 103 $tx]]
 } elseif {$tx>=2033} {
  set data [string replace $data 72 73 [binary format cc 103 [expr {$tx-2048+32}]]]
 }
 set ys {23 43 63 83 123 143 163 183}
 for {set k 0} {$k<8} {incr k} {
  set i [expr {76+4*$k}]
  set sy [expr {[byte 0xc07c]?[lindex $ys $k]:220}]
  set sx [expr {(([word 0xc07a]+27*$k)&127)+48+$fine}]
  set data [string replace $data $i [expr {$i+1}] [binary format cc $sy $sx]]
 }
 return $data
}
# Count enabled sprites per active line conservatively regardless of X.
proc sprite_limit_ok {table data} {
 binary scan $data cu* sat
 set lo [expr {$table?112:0}]
 set hi [expr {$table?211:111}]
 for {set y $lo} {$y<=$hi} {incr y} {
  set count 0
  for {set i 0} {$i<27} {incr i} {
   set top [expr {([lindex $sat [expr {4*$i}]]+1)&255}]
   if {(($y-$top)&255)<16} {incr count}
  }
  if {$count>8} {return 0}
 }
 return 1
}
proc sat_ok {table} {
 set top [sat_ref 0];set bottom [sat_ref 1]
 expr {[debug read_block VRAM 127488 128] eq $top && [debug read_block VRAM 128512 128] eq $bottom &&
 [vr 5]==($table?239:231) && [vr 6]==63 && [vr 11]==3 && ([vr 1]&2)==2 &&
 ([vr 8]&2)==0 && [vr 19]==112 && [vr 23]==0 && ([vr 18]&15)==([byte 0xc00a]&15) &&
 [vr 2]==31+32*[byte 0xc006]}
}
proc cmd_ok {} {
 global tilemap
 set actual {};for {set j 32} {$j<=46} {incr j} {lappend actual [vr $j]}
 if {[byte 0xc014]==2} {
  set p [byte 0xc24b];set tag [byte 0xc24a];set idx [byte 0xc251]
  if {[byte 0xc253] && $idx<2} {
   set tile [expr {[byte 0xc252]/16+$idx}]
   set sx [expr {[lindex $tilemap [expr {($tag+$tile)&127}]]*16}]
   set want [list $sx 0 64 3 [expr {$tile*16}] 0 64 $p 16 0 16 0 0 0 208]
  } else {
   set want [list 0 0 224 2 [byte 0xc24c] 0 64 $p 16 0 16 0 0 0 152]
  }
  return [expr {$actual eq $want && [byte [expr {0xc033+$p}]] && [word 0xc000]==[word 0xc240] && [word 0xc03a]==[word 0xc000]}]
 }
 set p [byte 0xc017];set o [byte 0xc016];set line [byte 0xc018];set h [byte 0xc019];set part [byte 0xc01a]
 set right [expr {[byte 0xc02c]==1}]
 set source [byte 0xc02b]
 if {!$part} {
  set sx [expr {$right?16:0}];set dx [expr {$right?0:16}];set w 240;set sp $source
 } elseif {$part==1} {
  set edge [lindex $tilemap [expr {($o+($right?15:0))&127}]]
  set sx [expr {$edge*16}];set dx [expr {$right?240:0}];set w 16;set sp 3
 } else {
  set tile [byte [expr {0xc207+$part-2}]]
  set sx [expr {16*[lindex $tilemap [expr {($o+$tile)&127}]]}]
  set dx [expr {16*$tile}];set w 16;set sp 3
 }
 set want [list $sx 0 $line $sp $dx 0 $line $p $w 0 $h 0 0 0 208]
 expr {$actual eq $want && $p!=[byte 0xc006] && ![byte [expr {0xc033+$p}]] &&
 [byte [expr {0xc033+$source}]] && $source!=$p &&
 [byte [expr {0xc030+$source}]]==(($o+($right?-1:1))&127) && $h>0 && $line+$h<=212}
}
proc part_ok {} {
 global expected
 if {[byte 0xc014]==2} {
  set p [byte 0xc24b];set tag [byte 0xc24a];set idx [byte 0xc251]
  set y 64;set h 16;set w 8
  if {[byte 0xc253] && $idx<2} {
   set x [expr {8*([byte 0xc252]/16+$idx)}]
   set exp $expected($tag)
  } else {
   set x [expr {[byte 0xc24c]/2}]
   set exp [overlay_expected $tag [byte 0xc24c]]
  }
  set offx $x
 } else {
  set p [byte 0xc017];set o [byte 0xc016];set y [byte 0xc018];set h [byte 0xc019];set part [byte 0xc01a]
  set right [expr {[byte 0xc02c]==1}]
  if {$part==0} {
   set x [expr {$right?0:8}];set offx [expr {$right?8:0}];set w 120
   set exp [page_expected [byte 0xc02b]]
  } elseif {$part==1} {
   set x [expr {$right?120:0}];set offx $x;set w 8;set exp $expected($o)
  } else {
   set x [expr {8*[byte [expr {0xc207+$part-2}]]}]
   set offx $x;set w 8;set exp $expected($o)
  }
 }
 for {set i $y} {$i<$y+$h} {incr i} {
  set off [expr {$i*128+$x}]
  set src [expr {$i*128+$offx}]
  if {[debug read_block VRAM [expr {$p*32768+$off}] $w] ne [string range $exp $src [expr {$src+$w-1}]]} {return 0}
 }
 expr {([vs 2]&1)==0}
}
proc pub_bitmap_ok {} {
 set p [byte 0xc006]
 set want [expr {$::env(PROFILE) ne "control" && [byte 0xc07c]}]
 expr {[byte [expr {0xc200+$p}]]==$want && (!$want || [byte [expr {0xc203+$p}]]==48+2*([word 0xc07a]&63))}
}
# Stable schema with full independent counters and state.
proc log_event {event {special 1}} {
 global fh
 set meta [list [word 0xc000] [word 0xc002] [word 0xc004] [byte 0xc006] [byte 0xc007] [word 0xc070] [word 0xc072] [byte 0xc00a] [byte 0xc00b] [byte 0xc00c] [byte 0xc00d] [word 0xc074] [byte 0xc00f] [byte 0xc010] [word 0xc011] {*}[bytes 0xc013 8] [word 0xc01b] [word 0xc01d] [word 0xc01f] [word 0xc021] [word 0xc023] [word 0xc025] [byte 0xc02b] [byte 0xc02c] [byte 0xc02d] [byte 0xc02f] {*}[bytes 0xc030 6] [byte 0xc036] [byte 0xc037] [word 0xc038] [word 0xc03a] [word 0xc03c] [word 0xc064] [word 0xc066] [word 0xc068] [word 0xc07a] [byte 0xc07c] [word 0xc060] [word 0xc062] [byte 0xc07d] [vs 2] [vr 2] [vr 18] [vr 5] [debug read "PSG regs" 8] {*}[bytes 0xc200 6] [byte 0xc206] {*}[bytes 0xc207 2] [word 0xc209] [word 0xc240] [word 0xc242] [word 0xc244] {*}[bytes 0xc246 2] [word 0xc248] {*}[bytes 0xc24a 11] [word 0xc255] [word 0xc257] [word 0xc259] [byte 0xc25b] [word 0xc25c]]
 puts $fh [join [concat [list $event [machine_info time]] $meta [list [cache_ok] [sources_ok] $special]] "\t"]
}
if {$::env(PROFILE) eq "ascii8"} {
 debug set_bp $::env(BANK) {} {
  set bank_ok [expr {[debug read_block memory 0xa000 256] eq "$map$bitmap" && [debug read_block memory 0xc300 256] eq "$map$bitmap"}]
  set bfile [open "$::env(CAPTURE)-bank.tsv" w]
  puts $bfile "bank4	$bank_ok"
  close $bfile
 }
}
debug set_bp $::env(START) {} {
 set started 1
 log_event start [sat_ok 0]
 keymatrixdown 8 16
}
foreach {symbol event} {ADMIT admit CANCEL cancel BAND band} {
 debug set_bp $::env($symbol) {} [list if {$started} [list log_event $event]]
}
debug set_bp $::env(SUBMIT) {} {if {$started} {log_event submit [cmd_ok]}}
debug set_bp $::env(COMPLETE) {} {if {$started} {log_event complete [part_ok]}}
debug set_bp $::env(CACHE) {} {if {$started} {log_event cache}}
debug set_bp $::env(FENCE) {} {if {$started} {log_event fence [expr {([vs 2]&1)==0 && ([vs 2]&64)!=0 && ![byte 0xc014]}]}}
debug set_bp $::env(LINE) {} {
 if {$started} {
  log_event line [sat_ok 1]
 }
}
debug set_bp $::env(TOP) {} {
 if {$started} {
  log_event top [expr {([vs 2]&64)!=0 && [vr 5]==231 && [debug read_block VRAM 127488 128] eq [sat_ref 0]}]
 }
}
debug set_bp $::env(OVSTAGE) {} {
 if {$started} {log_event ovstage [expr {([word 0xc000]&1)==0 && [word 0xc240]==[word 0xc000] && [word 0xc242]==[word 0xc070] && [word 0xc244]==[word 0xc074] && [byte 0xc246]==[byte 0xc00d] && [byte 0xc247]==[byte 0xc02f] && [byte [expr {0xc033+[byte 0xc24b]}]]}]}
}
debug set_bp $::env(OVBEGIN) {} {
 if {$started} {log_event ovbegin [expr {[word 0xc03a]==[word 0xc000] && [word 0xc240]==[word 0xc000] && !([vs 2]&1) && [byte 0xc014]==2 && [byte 0xc25b]==[byte 0xc006]}]}
}
debug set_bp $::env(OVDONE) {} {
 if {$started} {log_event ovdone [expr {[word 0xc240]==[word 0xc000] && !([vs 2]&1) && [byte 0xc24e] && ![byte 0xc014]}]}
}
debug set_bp $::env(OVDROP) {} {if {$started} {log_event ovdrop}}
debug set_bp $::env(PUB) {} {
 if {$started} {
  log_event pub [expr {[sat_ok 0] && [pub_bitmap_ok]}]
  set n [word 0xc000]
  if {$n in {16 17 18 32 33 60 101 128 129 260 261 301 401 500 580 581 700 701 1000 1001 1300 1301 1600 1601 1800}} {
   set file [open "$::env(CAPTURE)-$n.bin" wb]
   puts -nonewline $file [debug read_block VRAM [expr {32768*[byte 0xc006]}] 27136]
   puts -nonewline $file [debug read_block VRAM 127488 128]
   puts -nonewline $file [debug read_block VRAM 128512 128]
   close $file
  }
  if {$n==$::env(TICKS)} {log_event end;close $fh;exit}
 }
}
debug set_bp $::env(HOLD) {} {
 if {$started} {
  log_event hold [sat_ok 0]
  if {[word 0xc000]==$::env(TICKS)} {log_event end;close $fh;exit}
 }
}
debug set_bp $::env(TICK) {} {
 if {$started} {
  log_event tick
  set n [word 0xc000]
  if {$n==40} {keymatrixup 8 16;keymatrixdown 8 128}
  if {$n==60} {keymatrixdown 8 1}
  if {$n==100} {keymatrixdown 8 64}
  if {$n==116} {keymatrixup 8 64}
  if {$n==130} {keymatrixdown 8 32}
  if {$n==146} {keymatrixup 8 32}
  if {$::env(PROFILE) eq "unused"} {
   if {$n==320} {keymatrixup 8 1}
   if {$n==400} {keymatrixup 8 128}
  } else {
   if {$n==120} {keymatrixup 8 128;keymatrixdown 8 16}
   if {$n==160} {keymatrixup 8 16;keymatrixdown 8 128}
   if {$n==400} {keymatrixup 8 1}
   if {$n==540} {keymatrixdown 8 1}
   if {$n==900} {keymatrixup 8 1}
   if {$n==1100} {keymatrixdown 8 1}
   if {$n==1600} {keymatrixup 8 128;keymatrixdown 8 16;keymatrixup 8 1}
   if {$n==1664} {keymatrixup 8 16;keymatrixdown 8 128}
   if {$n==2240} {keymatrixup 8 128}
  }
 }
}
after time 90 {if {$started} {log_event timeout};close $fh;exit}
