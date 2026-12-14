"""Inject both directions on an idle VDP, then check every visible opaque pixel."""
from pathlib import Path
import tempfile,sys
root=Path(__file__).resolve().parents[3]
sys.path.insert(0,str(root/'tests/framework'))
from openmsx_session import run_openmsx
rom=root/'build/gng/gng-ascii8-s5.rom'
with tempfile.TemporaryDirectory() as tmp:
    w=Path(tmp)
    script=w/'both.tcl'
    script.write_text('set w {'+tmp+'}\n'+r"""
set throttle off
set t 0
set probe 0
debug set_bp 0x1984 {[debug read memory 0]==195} {incr t}
debug set_bp 0xec48 {$t>20 && !$probe && [debug read memory 0xe760]} {
 set dx [debug read memory 0xe777]
 if {$dx>127} {incr dx -256}
 if {$dx<=4 && $dx>=-7} {
  set probe 1
  set i 0xc200
  foreach {x k} {40 120 48 122 96 140 104 142 -3 120 160 132 168 134 200 144 208 146} {
   debug write memory $i 79
   incr i
   debug write memory $i [expr {$x+8-$dx}]
   incr i
   debug write memory $i $k
   incr i
  }
  debug write memory $i 208
 }
}
debug set_bp 0xec4b {$probe==1} {
 if {[debug read memory 0xe790]==9} {
  set probe 2
  set addr [expr {32768*[debug read memory 0xe761]+80*128}]
  after time 0.003 {
   set f [open "$w/pixels" wb]
   puts -nonewline $f [debug read_block VRAM $addr 2048]
   close $f
   exit
  }
 } else {set probe 0}
}
after time 28 {exit}
""")
    run_openmsx(w,rom,script,'ASCII8')
    data=(w/'pixels').read_bytes().hex()
    table=rom.read_bytes()[0x7e680:][:2048].hex()
    count=0
    for x,k in [(40,120),(48,122),(96,140),(104,142),(-3,120),(160,132),(168,134),(200,144),(208,146)]:
        for y in range(16):
            for j in range(max(-x,0),8):
                ink=table[256*y+(k-120)*4+j]
                if ink!='0':
                    assert data[256*y+x+j]==ink,(x,y,k,j,ink,data[256*y+x+j])
                    count+=1
    print(count,'opaque pixels OK')
