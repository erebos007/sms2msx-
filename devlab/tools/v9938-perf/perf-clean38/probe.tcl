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
set pair [binread $::env(PAIR)]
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
proc position_ref {t} {
 set q [expr {($t>>1)&255}]
 set xy [list [expr {48+($q&127)}] [expr {$q&7}] [expr {48+($q&112)}] [expr {8+($q&7)}] [expr {48+(($q+40)&112)}] [expr {136+($q&31)}]]
 if {$t&256} {lset xy 1 [expr {40+($q&15)}];lset xy 3 [expr {168+($q&7)}];lset xy 5 [expr {176+($q&7)}];if {($q&15)<12} {lset xy 4 [lindex $xy 2]}}
 if {$t&128} {set xy [concat [lrange $xy 4 5] [lrange $xy 2 3] [lrange $xy 0 1]]} elseif {$t&256} {set xy [concat [lrange $xy 0 1] [lrange $xy 4 5] [lrange $xy 2 3]]}
 if {$::env(PROFILE) eq "edges"} {
  if {$t==100} {lset xy 0 0;lset xy 2 240;lset xy 4 239}
  if {$t==102} {lset xy 0 1;lset xy 2 15;lset xy 4 240}
  if {$t==104} {lset xy 5 112}
  if {$t==106} {lset xy 5 120}
 }
 if {($::env(PROFILE) eq "pair" && $t>=64 && $t<180) || ([string match revisit* $::env(PROFILE)] && $t>=64 && $t<126)} {
  set x [expr {64+4*($t&12)}]
  set y [expr {$t>=80 && $t<112?97+(($t>>1)&3):8}]
  set yy [expr {$y+4}]
  if {$t&2} {set temp $y;set y $yy;set yy $temp}
  set xy [list $x $y $x $yy 160 176]
 }
 if {[string match cross* $::env(PROFILE)] && $t>=64 && $t<180} {
  set x [expr {64+4*($t&12)}]
  set xy [list $x 8 $x 12 160 176]
  if {$t==94} {lset xy 5 112}
  if {$t==146} {set xy [list 160 100 160 104 160 176]}
 }
 if {$::env(PROFILE) eq "middle" && $t>=262 && $t<302} {
  lset xy 0 96
  lset xy 1 [expr {89+(($t>>1)&15)}]
  if {($t>=266 && $t<274) || ($t>=282 && $t<290)} {
   lset xy 2 112;lset xy 3 168;lset xy 4 112
   lset xy 5 [expr {$t<274?171:179}]
  }
 }
 if {$::env(PROFILE) eq "unions"} {
  if {$t>=64 && $t<132} {
   set d [expr {($t-64)/4}]
   set ya [expr {8+$d}];set yb 8
   if {$t&2} {set temp $ya;set ya $yb;set yb $temp}
   set xy [list 96 $ya 96 $yb 160 176]
  } elseif {$t>=162 && $t<230} {
   set d [expr {($t-162)/4}]
   set ya [expr {168+$d}];set yb 168
   if {$t&2} {set temp $ya;set ya $yb;set yb $temp}
   set xy [list 49 40 96 $ya 96 $yb]
  }
 }
 return $xy
}
proc overlay_expected {tag xy {mask 7}} {
 global expected bitmap composite
 set k "$tag,$xy,$mask"
 if {[info exists composite($k)]} {return $composite($k)}
 set data $expected($tag)
 for {set a 0} {$a<3} {incr a} {
  if {!($mask&(1<<$a))} continue
  set x [lindex $xy [expr {2*$a}]];set basey [lindex $xy [expr {2*$a+1}]]
  for {set y 0} {$y<16} {incr y} {
   set off [expr {($basey+$y)*128+$x/2}]
   set end [expr {$off+7+($x&1)}]
   binary scan [string range $data $off $end] cu* dst
   set so [expr {$y*24+$a*8}]
   binary scan [string range $bitmap $so [expr {$so+7}]] cu* src
   for {set i 0} {$i<16} {incr i} {
    set b [lindex $src [expr {$i/2}]]
    set c [expr {$i&1?$b&15:$b>>4}]
    if {!$c} continue
    set j [expr {($i+($x&1))/2}]
    set old [lindex $dst $j]
    lset dst $j [expr {($i+($x&1))&1?($old&240)|$c:($old&15)|($c<<4)}]
   }
   set data [string replace $data $off $end [binary format c* $dst]]
  }
 }
 set composite($k) $data
 return $data
}
proc receipt_xy {p} {
 list [byte [expr {0xc203+$p}]] [byte [expr {0xc210+$p}]] [byte [expr {0xc213+$p}]] [byte [expr {0xc216+$p}]] [byte [expr {0xc2f0+$p}]] [byte [expr {0xc2f3+$p}]]
}
proc page_expected {p} {
 global expected
 set tag [byte [expr {0xc030+$p}]]
 if {[byte [expr {0xc200+$p}]]} {
  return [overlay_expected $tag [receipt_xy $p]]
 }
 return $expected($tag)
}
proc raster_safe {y {h 16}} {
 if {[byte 0xc24b]!=[byte 0xc006]} {
  return [expr {[byte 0xc26e]==0 && [byte 0xc25b]==[byte 0xc006] && [vr 2]==31+32*[byte 0xc006]}]
 }
 if {[byte 0xc26e]==2} {return [expr {$y>=([byte 0xc2ae]+8) && [byte 0xc27d]}]}
 set line [expr {[byte 0xc26e]?[byte 0xc2b5]:[byte 0xc29a]}]
 expr {$y+$h<=$line}
}
proc cache_ok {} {
 for {set p 0} {$p<3} {incr p} {
  if {[byte [expr {0xc033+$p}]]} {
   # Only current bitmap writer may be transient. All other valid pages exact.
   if {[byte 0xc014]>=2 && [byte 0xc24b]==$p} continue
   if {[debug read_block VRAM [expr {32768*$p}] 27136] ne [page_expected $p]} {return 0}
  }
 }
 return 1
}
proc sources_ok {} {
 global atlas colors patterns bitmap map pair
 if {[string match *ascii8 $::env(PROFILE)] && [debug read_block memory 0xc300 512] ne "$map$bitmap"} {return 0}
 if {![expr {[debug read_block VRAM 98304 27136] eq $atlas && [debug read_block VRAM 126976 512] eq $colors && [debug read_block VRAM 128000 512] eq $colors && [debug read_block VRAM 129024 128] eq $patterns}]} {return 0}
 for {set y 0} {$y<16} {incr y} {
  if {[debug read_block VRAM [expr {736*128+$y*128}] 24] ne [string range $bitmap [expr {$y*24}] [expr {$y*24+23}]]} {return 0}
 }
 for {set y 0} {$y<20} {incr y} {
  if {[debug read_block VRAM [expr {736*128+$y*128+24}] 16] ne [string range $pair [expr {$y*16}] [expr {$y*16+15}]]} {return 0}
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
proc preline {} {expr {[byte 0xc27d]==2?112:[byte 0xc2ae]}}
proc sat_ok {table} {
 set top [sat_ref 0];set bottom [sat_ref 1]
 expr {[debug read_block VRAM 127488 128] eq $top && [debug read_block VRAM 128512 128] eq $bottom &&
 [vr 5]==($table?239:231) && [vr 6]==63 && [vr 11]==3 && ([vr 1]&2)==2 &&
 ([vr 8]&2)==0 && [vr 19]==($table?112:([byte 0xc27d]?[preline]:([byte 0xc27a]==1?[byte 0xc29a]:112))) && [vr 23]==0 && ([vr 18]&15)==([byte 0xc00a]&15) &&
 [vr 2]==31+32*[byte 0xc006]}
}
proc restore_geometry {op} {
 if {$op==12} {
  for {set a 0} {$a<2} {incr a} {
   for {set b [expr {$a+1}]} {$b<3} {incr b} {
    set x [byte [expr {0xc2d6+$a}]]
    set ya [byte [expr {0xc2d9+$a}]]
    set yb [byte [expr {0xc2d9+$b}]]
    if {!($x&15) && $x==[byte [expr {0xc2d6+$b}]] && abs($ya-$yb)<=16} {
     return [list $x [expr {$ya<$yb?$ya:$yb}] 16 [expr {16+abs($ya-$yb)}]]
    }
   }
  }
  error "merge command without exact old pair"
 }
 set i [expr {$op&3}]
 set x [byte [expr {0xc2d6+$i}]]
 set y [byte [expr {0xc2d9+$i}]]
 set dx [expr {$op&4?($x&240)+16:$x&254}]
 set w [expr {$op&4?(($x&15)+1)&254:16-($x&14)}]
 return [list $dx $y $w 16]
}
proc cmd_ok {} {
 global tilemap
 set actual {};for {set j 32} {$j<=46} {incr j} {lappend actual [vr $j]}
 if {[byte 0xc014]==2} {
  set p [byte 0xc24b];set tag [byte 0xc24a];set op [byte 0xc274]
  set i [expr {$op&3}]
  if {$op ni {0 1 2 4 5 6 8 9 10 12 13}} {return 0}
  set h 16
  if {$op<8 || $op==12} {
   lassign [restore_geometry $op] x y w h
   set sx [expr {[lindex $tilemap [expr {($tag+$x/16)&127}]]*16+($x&15)}]
   set want [list $sx 0 $y 3 $x 0 $y $p $w 0 $h 0 0 0 208]
  } elseif {$op==13} {
   set x [byte 0xc2d0];set ya [byte 0xc2d3];set yb [byte 0xc2d4]
   if {$x&15 || $x!=[byte 0xc2d1] || abs($ya-$yb)!=4 || ($ya>$yb?$ya:$yb)>=112} {return 0}
   set y [expr {($ya<$yb?$ya:$yb)}];set h 20
   set want [list [expr {$ya<$yb?48:64}] 0 224 2 $x 0 $y $p 16 0 20 0 0 0 152]
  } else {
   set x [byte [expr {0xc2d0+$i}]]
   set y [byte [expr {0xc2d3+$i}]]
   set want [list [expr {16*$i}] 0 224 2 $x 0 $y $p 16 0 16 0 0 0 152]
  }
  set idx [byte 0xc251]
  set addr [expr {$idx<[byte 0xc2c5]?0xc500+16*$idx:0xc040}]
  set desc [bytes $addr 15]
  if {$op<8 || $op==12} {
   set advance [expr {[lindex $actual 2]-[lindex $want 2]}]
   if {$advance>=0 && $advance<=$h && [lindex $actual 6]==[lindex $want 6]+$advance && [lindex $actual 10]==$h-$advance} {
    lset actual 2 [lindex $want 2];lset actual 6 [lindex $want 6];lset actual 10 $h
   }
  }
  if {$desc ne $want || $actual ne $want} {
   if {![info exists ::first_cmd_mismatch]} {set ::first_cmd_mismatch 1; puts stderr "CMD MISMATCH: op=$op actual=$actual expected=$want ram=$desc"}
   return 0
  }
  return [expr {$actual eq $want && [byte [expr {0xc033+$p}]] && [word 0xc000]==[word 0xc240]+([byte 0xc26e]==2) && [raster_safe $y $h]}]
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
  set tile [byte [expr {0xc2e8+$part-2}]]
  set sx [expr {16*[lindex $tilemap [expr {($o+$tile)&127}]]}]
  set dx [expr {16*$tile}];set w 16;set sp 3
 }
 set want [list $sx 0 $line $sp $dx 0 $line $p $w 0 $h 0 0 0 208]
 set desc [bytes [expr {$part>0 && $part<[byte 0xc2c8]?0xc600+16*$part:0xc040}] 15]
 expr {$desc eq $want && $actual eq $want && $p!=[byte 0xc006] && ![byte [expr {0xc033+$p}]] &&
 [byte [expr {0xc033+$source}]] && $source!=$p &&
 [byte [expr {0xc030+$source}]]==(($o+($right?-1:1))&127) && $h>0 && $line+$h<=212}
}
proc part_ok {} {
 global expected
 if {[byte 0xc014]==2} {
  set p [byte 0xc24b];set tag [byte 0xc24a];set op [byte 0xc274]
  set h 16;set w 8
  if {$op<8 || $op==12} {
   lassign [restore_geometry $op] dx y width h
   set x [expr {$dx/2}];set w [expr {$width/2}]
   set exp $expected($tag)
  } elseif {$op==13} {
   set xy [position_ref [word 0xc240]]
   set x [expr {[lindex $xy 0]/2}];set y [expr {([lindex $xy 1]<[lindex $xy 3]?[lindex $xy 1]:[lindex $xy 3])}];set h 20
   set exp [overlay_expected $tag $xy 3]
  } else {
   set i [expr {$op&3}]
   set dx [byte [expr {0xc2d0+$i}]]
   set x [expr {$dx/2}];set w [expr {8+($dx&1)}]
   set y [byte [expr {0xc2d3+$i}]]
   set xy [position_ref [word 0xc240]]
   set exp [overlay_expected $tag $xy [expr {(1<<($i+1))-1}]]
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
   set x [expr {8*[byte [expr {0xc2e8+$part-2}]]}]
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
 if {[byte 0xc014]==4} {
  global expected
  set tag [byte [expr {0xc030+$p}]]
  set x [position_ref [word 0xc07a]]
  if {$want} {set new [overlay_expected $tag $x]} else {set new $expected($tag)}
  set old [page_expected $p]
  set raw [debug read_block VRAM [expr {32768*$p}] 27136]
  set top [expr {[byte 0xc2b3]*128-1}]
  return [expr {[byte 0xc27d] && [byte 0xc266]==255 && [string range $raw 0 $top] eq [string range $new 0 $top] && [string range $raw [expr {$top+1}] end] eq [string range $old [expr {$top+1}] end] }]
 }
 expr {[byte [expr {0xc200+$p}]]==$want && (!$want || [receipt_xy $p] eq [position_ref [word 0xc07a]])}
}
# Stable schema with full independent counters and state.
proc log_event {event {special 1}} {
 global fh
 set sel [vr 15]
 if {$event ne "end"} {
  set inirq [expr {$event in {tick hold ovstage reject line early predeadline prefault late top pub fence ovdrop}}]
  set special [expr {$special && $sel==($inirq?1:2)}]
 } else {set special [expr {$special && ($sel==1 || $sel==2)}]}
 set meta [list [word 0xc000] [word 0xc002] [word 0xc004] [byte 0xc006] [byte 0xc007] [word 0xc070] [word 0xc072] [byte 0xc00a] [byte 0xc00b] [byte 0xc00c] [byte 0xc00d] [word 0xc074] [byte 0xc00f] [byte 0xc010] [word 0xc011] {*}[bytes 0xc013 8] [word 0xc01b] [word 0xc01d] [word 0xc01f] [word 0xc021] [word 0xc023] [word 0xc025] [byte 0xc02b] [byte 0xc02c] [byte 0xc02d] [byte 0xc02f] {*}[bytes 0xc030 6] [byte 0xc036] [byte 0xc037] [word 0xc038] [word 0xc03a] [word 0xc03c] [word 0xc064] [word 0xc066] [word 0xc068] [word 0xc07a] [byte 0xc07c] [word 0xc060] [word 0xc062] [byte 0xc07d] [vs 2] [vr 2] [vr 18] [vr 5] [debug read "PSG regs" 8] {*}[bytes 0xc200 6] [byte 0xc206] {*}[bytes 0xc2e8 4] [word 0xc209] [word 0xc240] [word 0xc242] [word 0xc244] {*}[bytes 0xc246 2] [word 0xc248] {*}[bytes 0xc24a 11] [word 0xc255] [word 0xc257] [word 0xc259] [byte 0xc25b] [word 0xc25c] {*}[bytes 0xc210 9] {*}[bytes 0xc260 8] [word 0xc268] [vr 19] [byte 0xc26d] [byte 0xc26e] {*}[bytes 0xc2dc 6] [byte 0xc274] [byte 0xc275] [word 0xc276] [word 0xc278] [byte 0xc27a] [word 0xc27b] [byte 0xc27d] [byte 0xc27e] [word 0xc280] [word 0xc282] [byte 0xc29a] [byte 0xc2ac] [byte 0xc2ad] [byte 0xc2ae] [byte 0xc2af] [byte 0xc2b0] [byte 0xc2b2] [byte 0xc2b3] [byte 0xc2b5] [byte 0xc2b6] [byte 0xc2b7] [byte 0xc2b8] [byte 0xc2b9] [word 0xc2ba] [byte 0xc2c5] [word 0xc2c6] [byte 0xc2c8] [word 0xc2c9] {*}[bytes 0xc2cb 4] {*}[bytes 0xc2f0 6] {*}[bytes 0xc2e8 6] {*}[bytes 0xc2dc 9] {*}[bytes 0xc2fc 4] [byte 0xc2f8] [vr 15] [vr 1]]
 puts $fh [join [concat [list $event [machine_info time]] $meta [list [cache_ok] [sources_ok] $special]] "\t"]
 if {$::env(PROFILE) eq "badstatus" && $event ne "end" && !$inirq && $sel!=2} {
  log_event end
  close $fh
  exit
 }
}
if {[string match *ascii8 $::env(PROFILE)]} {
 debug set_bp $::env(BANK) {} {
  set bank_ok [expr {[debug read_block memory 0xa000 512] eq "$map$bitmap" && [debug read_block memory 0xc300 512] eq "$map$bitmap"}]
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
debug set_bp $::env(FENCE) {} {if {$started} {log_event fence [expr {([vs 2]&1)==0 && ([vs 2]&64)!=0 && [byte 0xc014] in {0 4} && ![byte 0xc013]}]}}
debug set_bp $::env(LINE) {} {
 if {$started} {
  log_event line [sat_ok 1]
 }
}
debug set_bp $::env(EARLY) {} {
 if {$started} {log_event early [expr {[vr 5]==([byte 0xc29a]>=112?239:231) && [vr 19]==[byte 0xc29a] && !([vs 2]&64)}]}
}
debug set_bp $::env(STREAMPREP) {} {
 if {$started} {log_event streamprep [expr {[byte 0xc014]==1 && [byte 0xc013] && ![byte 0xc01a] && [byte 0xc2c8]>=2 && [byte 0xc2c8]<=2+[byte 0xc206]}]}
}
debug set_bp $::env(PREBUILD) {} {
 if {$started} {log_event prebuild [expr {[byte 0xc2c5]>0 && [byte 0xc2c5]<=[byte 0xc250] && [byte 0xc014] in {1 4}}]}
}
debug set_bp $::env(PREBEGIN) {} {
 if {$started} {log_event prebegin [expr {[byte 0xc26e]==2 && [byte 0xc014]==2 && [vr 19]==[preline] && !([vs 2]&1) && [word 0xc240]+1==[word 0xc000] && [byte 0xc27d]}]}
}
debug set_bp $::env(PREDEADLINE) {} {
 if {$started} {
  log_event predeadline [expr {[vr 5]==([byte 0xc2ae]>=112?239:231) && [vr 19]==[byte 0xc2ae] && !([vs 2]&64) && ![byte 0xc24d]}]
  if {[word 0xc000]==$::env(TICKS)} {log_event end;close $fh;exit}
 }
}
debug set_bp $::env(PREFAULT) {} {
 if {$started} {
  log_event prefault [expr {([vr 1]&64)==0 && [byte 0xc254] && [byte 0xc24d] && $::env(PROFILE) eq "badpre"}]
  if {$::env(PROFILE) eq "badpre"} {log_event end;close $fh;exit}
 }
}
debug set_bp $::env(LATE) {} {
 if {$started} {log_event late [expr {[vr 5]==239 && [vr 19]==[byte 0xc2b5] && !([vs 2]&64)}]}
}
debug set_bp $::env(TOP) {} {
 if {$started} {
  log_event top [expr {([vs 2]&64)!=0 && [vr 5]==231 && [debug read_block VRAM 127488 128] eq [sat_ref 0]}]
 }
}
debug set_bp $::env(OVSTAGE) {} {
 if {$started} {log_event ovstage [expr {([word 0xc000]&1)==0 && [word 0xc240]==[word 0xc000] && [word 0xc242]==[word 0xc070] && [word 0xc244]==[word 0xc074] && [byte 0xc246]==[byte 0xc00d] && [byte 0xc247]==[byte 0xc02f] && [byte [expr {0xc033+[byte 0xc24b]}]]}]}
}
debug set_bp $::env(PLAN) {} {if {$started} {log_event plan [expr {[byte 0xc2a7] && [word 0xc240]==[word 0xc000] && !([vs 2]&1)}]}}
debug set_bp $::env(OVBEGIN) {} {
 if {$started} {log_event ovbegin [expr {[word 0xc240]==[word 0xc000] && !([vs 2]&1) && [byte 0xc014]==2 && [byte 0xc25b]==[byte 0xc006] && [vr 19]==112}]}
}
debug set_bp $::env(OVRESUME) {} {
 if {$started} {log_event ovresume [expr {[byte 0xc26e]==1 && [byte 0xc014]==2 && [vr 19]==[byte 0xc2b5] && !([vs 2]&1) && [word 0xc240]==[word 0xc000]}]}
}
debug set_bp $::env(OVDONE) {} {
 if {$started} {
  set pre [expr {[byte 0xc26e]==2}]
  log_event ovdone [expr {[word 0xc240]+$pre==[word 0xc000] && !([vs 2]&1) && [byte 0xc24e]==!$pre && ![byte 0xc014] && (!$pre || [byte 0xc27d])}]
  if {$pre} {capture_frame [word 0xc000]}
 }
}
debug set_bp $::env(COSTREJECT) {} {
 if {$started} {log_event costreject [expr {![byte 0xc24d] && ![byte 0xc014] && ![byte 0xc013]}]}
}
debug set_bp $::env(REJECT) {} {
 if {$started} {log_event reject [expr {![byte 0xc24d] && ![byte 0xc014] && ![byte 0xc013]}]}
}
debug set_bp $::env(OVDROP) {} {if {$started} {log_event ovdrop}}
proc capture_frame {n} {
 if {([string match cross* $::env(PROFILE)] && $n>=65 && $n<=181) || ([string match revisit* $::env(PROFILE)] && $n>=65 && $n<=181) || ($::env(PROFILE) eq "pair" && $n>=65 && $n<=181) || ($::env(PROFILE) eq "middle" && $n>=263 && $n<=303) || ($::env(PROFILE) eq "unions" && (($n>=65 && $n<=133) || ($n>=163 && $n<=231))) || $n in {16 17 18 32 33 60 101 103 105 107 109 111 113 115 117 128 129 161 163 165 181 183 191 201 213 221 239 255 260 261 301 321 401 500 580 581 700 701 1000 1001 1300 1301 1600 1601 1800}} {
  set file [open "$::env(CAPTURE)-$n.bin" wb]
  puts -nonewline $file [debug read_block VRAM [expr {32768*[byte 0xc006]}] 27136]
  puts -nonewline $file [debug read_block VRAM 127488 128]
  puts -nonewline $file [debug read_block VRAM 128512 128]
  close $file
 }
}
debug set_bp $::env(PUB) {} {
 if {$started} {
  log_event pub [expr {[sat_ok 0] && [pub_bitmap_ok]}]
  set n [word 0xc000]
  if {[byte 0xc014]!=4} {
   capture_frame $n
   if {$n==$::env(TICKS)} {log_event end;close $fh;exit}
  }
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
