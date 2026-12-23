// Every piece that can stand on a map: scale, solid foot (rx,ry), how much it sways, its light [dx,dy,size,colour].
(function(x){
const K={
 b0:{f:'build/0',s:1.18,door:.49,foot:[215,56]},b1:{f:'build/1',s:1.18,door:.51,foot:[215,56]},b2:{f:'build/2',s:1.18,door:.47,foot:[215,56]},
 b3:{f:'build/3',s:1.2,door:.485,foot:[215,56]},b4:{f:'build/4',s:1.22,door:.495,foot:[220,56]},b5:{f:'build/5',s:1.18,door:.495,foot:[210,56]},
 b6:{f:'build/6',s:1.12,door:.5,foot:[205,52]},b7:{f:'build/7',s:1.5,door:.485,foot:[285,60]},b8:{f:'build/8',s:1.2,door:.395,foot:[215,56]},
 olive:{f:'prop/0',s:0.96,foot:[46,20],sway:.012},almond:{f:'prop/1',s:0.98,foot:[40,18],sway:.016},orange:{f:'prop/2',s:0.92,foot:[40,18],sway:.013},
 palm:{f:'prop/3',s:1.04,foot:[36,17],sway:.022},fir:{f:'prop/4',s:1.06,foot:[38,17],sway:.01,light:[62,-118,210,'#7fd0ff']},
 berry:{f:'prop/5',s:0.5,foot:[58,20],sway:.012},shroom:{f:'prop/6',s:.78,foot:[70,24],light:[10,-90,260,'#c98bff']},
 iron:{f:'prop/7',s:.62,foot:[66,26]},sapphire:{f:'prop/8',s:.72,foot:[74,26],light:[0,-70,240,'#5fa2ff']},log:{f:'prop/9',s:.66,foot:[70,20]},
 well:{f:'prop/10',s:.82,foot:[72,32]},sign:{f:'prop/11',s:.56,foot:[26,12]},lamp:{f:'prop/12',s:.8,foot:[22,11],light:[38,-120,330,'#ffc766']},
 barrel:{f:'prop/13',s:.36,foot:[34,15]},crate:{f:'prop/14',s:.42,foot:[42,18]},portal:{f:'prop/15',s:.98,foot:[84,22],light:[0,-110,360,'#b46bff']},
 shrine:{f:'prop/16',s:.98,foot:[96,34],light:[0,-110,340,'#69c6ff']},ruin:{f:'prop/17',s:.95,foot:[100,30]},cave:{f:'prop/18',s:1.2,foot:[130,30],door:.5},
 fountain:{f:'prop/19',s:1.12,foot:[122,48]},flag:{f:'prop/20',s:.74,foot:[22,11],sway:.01},bridge:{f:'prop/21',s:.8,foot:[90,20]},
 notice:{f:'prop/22',s:.76,foot:[70,16]},fire:{f:'prop/23',s:.48,foot:[52,22],light:[0,-50,380,'#ff9a3c']},tent:{f:'prop/24',s:1.0,foot:[106,34]},
 gate:{f:'maze/0',s:.98,foot:[112,22]},gateopen:{f:'maze/1',s:.98,foot:[0,0]},lever:{f:'maze/2',s:.36,foot:[42,16]},leveron:{f:'maze/3',s:.36,foot:[42,16]},
 plate:{f:'maze/4',s:.42,foot:[0,0],flat:1},platedown:{f:'maze/5',s:.42,foot:[0,0],flat:1},spikes:{f:'maze/6',s:.46,foot:[0,0],flat:1},seal:{f:'maze/7',s:.46,foot:[0,0],flat:1},
 owl:{f:'maze/8',s:.82,foot:[78,26]},bowl:{f:'maze/9',s:.6,foot:[40,16],light:[0,-120,360,'#4ff0e6']},cart:{f:'maze/10',s:.62,foot:[78,26],light:[0,-110,220,'#7fe0ff']},
 down:{f:'maze/11',s:.95,foot:[120,30],door:.5},altar:{f:'maze/12',s:.9,foot:[110,34],light:[0,-120,300,'#5fe6f0']},keypad:{f:'maze/13',s:.34,foot:[40,14]},
 sword:{f:'maze/14',s:.86,foot:[104,30],light:[0,-100,300,'#5fe6f0']},dais:{f:'maze/15',s:.9,foot:[0,0],flat:1,light:[0,-90,280,'#5fe6f0']},
 bed0:{f:'furn/bed0',s:0.38,foot:[62,46]},bed1:{f:'furn/bed1',s:0.38,foot:[62,46]},bed2:{f:'furn/bed2',s:0.38,foot:[62,46]},
 house0:{f:'build/20',s:.8,foot:[150,30],door:.5,light:[0,-60,260,'#ffc766']},house1:{f:'build/21',s:.8,foot:[150,30],door:.5},house2:{f:'build/22',s:.8,foot:[150,30],door:.5},
 house3:{f:'build/23',s:1.0,foot:[150,30],door:.5,light:[0,-300,420,'#ffe08a']},house4:{f:'build/24',s:.8,foot:[150,30],door:.5,light:[0,-60,300,'#ffc766']},house5:{f:'build/25',s:.8,foot:[150,30],door:.5,light:[0,-60,300,'#ffc766']},
 table:{f:'furn/table',s:.5,foot:[82,30]},counter:{f:'furn/counter',s:.5,foot:[190,30]},stool:{f:'furn/stool',s:.5,foot:[26,11]},plant:{f:'furn/plant',s:.5,foot:[30,13],sway:.012},
 shelfpotion:{f:'furn/shelfpotion',s:.5,foot:[118,16]},shelfbook:{f:'furn/shelfbook',s:.5,foot:[118,16]},shelfbread:{f:'furn/shelfbread',s:.5,foot:[118,16]},rack:{f:'furn/rack',s:.5,foot:[118,16]},
 hearth:{f:'furn/hearth',s:.5,foot:[110,22],light:[0,-60,420,'#ff9a3c']},oven:{f:'furn/oven',s:.5,foot:[110,26],light:[0,-60,360,'#ff9a3c']},anvil:{f:'furn/anvil',s:.5,foot:[50,18]},
 scope:{f:'furn/scope',s:.5,foot:[60,24]},altarwhite:{f:'furn/altarwhite',s:.5,foot:[110,30],light:[0,-100,340,'#ffe6a0']},pillar:{f:'furn/pillar',s:.5,foot:[34,16]},
 cauldron:{f:'furn/cauldron',s:.5,foot:[56,24],light:[0,-60,260,'#b46bff']},chestbox:{f:'furn/toybox',s:.5,foot:[60,22]},desk:{f:'furn/desk',s:.5,foot:[96,26]},toys:{f:'furn/toys',s:.5,foot:[40,14]},
};
if(typeof module!=='undefined')module.exports=K;else x.KINDS=K;
})(this);
