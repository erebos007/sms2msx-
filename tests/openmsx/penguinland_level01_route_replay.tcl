# Cold-start route on the production ROM. Inputs are MSX key transitions.
# Debugger operations only observe gameplay, collision and the ending panel.
set throttle off
set save_settings_on_exit false
set auto_enable_reverse false
set mute on
set minframeskip 15
set scanline 0
set speed 500
set evidence [open $::env(PROBE_OUT) w]
set phase boot
set last -1
set first 0
set original_score 0
set remaining_time -1
set push18_target 155
source [file join [file dirname [info script]] penguinland_telemetry.tcl]
proc byte addr {debug read memory $addr}
proc word addr {expr {[byte $addr]+256*[byte [expr {$addr+1}]]}}
proc check_video_layout {} {
    if {[debug read {VDP regs} 5] ni {87 95}} {
        puts $::evidence "FAIL SAT page selection"
        close $::evidence
        exit 1
    }
    set expected_layout {1 98 3 255 4 7 6 20 7 0 10 1 11 1}
    set mode [debug read {VDP regs} 0]
    set page [debug read {VDP regs} 2]
    if {$mode==6 && [info exists ::env(BITMAP_ATLAS)]} {
        if {$page ni {31 95}} {error "Unexpected bitmap page $page"}
    } else {
        lappend expected_layout 0 4 2 32
    }
    foreach {register expected} $expected_layout {
        set value [debug read {VDP regs} $register]
        if {$value!=$expected} {
            puts $::evidence "FAIL VDP register=$register actual=$value expected=$expected"
            flush $::evidence
            exit 1
        }
    }
}
proc enter next {
    global phase first last
    set phase $next
    set first $last
}
proc route {} {
    global evidence phase last first push18_target
    if {[byte [pl_result_addr 0x00]]==199} {
        set frame [word [pl_result_addr 0x07]]
        if {$phase eq "next_round"} {
            if {[byte $::env(ROUND_ADDR)]!=2 || $frame<2 ||
                $frame!=[word $::env(FRAME_ADDR)]} return
            set collision [debug read_block memory $::env(WORLD_ADDR) 3520]
            set map_crc [format %08x [zlib crc32 $collision]]
            set score [round_score]
            set lives [byte $::env(LIVES_ADDR)]
            set pass [expr {$map_crc eq "c9cd8d75" && $lives==3 &&
                            $score eq $::transition_score && [word [pl_result_addr 3]]==0}]
            puts $evidence "[expr {$pass ? "PASS" : "FAIL"}] Round 2 live map_crc=$map_crc score=$score lives=$lives"
            close $evidence
            exit [expr {!$pass}]
            return
        }
        if {$last>=0 && $frame<$last} {
            puts $evidence "FAIL life lost after f=$last phase=$phase"
            close $evidence
            exit 1
        }
        if {$phase ne "boot" && $frame-$first>240 && $first>0} {
            puts $evidence "FAIL route action stalled phase=$phase frame=$frame"
            close $evidence
            exit 1
        }
        if {$frame!=$last && $frame==[word $::env(FRAME_ADDR)]} {
            set last $frame
            set x [byte [pl_result_addr 0x01]]
            set y [word [expr {$::env(PLAYER_ADDR)+5}]]
            set egg_x [byte $::env(EGG_X_ADDR)]
            set egg_y [word $::env(EGG_Y_ADDR)]
            set scroll [word [pl_result_addr 0x03]]
            set grounded [byte [pl_result_addr 0x09]]
            set dig_phase [byte [pl_result_addr 0x2A]]
            set elapsed [expr {$frame-$first}]
            set bear [expr {$::env(BEAR_ADDR)}]
            set bx [byte [expr {$bear+13}]]
            set by [expr {[byte [expr {$bear+14}]]+$scroll}]
            puts $evidence "$phase f=$frame x=$x y=$y egg=$egg_x,$egg_y scroll=$scroll g=$grounded dig=$dig_phase miss=[word [pl_result_addr 0x0A]] bear=$bx,$by"
            flush $evidence
            if {[info exists ::env(DIG_TICKS_ADDR)] &&
                [byte $::env(DIG_TICKS_ADDR)]>0} {
                if {$elapsed>=4} {keymatrixup 4 8}
                return
            }
            switch -- $phase {
                boot {
                    if {$frame>=16} {
                        check_video_layout
                        # The former fixed RAM telemetry clobbered these deep world cells.
                        foreach {row col expected} {77 22 0 77 24 32 78 22 32 78 24 0} {
                            set address [expr {$::env(WORLD_ADDR)+32*$row+$col}]
                            if {[byte $address]!=$expected} {
                                puts $evidence "FAIL boot collision plane at row=$row col=$col"
                                flush $evidence
                                exit 1
                            }
                        }
                        keymatrixdown 8 128; enter approach
                    }
                }
                approach {if {$x>=145} {keymatrixup 8 128; enter settle}}
                settle {if {$elapsed>=19} {keymatrixdown 4 8; enter dig1}}
                dig1 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$dig_phase>=6 && $egg_y>=96} {keymatrixdown 8 128; enter jump_approach}
                }
                jump_approach {if {$x>=168} {keymatrixdown 8 1; enter cross}}
                cross {if {$x>=198} {keymatrixup 8 128; keymatrixup 8 1; enter cross_settle}}
                cross_settle {
                    if {$grounded && $elapsed>=20} {keymatrixdown 8 16; enter turn}
                }
                turn {
                    if {$elapsed>=2} {keymatrixup 8 16; keymatrixdown 4 8; enter dig2}
                }
                dig2 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$dig_phase>=12} {keymatrixdown 8 16; enter approach2}
                }
                approach2 {
                    if {$x<=198} {keymatrixup 8 16; enter settle2}
                }
                settle2 {
                    if {$grounded && $elapsed>=17} {keymatrixdown 4 8; enter dig3}
                }
                dig3 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=144 && $scroll>=64} {keymatrixdown 8 16; enter drop_approach}
                }
                drop_approach {
                    if {$x<=184} {keymatrixup 8 16; enter drop_settle}
                }
                drop_settle {
                    if {$egg_y>=176 && $scroll>=96 && $y==128 && $grounded} {
                        if {$x<184} {
                            # An airborne side contact can change the landing X.
                            keymatrixdown 8 128
                            enter drop_align
                        } elseif {$x<=197} {
                            keymatrixdown 4 8
                            enter dig4
                        }
                    }
                }
                drop_align {
                    if {$x>=185} {
                        keymatrixup 8 128
                        keymatrixdown 8 16
                        enter drop_face_left
                    }
                }
                drop_face_left {
                    if {$elapsed>=2} {
                        keymatrixup 8 16
                        enter drop_settle
                    }
                }
                dig4 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$dig_phase>=24} {keymatrixdown 8 16; enter approach4}
                }
                approach4 {
                    if {$x<=176} {keymatrixup 8 16; enter settle4}
                }
                settle4 {
                    if {$grounded && $y>=160 &&
                        (![info exists ::env(DIG_TICKS_ADDR)] || abs($by-192)>2 || $bx<=112)} {
                        keymatrixdown 4 8; enter cut4
                    }
                }
                cut4 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=192 && $elapsed>=28} {keymatrixdown 8 16; enter bypass}
                }
                bypass {
                    if {$grounded && $y==176 && $x>=153 && $x<=167 && $egg_x>=144 && $egg_x<160} {
                        keymatrixup 8 16; keymatrixdown 4 8; enter dig5
                    } elseif {$x<=151} {
                        keymatrixup 8 16; enter bypass_settle
                    }
                }
                bypass_settle {
                    if {$grounded && $y==176} {
                        if {$elapsed>=16 && (($x+8)>>4)==(($egg_x>>4)-1)} {
                            keymatrixdown 8 128; enter turn5
                        } elseif {(($x+8)>>4)==(($egg_x>>4)+1)} {
                            keymatrixdown 4 8; enter dig5
                        }
                    }
                }
                turn5 {
                    if {$elapsed>=2} {keymatrixup 8 128; keymatrixdown 4 8; enter dig5}
                }
                dig5 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=224} {enter next}
                    if {$elapsed>=48 && $grounded && $y==176 && $egg_y==192 &&
                        (($x+8)>>4)==(($egg_x>>4)+1)} {
                        keymatrixdown 4 8
                        enter dig5
                    }
                }
                next {
                    if {$egg_y>=224 && $scroll>=144 && $grounded} {
                        keymatrixdown 8 16
                        enter bridge
                    }
                }
                bridge {
                    if {$x<=134} {keymatrixup 8 16; enter bridge_land}
                }
                bridge_land {
                    if {[info exists ::env(DIG_TICKS_ADDR)] && $egg_x<142 && $y>=180 && !$grounded} {
                        if {$x>$egg_x-22} {keymatrixdown 8 16} else {keymatrixup 8 16}
                    }
                    if {$elapsed>=16 && $grounded && $y==208} {
                        keymatrixup 8 16
                        keymatrixdown 8 128
                        enter push_right9
                    }
                }
                push_right9 {
                    if {$egg_x>=167 && (($x+8)>>4)==9} {
                        keymatrixup 8 128; keymatrixdown 4 8; enter right_cut9
                    }
                }
                right_cut9 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=240 && $scroll>=160 && $egg_x>=160} {
                        keymatrixdown 8 128
                        enter runup10
                    }
                }
                runup10 {
                    if {$x>=154} {keymatrixdown 8 1; enter cross10}
                }
                cross10 {
                    if {$elapsed>=7} {keymatrixup 8 1}
                    if {$x>=174} {keymatrixup 8 129; enter land10}
                }
                land10 {
                    if {[info exists ::env(DIG_TICKS_ADDR)] && $grounded &&
                        $y==208 && $x>=182 && $egg_x>=198} {
                        keymatrixdown 8 1
                        # Keep the egg farther right after this alternate descent.
                        set push18_target 162
                        enter unmount10
                        return
                    }
                    if {$grounded && $y==224 &&
                        (![info exists ::env(DIG_TICKS_ADDR)] || $elapsed>=8)} {
                        set pcol [expr {($x+8)>>4}]
                        set ecol [expr {$egg_x>>4}]
                        if {$pcol==$ecol-1} {keymatrixdown 4 8; enter cut10}
                        if {$pcol==$ecol+1} {keymatrixdown 8 16; enter turn10}
                    }
                }
                unmount10 {
                    if {$elapsed>=2} {keymatrixup 8 1}
                    if {$grounded && $y==224} {enter land10}
                }
                turn10 {
                    if {$elapsed>=2} {keymatrixup 8 16; keymatrixdown 4 8; enter cut10}
                }
                cut10 {
                    if {$elapsed==3} {keymatrixup 4 8; keymatrixdown 8 129}
                    if {$elapsed==10} {keymatrixup 8 1}
                    if {$x>=184} {keymatrixup 8 128}
                    if {[info exists ::env(DIG_TICKS_ADDR)] && $grounded && $y==224 && $x<190 && $egg_y>=270} {
                        keymatrixup 4 8
                        keymatrixdown 8 129
                        enter cross18
                    } elseif {$egg_y>=288 && $scroll>=208} {
                        if {$x>194 && $y==224} {
                            keymatrixdown 8 16; enter descend18
                        } else {enter contact18}
                    }
                }
                cross18 {
                    if {$elapsed>=7} {keymatrixup 8 1}
                    if {$x>=192} {keymatrixup 8 129; enter contact18}
                }
                descend18 {
                    if {$x<=193} {keymatrixup 8 16; enter contact18}
                }
                contact18 {
                    if {$grounded && $y>=256 && $elapsed>=16} {
                        keymatrixdown 8 16; enter push18
                    }
                }
                push18 {
                    if {$egg_x<=$push18_target} {keymatrixup 8 16; enter settle18}
                }
                settle18 {
                    if {$grounded && $y==272 && $elapsed>=16 && (($x+8)>>4)==(($egg_x>>4)+1)} {
                        keymatrixdown 4 8; enter cut18
                    }
                }
                cut18 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=336 && $scroll>=256} {
                        keymatrixdown 8 16
                        enter descend21
                    }
                }
                descend21 {
                    if {$x<=135 && $y>=290} {keymatrixup 8 16; enter settle21}
                }
                settle21 {
                    if {$grounded && $y==320 && $elapsed>=16 && (($x+8)>>4)==8} {
                        keymatrixdown 8 128; enter turn21
                    }
                }
                turn21 {
                    if {$elapsed>=2} {keymatrixup 8 128; keymatrixdown 4 8; enter cut21}
                }
                cut21 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=368 && $scroll>=288} {
                        keymatrixdown 8 128
                        enter runup23
                    }
                }
                runup23 {
                    if {$x>=138} {keymatrixdown 8 1; enter cross23}
                }
                cross23 {
                    if {$elapsed>=6} {keymatrixup 8 1}
                    if {$x>=156} {keymatrixup 8 129; enter settle23}
                }
                settle23 {
                    if {$grounded && $y==352 && $elapsed>=16 && abs((($x+8)>>4)-($egg_x>>4))==1} {
                        keymatrixdown 8 [expr {($x+8)<$egg_x ? 128 : 16}]; enter turn23
                    }
                }
                turn23 {
                    if {$elapsed>=2} {keymatrixup 8 144; keymatrixdown 4 8; enter cut23}
                }
                cut23 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=416 && $scroll>=336} {
                        keymatrixdown 8 128
                        enter descend26
                    }
                }
                descend26 {
                    if {$x>=171} {keymatrixup 8 128; enter contact26}
                }
                contact26 {
                    if {$grounded && $y>=384 && $elapsed>=16} {
                        keymatrixdown 8 16; enter push26
                    }
                }
                push26 {
                    if {$egg_x<=155} {keymatrixup 8 16; enter settle26}
                }
                settle26 {
                    if {$grounded && $y==400 && $elapsed>=16 && (($x+8)>>4)==(($egg_x>>4)+1)} {
                        keymatrixdown 4 8; enter cut26
                    }
                }
                cut26 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=448 && $scroll>=368} {
                        keymatrixdown 8 128
                        enter upper28
                    }
                }
                upper28 {
                    if {$x>=172} {keymatrixup 8 128; enter upper28_settle}
                }
                upper28_settle {
                    if {$grounded && $y==400 && $elapsed>=16 && (($x+8)>>4)==11} {
                        keymatrixdown 8 16; enter upper28_turn
                    }
                }
                upper28_turn {
                    if {$elapsed>=2} {
                        set ::cut_start $dig_phase
                        keymatrixup 8 16; keymatrixdown 4 8; enter upper28_cut
                    }
                }
                upper28_cut {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {(($dig_phase-$::cut_start)&255)>=6} {keymatrixdown 8 16; enter descend28}
                }
                descend28 {
                    if {$x<=165} {keymatrixup 8 16; enter settle28}
                }
                settle28 {
                    if {$grounded && $y==432 && $elapsed>=16 && (($x+8)>>4)==(($egg_x>>4)+1)} {
                        keymatrixdown 4 8; enter cut28
                    }
                }
                cut28 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=496 && $scroll>=416} {
                        keymatrixdown 8 16
                        enter descend31
                    }
                }
                descend31 {
                    if {$x<=148} {keymatrixup 8 16; enter contact31}
                }
                contact31 {
                    if {$egg_y>=512 && $scroll>=432} {
                        keymatrixdown 8 128
                        enter approach32
                    }
                }
                approach32 {
                    if {$x>=150} {keymatrixup 8 128; enter contact32}
                }
                contact32 {
                    if {$grounded && $y==480 && $x<157 && $elapsed>=16} {
                        keymatrixdown 8 128; enter nudge32
                    }
                    if {$grounded && $y==496} {keymatrixdown 8 128; enter push32}
                }
                nudge32 {
                    if {$x>=157} {keymatrixup 8 128; enter contact32}
                }
                push32 {
                    if {$egg_x>=198 || $egg_y>512} {keymatrixup 8 128; enter crumble33}
                }
                crumble33 {
                    if {$egg_y>=576 && $scroll>=496} {
                        keymatrixdown 8 128
                        enter approach36
                    }
                }
                approach36 {
                    if {$x>=185} {keymatrixup 8 128; enter drop36}
                }
                drop36 {
                    if {$y>=514} {keymatrixdown 8 16; enter left36}
                }
                left36 {
                    if {$x<=180} {keymatrixup 8 16; enter settle36}
                }
                settle36 {
                    if {$grounded && $y==560 && $elapsed>=16 && (($x+8)>>4)==11} {
                        keymatrixdown 8 128; enter turn36
                    }
                }
                turn36 {
                    if {$elapsed>=2} {keymatrixup 8 128; keymatrixdown 4 8; enter cut36}
                }
                cut36 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=608 && $scroll>=528} {

                        if {($x+8)<$egg_x} {keymatrixdown 8 128; enter approach38}
                        if {($x+8)>=$egg_x} {keymatrixdown 8 16; enter approach38_right}
                    } elseif {$elapsed>=46 && $egg_x>=208 && $grounded} {
                        keymatrixdown 8 128; enter runup36
                    }
                }
                runup36 {
                    if {$x>=185} {keymatrixdown 8 1; enter cross36}
                }
                cross36 {
                    if {$elapsed>=7} {keymatrixup 8 1}
                    if {$x>=217} {keymatrixup 8 129; enter land36}
                    if {$elapsed>=45 && $grounded && $x>=205 && $egg_x>=224} {
                        keymatrixdown 8 1; enter rebound36
                    }
                }
                rebound36 {
                    if {$elapsed==6} {keymatrixup 8 1}
                    if {$x>=222} {keymatrixup 8 129; enter land36}
                }
                land36 {
                    if {$egg_y>576} {enter cut36}
                    if {$grounded && $y==560 && $elapsed>=16} {keymatrixdown 8 16; enter push36}
                    if {$grounded && $y==544 && $elapsed>=16 && $x>226} {
                        keymatrixdown 8 16; enter shelf36
                    }
                }
                shelf36 {
                    if {$x<=225} {keymatrixup 8 16; enter land36}
                }
                push36 {
                    if {$egg_y>576 || $egg_x<=201} {keymatrixup 8 16; enter cut36}
                }
                approach38 {
                    if {$x>=191} {keymatrixup 8 128; enter settle38}
                }
                approach38_right {
                    if {$x<=194} {enter center38}
                }
                center38 {
                    if {$x<=192 || $y>=575} {keymatrixup 8 16; enter settle38}
                }
                settle38 {
                    if {$egg_y>=624 && $scroll>=544} {
                        keymatrixdown 8 16; enter approach39
                    }
                }
                approach39 {
                    if {$x<=169} {keymatrixup 8 16; enter land39}
                }
                land39 {
                    if {$grounded && $y==608 && $elapsed>=24 && abs((($x+8)>>4)-($egg_x>>4))==1} {
                        keymatrixdown 8 [expr {($x+8)<$egg_x ? 128 : 16}]; enter turn39
                    }
                }
                turn39 {
                    if {$elapsed>=2} {keymatrixup 8 144; keymatrixdown 4 8; enter cut39}
                }
                cut39 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=656 && $scroll>=576} {
                        keymatrixdown 8 16; enter push41
                    }
                }
                push41 {
                    if {$egg_x>176 && $x<=151} {keymatrixup 8 16; enter align41}
                }
                align41 {
                    if {$grounded && $y==640 && $elapsed>=16} {keymatrixdown 8 128; enter approach41}
                }
                approach41 {
                    if {$egg_x>=198} {keymatrixup 8 128; enter settle41}
                }
                settle41 {
                    if {$grounded && $y==640 && $elapsed>=16 && (($x+8)>>4)==11 && ($egg_x>>4)==12} {
                        keymatrixdown 4 8; enter cut41
                    }
                }
                cut41 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=672 && $scroll>=592} {
                        keymatrixdown 8 128; enter approach42_right
                    }
                }
                approach42_right {
                    if {$x>=189} {keymatrixup 8 128; enter contact42_right}
                }
                contact42_right {
                    if {$egg_x>=213 && $grounded && $y==656 && $elapsed>=16 && (($x+8)>>4)==12} {
                        keymatrixdown 8 128; enter turn42_right
                    }
                    if {$elapsed>=40 && $egg_x>=213 && $grounded && $y==640} {
                        keymatrixdown 8 128; enter reapproach42_right
                    }
                    if {$elapsed>=55 && $egg_x<213 && $grounded && $y==656 && $x<190} {
                        keymatrixdown 8 128; enter push42_right
                    }
                }
                reapproach42_right {
                    if {$x>=189} {keymatrixup 8 128; enter contact42_right}
                }
                push42_right {
                    if {$egg_x>=214} {keymatrixup 8 128; enter contact42_right}
                }
                turn42_right {
                    if {$elapsed>=2} {keymatrixup 8 128; keymatrixdown 4 8; enter cut42_right}
                }
                cut42_right {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=720 && $scroll>=640} {
                        keymatrixdown 8 128; enter approach45_right
                    }
                }
                approach45_right {
                    if {$x>=207} {keymatrixup 8 128; enter contact45_right}
                }
                contact45_right {
                    if {$egg_y>=736 && $scroll>=656} {
                        enter land45_shelf
                    }
                    if {$grounded && $y==688 && $x>210 && $elapsed>=20} {
                        keymatrixdown 8 16; enter nudge45_right
                    }
                    if {$grounded && $y==704 && $x+8>$egg_x && $elapsed>=30} {
                        keymatrixdown 8 16; enter push45_right
                    }
                }
                land45_shelf {
                    if {$grounded && $y==704 && $elapsed>=16} {
                        keymatrixdown 8 16; enter runup46_left
                    }
                }
                runup46_left {
                    if {$x<=199} {keymatrixdown 8 1; enter cross46_left}
                }
                cross46_left {
                    if {$x<=185 || ($grounded && $y==720 && $elapsed>=20)} {keymatrixup 8 17; enter land46_left}
                }
                land46_left {
                    if {$grounded && $y==720 && $elapsed>=16 && abs((($x+8)>>4)-($egg_x>>4))==1} {
                        keymatrixdown 8 [expr {($x+8)<$egg_x ? 128 : 16}]; enter turn46_left
                    }
                }
                turn46_left {
                    if {$elapsed>=2} {keymatrixup 8 144; keymatrixdown 4 8; enter cut46}
                }
                cut46 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=752 && $scroll>=672} {
                        keymatrixdown 8 16; enter contact47
                    }
                }
                contact47 {
                    if {$egg_y>=768 || ($grounded && $y==736)} {keymatrixup 8 16; enter land47}
                }
                land47 {
                    if {$grounded && $y==736 && $elapsed>=20} {
                        keymatrixdown 8 16; enter push48
                    }
                }
                push48 {
                    if {$egg_y>=784 || $egg_x<=154} {keymatrixup 8 16; enter land49}
                }
                land49 {
                    if {$egg_y>=784 && $scroll>=704} {
                        keymatrixdown 8 16; enter push49
                    }
                }
                push49 {
                    if {$egg_y>=800 || $egg_x<=138} {keymatrixup 8 16; enter land50}
                }
                land50 {
                    if {$egg_y>=800 && $scroll>=720} {
                        keymatrixdown 8 16; enter push50
                    }
                }
                push50 {
                    if {$egg_y>=816 || $egg_x<=121} {keymatrixup 8 16; enter land51}
                }
                land51 {
                    if {$egg_y>=816 && $scroll>=736} {
                        keymatrixdown 8 16; enter approach51
                    }
                }
                approach51 {
                    if {$x<=113 || ($grounded && $y==800)} {keymatrixup 8 16; enter align51}
                }
                align51 {
                    if {$grounded && $y==784 && $elapsed>=34} {
                        keymatrixdown 8 16; enter nudge51
                    }
                    if {$grounded && $y==800 && $elapsed>=20} {
                        keymatrixdown 4 8; enter cut51
                    }
                }
                cut51 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=848 && $scroll>=768} {
                        keymatrixdown 8 16; enter access53
                    }
                }
                access53 {
                    if {$x<=96} {keymatrixup 8 16; enter align53}
                }
                align53 {
                    if {$grounded && $y==832 && $elapsed>=20 && (($x+8)>>4)<(($egg_x>>4)-1)} {
                        keymatrixdown 8 128; enter nudge53
                    }
                    if {$grounded && $y==832 && $elapsed>=20 && abs((($x+8)>>4)-($egg_x>>4))==1} {
                        keymatrixdown 8 [expr {($x+8)<$egg_x ? 128 : 16}]; enter turn53
                    }
                }
                nudge53 {
                    if {(($x+8)>>4)==(($egg_x>>4)-1)} {keymatrixup 8 128; enter align53}
                }
                turn53 {
                    if {$elapsed>=2} {keymatrixup 8 144; keymatrixdown 4 8; enter cut53}
                }
                cut53 {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {$egg_y>=864 && $scroll>=784} {
                        keymatrixdown 8 16; enter access53_side
                    }
                }
                access53_side {
                    if {$x<=80} {keymatrixup 8 16; enter land53_side}
                }
                land53_side {
                    if {$grounded && $y==832 && $elapsed>=16 && (($x+8)>>4)==5} {
                        keymatrixdown 8 128; enter turn53_side
                    }
                }
                turn53_side {
                    if {$elapsed>=2} {
                        set ::cut_start $dig_phase
                        keymatrixup 8 128; keymatrixdown 4 8; enter cut53_side
                    }
                }
                cut53_side {
                    if {$elapsed==4} {keymatrixup 4 8}
                    if {(($dig_phase-$::cut_start)&255)>=6} {keymatrixdown 8 128; enter access54}
                }
                access54 {
                    if {$x>=93} {keymatrixup 8 128; enter align54}
                }
                align54 {
                    if {$grounded && $y==848 && $elapsed>=20 && abs((($x+8)>>4)-($egg_x>>4))==1} {
                        keymatrixdown 8 [expr {($x+8)<$egg_x ? 128 : 16}]; enter turn54
                    }
                    if {$grounded && $y==832 && $elapsed>=40 && $x>114} {
                        keymatrixdown 8 16; enter nudge54
                    }
                }
                nudge54 {
                    if {$x<=114} {keymatrixup 8 16; enter align54}
                }
                turn54 {
                    if {$elapsed>=2} {keymatrixup 8 144; keymatrixdown 4 8; enter cut54}
                }
                cut54 {
                    if {$elapsed==4} {keymatrixup 4 8}
                }
                nudge51 {
                    if {$x<=114} {keymatrixup 8 16; enter align51}
                }
                nudge45_right {
                    if {$x<=210} {keymatrixup 8 16; enter contact45_right}
                }
                push45_right {
                    if {$egg_y>720 || $egg_x<=200} {keymatrixup 8 16; enter contact45_right}
                }
            }
        }
    }

}
proc round_score {} {
    return [format "%02x%02x%02x" [byte [expr {$::env(SCORE_ADDR)+2}]] [byte [expr {$::env(SCORE_ADDR)+1}]] [byte $::env(SCORE_ADDR)]]
}
proc round_outcome {} {
    global evidence phase last original_score remaining_time
    set state [byte [pl_result_addr 0x27]]
    if {$state==1} {
        puts $evidence "FAIL loss at frame=$last phase=$phase"
        flush $evidence
        exit 1
    }
    if {$state==2} {
        scan [round_score] %d original_score
        set remaining_time [expr {[word $::env(TIME_ADDR)]>>8}]
        puts $evidence "Victory started f=$last scroll=[word [pl_result_addr 3]] egg_y=[word $::env(EGG_Y_ADDR)] time=$remaining_time score_before=$original_score"
        flush $evidence
    }
    if {$state==3} {
        check_video_layout
        set panel [pl_ending_tiles]
        set lives [byte $::env(LIVES_ADDR)]
        set score [round_score]
        set expected [format "%06d" [expr {$original_score+3000+$remaining_time*50}]]
        set ::transition_score $expected
        set misses [word [pl_result_addr 10]]
        set pending [byte [pl_result_addr 13]]
        set pass [expr {$remaining_time>=0 && $panel==110 && $score eq $expected && $lives==3 && $misses==0 && $pending==0 && $phase eq "cut54"}]
        puts $evidence "[expr {$pass ? "PASS" : "FAIL"}] ending panel=$panel score=$score lives=$lives vblank_overruns=$misses pending=$pending phase=$phase"
        flush $evidence
        set minframeskip 0
        after time 0.1 [list finish_route $pass]
    }
}
proc finish_route {pass} {
    screenshot $::env(PROBE_PNG)
    if {$pass && [info exists ::env(ROUND_ADDR)]} {
        enter next_round
        return
    }
    exit [expr {!$pass}]
}
debug watchpoint create -type write_mem -address [pl_result_addr 0x2F] -command route
debug watchpoint create -type write_mem -address [pl_result_addr 0x27] -command round_outcome
after time 900 { puts $evidence "TIMEOUT phase=$phase"; close $evidence; exit 1}

# The startup firmware can execute at the same address in a different slot.
if {[info exists ::env(TITLE_POLL)]} {
    proc start_route_from_title {} {
        if {[info exists ::title_started]} {return}
        set ::title_started 1
        after time 0.1 {keymatrixdown 8 1}
        after time 0.25 {keymatrixup 8 1}
        after time 0.4 {keymatrixdown 8 1}
        after time 0.55 {keymatrixup 8 1}
    }
    set p $::env(TITLE_POLL)
    set w $::env(TITLE_WAIT)
    set condition [format {[byte %d] == 205 && [word %d] == %d} $p [expr {$p+1}] $w]
    debug set_bp $p $condition start_route_from_title
}
