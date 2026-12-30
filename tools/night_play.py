"""어두운 방을 적어 준 길로 해 본다(tools/NightPlay.gd).

    python tools/night_play.py log  <길 이름 또는 할 일> [--from 1] [--hp 9]        그림 없이 빠르게. 무슨 일이 있었는지 적는다
    python tools/night_play.py pics <폴더> <길 이름 또는 할 일> [--film 0,600,30] [--size 1600x740] [--touch] [--sheet 묶음.jpg]
    python tools/night_play.py cards [--out 폴더] [--size 1600x740] [--touch] [--sheet 묶음.jpg]    첫 화면에서 시작해 안내와 끝 화면을 지나 메인 메뉴까지 나간다
    python tools/night_play.py flow --room parking_lot [--out 폴더] [--touch] [--sheet 묶음.jpg]    본편의 방에 지도에서 들어가 멈추고 쓰러지고 출구로 나가고
                                                                                  저장한 판을 잇고 연습장에서 다시 연다. 진짜 화면들로 지나간다
    python tools/night_play.py check [--room parking_lot]                         적어 둔 길이 모두 한 번도 쓰러지지 않고 출구에 닿는지, 규칙이 말한 대로 도는지 본다.
                                                                                  --room 을 적으면 그 방의 길과 flow 만 본다
    python tools/night_play.py odds [--runs 12] [--logs 폴더] [--picks chain,pierce]    보이면 쏘고 앞으로 가기만 하는 사람을 여러 판 흉내 내어, 만남마다 몇 번 쓰러지는지 센다.
                                                                                  본편의 방에서는 잃은 체력과 경보가 울린 횟수도 센다.
                                                                                  --picks 는 시험판에서 만남을 지날 때마다 익힐 스킬이다

    --room   비우면 시험판의 첫 방, alley 면 둘째 방, parking_lot 이나 sewers:1 처럼 적으면 본편의 그 방이다. 아래 ROOMS 에 길을 적어 둔다
    --skills 본편의 방에 들고 들어갈 스킬. dash,double_jump,fire_boost:2 처럼 적는다. 비우면 대시도 더블 점프도 없이 들어간다
"""
from __future__ import annotations

import argparse
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_desktop import fresh, run_hidden  # noqa: E402
from map_shots import ROOT, WINDOW_ARGS, cmd_sheet, isolated_env, run_headless  # noqa: E402

# 살피며 가는 사람이 할 법한 길. 성격이 다른 둘이 모두 한 번도 쓰러지지 않고 끝까지 가야 이 방이 한 가지 답만 받는 방이 아니다.
WAYS: dict[str, str] = {
    # 등 뒤로 붙어 하나씩 제압하고, 등을 깨거나 쓰러진 몸을 미끼로 다음 경비를 불러낸다. 마지막 하나는 앞에서 쏜다
    "quiet": """wait 1; chase 0 3; go 640; leap 760; until floor 2; until lamp 2; tap attack; wait 0.1; leap 645; face r; until toward 1 1; until away 1 12; leap 760; chase 1 8; go 1384;
        go 1540; until toward 2 12; until away 2 12; leap 1660; wait 0.35; chase 2 8; go 1690; leap 1550; go 1500; face r; until mood 7 LOST 14; leap 1660; chase 7 8;
        go 2690; face r; until close 5 200 12; until away 5 9; until past 5 2826 4; leap 2808; chase 5 4; face r; until man 6 8; hold attack; until dead 6 4; free attack;
        go 3275; face r; tap attack; wait 0.3; expect not wired 0; go 3400; until open 4; go 3530; wait 0.5""",
    # 위층으로 다니며 길을 막는 경비만 쓰러뜨린다
    "over": """wait 1; chase 0 3; go 560; leap 500; until steps 1; hold move_right; until level -1 440 4; free move_right; go 1600; go 1800; until toward 3 9; until away 3 9; hop 2050; until floor 2; chase 3 5;
        go 2400; until level -1 600 2; chase 7 5; go 2460; leap 2500; until steps 1; hold move_right; until level -1 440 3; free move_right; go 2785; face r; until lamp 6; tap attack; until mood 6 LOST 12;
        go 2965; chase 6 6; go 3275; face r; tap attack; wait 0.3; expect not wired 0; go 3400; until open 4; go 3530; wait 0.5""",
}

# 본편의 첫 방에 같은 규칙을 입힌 것(MapsTrial._dark_alley).
ALLEY: dict[str, str] = {
    # 발판을 타고 넘어 아홉 명을 모두 등 뒤에서 쓰러뜨린다
    "roof": """wait 0.3; go 290; leap 400; until floor 1; hop 660; until floor 1; until away 1 6; chase 1 3; chase 0 3; go 1060; until toward 3 8; until away 3 8; chase 3 4; go 1230; leap 1150; until floor 1; chase 2 3;
        go 1180; until toward 5 8; until away 5 8; hop 1440; chase 5 4; until toward 7 9; until away 7 9; hop 1716; until floor 1; chase 4 3; go 1815; until toward 6 8; until away 6 8; leap 1850; chase 6 4;
        go 1975; hop 2255; until floor 1; until toward 7 9; until away 7 9; chase 7 5; until toward 8 9; until away 8 9; chase 8 5; go 2680; wait 0.5""",
    # 앞방에서 고른 스킬을 믿고 멈추지 않는다
    "run": "learn chain; learn sweep; wait 0.3; rush 40",
}
WAYS |= {"alley_" + k: v for k, v in ALLEY.items()}

# 규칙 하나씩. 설계 문서에 적은 대로 정말 그런지 본다.
RULES: dict[str, str] = {
    "등 뒤에서 쏘면 멀리서도 한 발에 쓰러진다": "wait 1; put 170 600; until man 2; tap attack; wait 0.5; expect dead 0 0; expect shots 1 0",
    "마주 보고 쏘면 두 발을 버틴다": "wait 1; put 1040 600; until man 2; tap attack; wait 0.3; expect alive 1 2 0; until dead 1 4; expect shots 1 0",
    "경비는 총소리를 듣고 한 박자 뒤에 돌아본다": "wait 1; put 1384 600; face l; tap attack; expect mood 2 UNAWARE 0; wait 0.12; expect mood 2 UNAWARE 0; wait 0.4; expect mood 2 SEEKING 0",
    "계단 앞은 지나가고, 뛰어올라 디디면 걸어서 오르내린다": "wait 1; seat 0 1000 600; go 560; expect level -1 600 0; leap 500; until steps 1; expect steps 0; hold move_right; until level -1 440 3; expect level -1 440 0; free move_right; wait 0.2; hold move_left; wait 0.5; expect steps 0; until level -1 600 3; free move_left; expect level -1 600 0",
    "무전이 끝나기 전에 쓰러뜨리면 증원이 오지 않는다": "wait 1; hp 30; put 950 600; face r; until man 2; hold attack; until dead 1 4; free attack; wait 2; expect not raised 1 0",
    "무전이 끝나면 불이 켜지고 증원이 온다": "wait 1; hp 30; put 900 600; until mood 1 ENGAGED 4; expect not alarm 0; wait 0.9; expect not alarm 0; wait 0.4; expect alarm 0; until crew 3 5; expect crew 3 0",
    "VEIL 이 불을 끄면 경비가 요원을 놓치고, 못 찾은 증원은 돌아간다": "wait 1; hp 60; slay 0; put 900 600; until raised 1 6; until crew 2 3; until not alarm 12; expect not alarm 0; slay 2; slay 3; slay 7; put 2100 600; until not crew 1 40; expect not crew 1 0",
    "불이 켜진 방에서는 마주 본 경비도 한 발이다": "wait 1; hp 30; put 900 600; face r; until raised 1 6; until man 2; tap attack; wait 0.3; expect dead 1 0",
    "연속 조준은 조용히 하나를 쓰러뜨린 다음 한 발로 셋까지 맞힌다": """wait 1; learn mark; put 400 600; face r; tap attack; wait 0.2; expect dead 0 0; expect armed 0; expect shots 0 0;
        seat 1 580 600; seat 2 620 600; seat 7 655 600; wait 0.45; tap attack; wait 0.4; expect dead 1 0; expect dead 2 0; expect dead 7 0; expect not armed 0; expect shots 1 0""",
    "대시 제압은 마주 본 경비도 소리 없이 쓰러뜨린다": """wait 1; learn sweep; put 1110 600; face r; dash; wait 0.3; expect dead 1 0; expect shots 0 0; expect mood 2 UNAWARE 0; expect not raised 1 0;
        put 3270 600; wait 0.8; dash; wait 0.3; expect not wired 0""",
    "관통탄은 마주 본 경비를 두 발에 쓰러뜨리고 뒤의 경비까지 맞힌다": "wait 1; learn pierce; seat 7 1250 600; put 1040 600; face r; until man 2; tap attack; wait 0.3; expect alive 1 1 0; expect alive 7 2 0; until dead 1 4; expect shots 1 0",
    "가속은 쓰러뜨릴 때마다 대시를 채우고, 3초 뒤에 풀린다": "wait 1; learn chain; dash; expect not rush 0; slay 0; wait 0.1; expect rush 0; wait 2.7; expect rush 0; wait 0.4; expect not rush 0",
    "빠른 소등은 5초 만에 불을 끈다": "wait 1; hp 60; learn dark; put 900 600; until raised 1 6; wait 4.7; expect alarm 0; wait 0.6; expect not alarm 0",
    "방어막은 고르자마자 차 있다": "wait 1; learn barrier; wait 0.1; expect shield 0",
    "방해 장치 곁에서는 VEIL 이 끊기고, 부수면 돌아와 문을 연다": "wait 1; hp 30; slay 5; slay 6; put 3000 600; wait 0.3; expect not cut 0; put 3420 600; wait 0.2; expect cut 0; wait 2.4; expect not open 0; put 3200 600; face r; expect cut 0; hold attack; until not wired 3; free attack; wait 0.2; expect not cut 0; put 3420 600; until open 4; expect open 0",
    "아래에 있던 경비들이 위층의 총소리를 듣고 계단으로 올라온다": "wait 1; put 900 440; face r; tap attack; put 1310 440; expect level 1 600 0; until level 0 440 9; expect level 0 440 0; until level 1 440 12; expect level 1 440 0",
}


# 본편의 어두운 방. 이름은 방 이름에서 "route_" 를 뗀 것이고, 이어지는 방 가운데 하나면 "sewers:1" 처럼 몇째 방인지 붙인다.
# 방을 새로 어둡게 하면 여기에 길과 범위를 더한다. 길은 셋 이상 적는다. 스킬 없이 끝까지 가는 길, 살피며 가는 다른 길, 멈추지 않고 달리는 길이다.
# 앞에 "with dash,double_jump;" 를 적으면 그 스킬을 들고 들어가고, 적지 않으면 아무 스킬도 없다. check 가 한 번도 쓰러지지 않고 끝까지 가는지 본다.
# rules 는 그 방에서 새로 겪는 규칙이다. 위의 RULES 와 같은 말로 적고 check 가 함께 돌린다.
# falls 와 lost 는 odds 로 잰 쓰러진 횟수와 잃은 체력(만남을 모두 더한 평균)이 들어야 할 범위다. 막과 위험도에 맞춰 정한다.
# begin 은 밝게 시작하는 방에서 odds 가 먼저 하는 일이다. 차단기를 내리고 불이 꺼진 다음부터 잰다.
ROOMS: dict[str, dict] = {
    "sewers": {
        "ways": {
            # 스킬 없이 간다. 첫 빛 건너의 경비를 등 뒤에서 쏘고 물러나, 그 소리를 살피러 나온 경비가 돌아가는 뒤를 따라 빛을 지난다. 둘째 빛은 어둠에서 건너편을 쏜다
            "lure": """wait 0.2; chase 0 5; chase 1 6; go 880; face r; wait 0.3; until man 1; tap attack; wait 0.2; expect dead 3 0; go 285; face r; until mood 4 LOST 16; until away 4 9; chase 4 9;
                chase 6 5; until toward 7 6; until away 7 6; chase 7 5; go 1548; face r; wait 0.2; hold attack; until dead 8 4; free attack;
                go 2160; face r; until lamp 3; tap attack; wait 0.1; go 1960; face r; until mood 10 LOST 16; until away 10 9; chase 10 9; chase 11 8;
                go 3118; face r; until man 3; hold attack; until dead 14 4; free attack; go 2960; face r; until mood 15 LOST 14; until away 15 9; chase 15 5; go 3760; wait 1""",
            # 발판으로 넘어간다. 빛을 공중에서 대시로 가르고, 발판마다 등을 돌린 경비 뒤에 내려선다
            "roof": """with dash,double_jump; chase 0 5; until away 1 4; chase 1 5; go 790; hold move_right; hold jump; wait 0.36; free jump; wait 0.03; hold jump; wait 0.16; dash; until floor 2; free jump; free move_right; chase 2 3;
                go 1140; until toward 5 6; until away 5 6; hold move_right; hold jump; wait 0.36; free jump; wait 0.03; hold jump; wait 0.22; dash; until floor 2; free jump; free move_right; chase 5 3;
                go 1655; hold move_right; hold jump; wait 0.3; free jump; wait 0.03; hold jump; dash; until floor 2; free jump; free move_right; chase 8 3;
                go 2070; hop 2200; until floor 2; go 2270; leap 2350; until floor 2; chase 9 3; go 2500; leap 2590; until floor 2; go 2745; until floor 2; chase 11 3; chase 10 3;
                go 3040; hop 3170; until floor 2; chase 12 3; go 3270; leap 3345; until floor 2; chase 13 3; go 3512; until floor 2; chase 14 3; wait 0.3; face r; until man 3; hold attack; until dead 15 4; free attack; go 3760; wait 1""",
            # 멈추지 않고 달린다. 두 빛을 모두 대시로 뚫고 나가 그 뒤의 경비를 쏜다
            "run": """with dash,double_jump; chase 0 5; until away 1 3; chase 1 5; go 940; hold move_right; dash; tap attack; until dead 3 1; until close 4 200 3; dash; until close 4 140 1; tap attack; free move_right; chase 4 2; chase 6 3; chase 7 3;
                go 1710; hold move_right; dash; tap attack; free move_right; chase 8 2;
                go 2300; hold move_right; dash; hold attack; until dead 10 3; free move_right; until dead 11 3; free attack;
                go 3118; hold attack; until dead 14 4; until dead 15 5; free attack; go 3760; wait 1""",
        },
        "rules": {
            "대시로 빛을 가로지르면 지켜보던 경비가 알아채지 못한다": "with dash; wait 0.3; seat 1 300 600; put 960 600; face r; wait 0.1; dash; wait 0.8; expect past -1 1080 0; expect mood 4 UNAWARE 0; expect mood 3 UNAWARE 0; expect hearts 3 0",
            "걸어서 빛을 지나면 들킨다": "with dash; wait 0.3; seat 1 300 600; put 950 600; face r; wait 0.1; hold move_right; until mood 4 ENGAGED 1; expect mood 4 ENGAGED 0",
            "빛을 뚫는 대시 도중에 누른 공격은 코앞에 닿을 때 소리 없이 나간다": "with dash; wait 0.3; seat 1 300 600; put 960 600; face r; wait 0.1; dash; tap attack; wait 0.5; expect dead 3 0; expect mood 4 UNAWARE 0; expect mood 5 UNAWARE 0",
            "빛 바로 뒤에서 이쪽을 보는 경비도 같은 손놀림으로 쓰러진다": "with dash; wait 0.3; seat 7 200 600; put 1720 600; face r; wait 0.1; dash; tap attack; wait 0.5; expect dead 8 0; expect mood 5 UNAWARE 0; expect mood 9 UNAWARE 0",
            "작업등을 깨면 건너편의 둘이 소리를 듣고 살피러 온다": "wait 0.3; put 2160 600; face r; until lamp 3; tap attack; wait 0.5; expect mood 10 SEEKING 0; expect mood 11 SEEKING 0",
            "이 방에서는 물이 차오르지 않는다": "wait 14; expect hearts 3 0; expect calm 0",
        },
        "falls": (0.0, 1.5),
        "lost": (1.0, 4.0),
    },
    "parking_lot": {
        "ways": {
            # 아래층. 스킬 없이 뒤로만 붙는다. 앞의 두 만남에서는 승합차 지붕에서 등을 깨서 둘을 불러내고, 그 위의 발판으로 건너가 뒤에 내려선다. 세차 칸에서는 등을 깨고 물러나 기다렸다가 돌아가는 경비를 따라간다.
            # 셔터의 배전함에 손을 대면 등불 밑의 경비가 눈을 가린다. 마지막 하나만 앞에서 쏜다
            "floor": """wait 0.5; chase 0 8; go 720; until toward 1 6; until away 1 6; chase 1 6; go 1170; leap 1240; until floor 2; until lamp 3; tap attack; wait 0.1; go 1284; leap 1420; until floor 2;
                go 1556; until before 3 1562 5; go 1600; until floor 2; face l; chase 3 4; chase 2 4; go 1935; until away 5 8; chase 5 6;
                go 2450; leap 2520; until floor 2; until lamp 3; tap attack; wait 0.1; go 2564; leap 2660; until floor 2; go 2796; until before 7 2802 6; go 2840; until floor 2; face l; chase 7 4; chase 6 4; go 3130; chase 9 6;
                go 3650; until toward 10 8; until away 10 8; chase 10 6; go 3860; face r; until lamp 3; tap attack; go 3640; face r; until mood 12 LOST 14; chase 12 8;
                go 4530; face r; wait 0.5; tap jump; until taken 2; until reels 13 2; expect reels 13 0; chase 13 4; until away 15 8; chase 15 5; hold attack; until dead 16 5; free attack; go 5480; wait 0.5""",
            # 위의 길. 데크에서 크게 한 발 쏘아 아래의 둘을 불러 모은 다음 그 위로 넘어가 그대로 지나간다. 정비 칸과 세차 칸에서는 매단 다리를 지키는 경비를 잡고, 아래에서 이쪽을 보던 경비의 뒤로 내려선다
            "deck": """with dash,double_jump; wait 0.3; chase 0 8; go 755; hop 940; until floor 2; go 915; hop 1115; until floor 2; go 1185; until toward 4 6; until away 4 6; go 1290; hop 1395;
                until floor 2; chase 4 3; go 1364; hop 1280; until floor 2; face r; tap attack; go 1290; hop 1395; until floor 2; go 1556; until before 3 1440 6; go 1935; until away 5 8; chase 5 6;
                go 2460; leap 2520; until floor 2; leap 2680; until floor 2; go 2806; hop 2950; until floor 2; wait 0.2; chase 8 4; go 3140; until floor 2; face l; chase 7 4; chase 6 4; go 3130; chase 9 6;
                go 3640; until toward 10 8; until away 10 8; go 3770; hop 3880; until floor 2; go 3986; hop 4090; until floor 2; chase 11 4; go 4390; until floor 2; go 4516; until floor 2; face l; chase 12 4;
                go 4760; until away 13 6; chase 13 6; chase 15 8; hold attack; until dead 16 4; free attack; go 5480; wait 0.5""",
            # 멈추지 않고 달린다. 들키지만 불이 켜질 즈음에는 이미 멀리 가 있다
            "run": """with dash,double_jump; chase 0 8; go 755; hop 940; go 1165; leap 1290; leap 1420; until floor 1; go 1530; hold move_right; hold jump; wait 0.7; free jump; dash; until floor 2; go 1850; leap 1990; go 2080;
                go 2450; leap 2520; leap 2680; go 2800; hop 2950; until floor 1; go 3112; leap 3260; until floor 1; go 3390; dash; go 3760; hop 3880; until floor 1; go 3990; hop 4090; until floor 1; go 4262; leap 4380; until floor 1;
                go 4740; leap 4830; until floor 1; hop 4990; until floor 1; go 5140; hop 5440; go 5480; wait 1""",
            # 스킬 없이, 한 번 들켰다가 다시 숨는다. 셔터 너머의 등불에 드러나 불이 켜지면 배전함을 쏘아 불을 끄고, 셔터 뒤로 물러난다. 살피러 온 증원이 돌아간 다음에는 끝까지 다시 들키지 않는다
            "caught": """wait 0.5; chase 0 8; go 720; until toward 1 6; until away 1 6; chase 1 6; go 1170; leap 1240; until floor 2; until lamp 3; tap attack; wait 0.1; go 1284; leap 1420; until floor 2;
                go 1556; until before 3 1562 5; go 1600; until floor 2; face l; chase 3 4; chase 2 4; go 1935; until away 5 8; chase 5 6;
                go 2450; leap 2520; until floor 2; until lamp 3; tap attack; wait 0.1; go 2564; leap 2660; until floor 2; go 2796; until before 7 2802 6; go 2840; until floor 2; face l; chase 7 4; chase 6 4; go 3130; chase 9 6;
                go 3650; until toward 10 8; until away 10 8; chase 10 6; go 3860; face r; until lamp 3; tap attack; go 3640; face r; until mood 12 LOST 14; chase 12 8;
                go 4980; until alarm 6; go 4700; face l; until plug 2; hold attack; until taken 5; free attack; expect not alarm 0; go 3700; until calm 20; expect calm 0; wait 4;
                go 4740; until toward 13 8; until away 13 8; chase 13 5; until away 15 8; chase 15 5; hold attack; until dead 16 4; free attack; expect not raised 2 0; go 5480; wait 0.5""",
        },
        "rules": {
            "불이 켜졌을 때 배전함을 쏘면 불이 곧 꺼지고, 몰려오던 경비가 요원을 놓친다": """wait 0.3; hp 30; slay 12; slay 13; slay 15; put 5000 600; face r; until raised 1 5; until crew 2 4; expect alarm 0; put 4700 600; face l; until tells cut_lamps 2; expect tells cut_lamps 0; until plug 2;
                hold attack; until taken 4; free attack; expect taken 0; expect not alarm 0; expect not lamp 0; wait 0.1; expect tells box_broke 0; put 520 600; until calm 25; expect calm 0""",
            "불이 켜졌을 때 배전함에 손을 대면 VEIL 이 불을 끄겠다고 말하고 곧 끈다": """wait 0.3; hp 30; slay 12; slay 13; slay 15; put 5000 600; face r; until raised 1 5; until crew 2 4; expect alarm 0; put 4530 545; until taken 2; expect taken 0;
                expect not alarm 0; expect not lamp 0; wait 0.1; expect tells cut_dark 0; put 520 600; until calm 25; expect calm 0""",
            "들키기 전에 배전함을 쏘면, 무전이 끝나도 불이 켜지지 않고 증원도 오지 않는다": """wait 0.3; hp 30; slay 10; slay 11; slay 12; slay 15; put 4440 458; face r; until plug 5; expect plug 0; hold attack; until taken 4; free attack; expect taken 0; expect not raised 1 0;
                put 4850 600; face r; until spurned 8; expect spurned 0; expect not alarm 0; wait 4; expect not raised 1 0; expect not crew 1 0; expect not alarm 0""",
            "들키기 전에 손을 대면 등불 밑의 경비가 눈을 가리고, 앞에서 쏘아도 한 발에 쓰러진다": """wait 0.3; hp 30; slay 12; slay 14; slay 15; slay 16; put 4540 600; face r; wait 1; tap jump; until taken 2; until reels 13 1; expect reels 13 0; expect not raised 1 0;
                put 4760 600; face r; until man 1; tap attack; wait 0.35; expect dead 13 0""",
            "불이 꺼지는 순간 가까이 있던 경비는 눈을 가리고, 앞에서 쏘아도 한 발에 쓰러진다": """wait 0.3; hp 30; slay 12; slay 13; slay 14; slay 15; put 5000 600; face r; until alarm 5; put 4700 600; seat 16 4820 600; face l; until plug 2; hold attack; until taken 4; free attack; expect not alarm 0;
                expect reels 16 0; wait 0.5; expect reels 16 0; seat 16 4512 600; face l; until man 1; wait 0.15; tap attack; wait 0.35; expect dead 16 0""",
            "배전함을 쏘지 않으면 10초 뒤에 불이 꺼지고, 다시 들키면 또 켜진다": """wait 0.3; hp 60; slay 10; slay 11; slay 12; slay 13; slay 14; slay 15; put 5000 600; face r; until alarm 5; put 3600 600; wait 5; expect alarm 0; until not alarm 8; expect not alarm 0; expect not taken 0;
                put 5000 600; face r; until raised 2 9; expect alarm 0""",
            "이어받은 조명은 쓰러졌다가 다시 서도 VEIL 의 것이다": "wait 0.3; hp 3; slay 12; slay 13; slay 14; put 4530 545; until taken 2; fall; wait 3; expect level -1 600 0; expect taken 0; expect not lamp 0; expect not plug 0",
        },
        "falls": (0.0, 1.5),
        "lost": (1.0, 4.0),
    },
    "ward": {
        "ways": {
            # 스킬 없이 아래로 간다. 등 다섯과 방패 하나로 자폭병을 부르고 다섯은 뒤에서 잡아, 열한 발에 스물넷을 쓰러뜨린다. 터지는 것을 지켜본 다음에 지나간다.
            # 처치실의 방패병과 마지막 하나는 터진 자리를 살피러 온다. 못 찾고 돌아서면 그 뒤를 따라가 쓰러뜨린다
            "lamps": """wait 0.5; chase 0 8; wait 0.3; go 376; until lamp 2; tap attack; until dead 2 3; expect dead 1 0; go 1252; until lamp 2; tap attack; until dead 5 3; expect dead 3 0; expect dead 4 0;
                go 2080; until man 2; tap attack; until dead 7 4; expect dead 6 0;
                go 3318; until lamp 2; tap attack; until dead 12 3; expect dead 10 0; expect dead 11 0; until mood 13 LOST 12; chase 13 8;
                go 4420; chase 15 6; go 4560; face r; until lamp 2; tap attack; go 4440; until dead 17 3; expect dead 16 0; until dead 19 5; expect dead 18 0;
                go 5890; chase 21 6; go 6354; until lamp 2; tap attack; go 6200; until dead 25 3; expect dead 22 0; expect dead 23 0; expect dead 24 0; until dead 27 5; until mood 26 LOST 12; chase 26 8;
                expect not raised 1 0; expect hearts 3 0; go 7320; wait 0.5""",
            # 같은 길을 스킬 없이 달린다. 달리면서 쏘고, 터지는 순간 그 위를 뛰어넘는다. 둘째 폭발이 따라오는 세탁실에서만 물러나 기다린다. 한 번도 들키지 않아 경보가 울리지 않는다
            "leap": """chase 0 8; go 376; tap attack; go 610; leap 800; go 1252; tap attack; go 1465; leap 1700; go 2070; tap attack; go 2270; leap 2500;
                go 3318; tap attack; go 3505; leap 3760; go 3850; leap 4060; go 4420; chase 15 6; go 4560; face r; tap attack; go 4440; until dead 19 6;
                go 5890; chase 21 6; go 6354; tap attack; go 6545; leap 6800; expect not raised 1 0; go 7320; wait 0.5""",
            # 환기구 위로 건너간다. 등을 돌린 이들만 소리 없이 쓰러뜨리고 자폭병은 하나도 깨우지 않는다. 마지막 셋은 등 위로 뛰어넘어 뒤에 내려선다
            "vents": """with dash,double_jump; chase 0 8; go 590; hop 800; until floor 1; leap 870; until floor 1; go 1110; leap 1270; go 1490; leap 1650; go 1870; leap 2005; until floor 1; chase 8 2; go 2250;
                leap 2400; chase 9 3; go 2630; leap 2830; go 3020; leap 3120; until floor 1;
                go 3300; hop 3420; until floor 1; leap 3570; until floor 1; go 3765; leap 3900; until floor 1; chase 14 4; go 4440; chase 15 6;
                go 4440; hop 4660; until floor 1; leap 4790; until floor 1; go 4985; leap 5120; until floor 1; chase 20 4; go 5500; until floor 1;
                go 5890; chase 21 6; go 6465; hop 6880; expect not raised 1 0; expect alive 22 4 0; chase 26 4; expect hearts 3 0; go 7320; wait 0.5""",
        },
        "rules": {
            "자폭병은 등이 깨진 자리로 달려와 터지고 그 밑의 경비가 함께 쓰러진다": "wait 0.3; slay 0; put 376 600; face r; until lamp 2; tap attack; until dead 2 3; expect dead 1 0; expect not raised 1 0; expect shots 1 0",
            "등을 깬 다음에 더 쏘아도 자폭병은 정한 자리로 간다": "wait 0.3; slay 0; put 376 600; face r; until lamp 2; tap attack; wait 0.5; tap attack; wait 0.4; tap attack; until dead 2 3; expect dead 1 0; expect hearts 3 0",
            "자폭병은 요원이 아니라 소리가 난 자리로 온다. 쏘고 비켜서면 다치지 않는다": "wait 0.3; slay 0; put 376 600; face l; wait 0.2; tap attack; go 140; until dead 2 5; expect not raised 1 0; expect hearts 3 0",
            "방패에 튕긴 소리가 뒤의 자폭병을 부른다": "wait 0.3; put 2080 600; face r; until man 2; tap attack; until dead 7 4; expect dead 6 0; expect shots 1 0",
            "처치실의 방패병은 터진 자리를 살피러 왔다가, 못 찾으면 등을 보이고 돌아간다": "slay 6; slay 7; slay 8; slay 9; wait 3; put 3250 600; go 3318; until lamp 2; tap attack; until dead 12 3; expect not dead 13 0; until mood 13 SEEKING 2; until mood 13 LOST 12; until away 13 4; expect away 13 0; expect hearts 3 0; expect not raised 1 0",
            "세탁실에서는 터지는 소리가 둘째 자폭병을 부르고, 살피러 오던 방패병까지 함께 쓰러진다": "slay 14; wait 3; put 4420 600; chase 15 6; go 4560; face r; until lamp 2; tap attack; go 4440; until dead 17 3; expect dead 16 0; expect not dead 18 0; until dead 19 5; expect dead 18 0; expect hearts 3 0; expect not raised 1 0",
            "터지는 소리가 다음 자폭병을 부른다": "slay 21; wait 3; put 6290 600; go 6354; until lamp 2; tap attack; go 6200; until dead 25 3; expect dead 22 0; expect dead 23 0; expect dead 24 0; expect not dead 27 0; until dead 27 5; expect dead 27 0; expect hearts 3 0",
            "배전함에 손을 대면 셋의 머리 위에서 등이 번쩍이고 꺼져 둘이 눈을 가린다. 불은 켜지지 않았다": "slay 21; wait 3; put 6300 600; go 6390; until taken 5; wait 0.1; expect reels 23 0; expect reels 24 0; expect not alarm 0",
            "배전함을 쏘면 등이 꺼지기만 한다. 총소리만 냈을 뿐 불은 켜지지 않았다": "slay 21; wait 3; put 6150 600; face r; until plug 2; tap attack; wait 0.45; tap attack; wait 0.45; tap attack; until taken 5; wait 0.1; expect not reels 23 0; expect not lamp 0; expect not alarm 0",
            "앞을 못 보는 자폭병은 코앞에 선 요원도 모른다": "wait 1; seat 1 690 600; put 975 600; face l; wait 1; expect mood 2 UNAWARE 0; until close 2 74 4; tap attack; wait 0.4; expect dead 2 0; expect mood 1 UNAWARE 0; expect hearts 3 0",
        },
        "falls": (0.0, 1.5),
        "lost": (1.5, 6.5),      # 만남이 다섯이다. 한 만남에서 잃는 체력은 셋이던 때와 비슷하다
    },
    "relay_station:1": {
        "ways": {
            # 멈추지 않고 달린다. 스킬 없이 장치 둘을 붙어서 부수고, 되돌아온 VEIL 의 한 발로 셋을 쓰러뜨린다. 둘째 장치는 위층으로 지나친다
            "run": """wait 0.3; go 380; leap 530; until floor 1; chase 0 3; go 745; tap attack; hold move_right; wait 0.45; tap attack; until dead 2 1; free move_right;
                go 1290; leap 1370; until floor 1; leap 1520; until floor 1; go 1730; leap 1890; until floor 2; chase 5 3; go 2390; until floor 1; leap 2530; until floor 1;
                hold move_right; until level -1 536 3; until level -1 600 3; until not man 0.01; tap attack; wait 0.45; tap attack; until dead 8 1; free move_right; go 3300; wait 0.3""",
            # 장치 셋을 모두 부순다. 둘째 장치는 캐비닛 사이의 틈으로 내려서서 등 뒤에서 부순다. 스킬은 쓰지 않는다
            "drop": """wait 0.6; go 380; leap 530; until floor 2; wait 0.3; chase 0 4; wait 0.3; go 745; tap attack; wait 0.6; tap attack; until dead 2 1; until calm 3;
                go 1290; leap 1370; until floor 1; leap 1520; until floor 1; go 1725; wait 0.4; hold move_right; until level -1 600 3; free move_right; go 1850; until not man 0.01; tap attack; wait 0.6; tap attack;
                until dead 4 1; wait 0.5; go 2170; leap 2300; until floor 2; go 2330; leap 2400; until floor 2; leap 2530; until floor 2; go 2655; wait 0.4; hold move_right; until level -1 536 3; until level -1 600 3;
                free move_right; tap attack; wait 0.6; tap attack; until dead 8 1; go 3300; wait 0.3""",
            # 앞의 두 장치를 부수지 않고 그 너머로 건너간다. VEIL 없이 있는 시간이 가장 긴 길이다. 셋째 만남의 등불 밑은 대시로 지난다
            "over": """with dash; wait 0.3; go 270; leap 350; until floor 1; go 390; leap 550; until floor 1; hold move_right; until level -1 600 3; tap attack; free move_right;
                go 1290; leap 1370; until floor 1; leap 1520; until floor 1; hold move_right; until level -1 600 3; free move_right; go 2170; leap 2300; until floor 2; go 2425; dash; go 2555; tap attack; wait 0.1;
                go 2690; leap 2900; hold move_right; until floor 2; tap attack; wait 0.45; tap attack; wait 0.4; free move_right; go 3300; wait 0.2""",
        },
        "rules": {
            "장치 둘레의 경비는 VEIL 에게도 안 보이고, 부수면 보인다": "wait 0.3; put 500 600; face r; wait 0.2; expect hid 1 0; expect hid 0 0; put 750 600; wait 0.1; expect cut 0; tap attack; wait 0.1; expect not box 0 0; expect not cut 0; expect not hid 1 0",
            "붙어서 조용히 부수면 다음 한 발이 셋까지 맞힌다": "wait 0.3; slay 6; put 2900 600; face r; wait 0.2; tap attack; wait 0.1; expect not box 2 0; expect mood 7 UNAWARE 0; expect armed 0; wait 0.5; tap attack; wait 0.5; expect dead 7 0; expect dead 8 0; expect dead 9 0; expect not armed 0",
            "쓰지 않은 그 한 발은 다음 장치에 들어서면 사라진다": "wait 0.3; slay 0; put 750 600; face r; wait 0.1; tap attack; wait 0.2; expect armed 0; put 1560 418; wait 0.2; expect cut 0; expect not armed 0",
            "VEIL 이 끊기면 하던 말도 끊긴다": "wait 0.4; expect says dark 0; put 1560 418; wait 0.2; expect cut 0; expect not says dark 0",
            "멀리서 요란하게 부수면 셋까지 맞히지 않는다": "wait 0.3; slay 0; hp 30; put 640 600; face r; wait 0.2; hold attack; until not box 0 4; free attack; expect not box 0 0; expect not armed 0",
            "장치가 터지면 요원을 쏘던 경비가 요원을 놓친다": "wait 0.3; slay 6; hp 30; put 2890 600; face l; tap attack; until mood 7 ENGAGED 4; face r; tap attack; wait 0.1; expect not box 2 0; expect mood 7 SEEKING 0; expect not alarm 0",
            "장치마다 제 둘레에서만 VEIL 을 끊는다": "wait 0.3; put 1250 600; wait 0.2; expect not cut 0; put 1560 418; wait 0.2; expect cut 0; put 2200 600; wait 0.2; expect not cut 0; expect box 0 0; expect box 1 0; expect box 2 0",
            "들켜서 상자 뒤에 서 있으면 반대쪽에서 하나가 더 온다": "wait 0.3; slay 0; slay 1; slay 2; hp 30; put 1530 600; face r; until alarm 9; put 1400 600; until crew 3 8; expect crew 3 0; expect alarm 0",
            "보이는 데 서 있으면 더 오지 않는다": "wait 0.3; slay 0; slay 1; slay 2; hp 30; put 1530 600; face r; until alarm 9; wait 8; expect alarm 0; expect not crew 3 0",
            "쓰러지면 앞에서 부순 장치는 부서진 채로 두고, 이번 만남의 장치는 다시 선다": "wait 0.3; slay 0; put 750 600; face r; wait 0.1; tap attack; wait 0.2; expect not box 0 0; go 1230; wait 0.2; put 1720 600; hp 1; until hearts 0 6; wait 1.5; expect not box 0 0; expect box 1 0; expect not cut 0",
        },
        "falls": (0.0, 1.5),
        "lost": (1.0, 4.0),
    },
    "substation:2": {
        "begin": "cut 0 5; until night 3",
        "ways": {
            # 스킬 없이 땅으로 간다. 배전함은 들어오면서 쏘아 부숴 두었다. 살피러 온 하나는 발판에서 내려서며, 둘은 지나간 뒤에 쫓아가서 쓰러뜨린다. 문 앞의 셋은 크게 한 발 쏘아 불러내고, 못 찾고 돌아설 때 뒤를 친다
            "quiet": """cut 0 5; until night 3; smash 0; until before 1 1215 5; go 1262; until floor 2; face l; chase 1 3; go 790; face r; until mood 3 LOST 12; chase 2 6; chase 3 6; go 1880; face r; tap attack;
                go 1440; face r; until mood 8 LOST 12; chase 6 8; chase 7 8; chase 8 8; expect not raised 1 0; expect hearts 3 0; go 2680; wait 1""",
            # 멈추지 않고 달린다. 발판에서 발판으로 건너뛰어 살피러 오는 셋과 문 앞의 셋 위로 지나간다. 저격수만 지나가는 길에 쓰러뜨린다
            "over": """with dash,double_jump; cut 0 5; until night 3; go 1235; hold move_right; hold jump; wait 0.4; free jump; wait 0.03; hold jump; wait 0.3; dash; until floor 2; free jump; wait 0.03; tap attack;
                go 1772; hold move_right; hold jump; wait 0.4; free jump; wait 0.03; hold jump; until floor 2; free jump; go 2212; hold move_right; hold jump; wait 0.4; free jump; wait 0.03; hold jump; wait 0.36;
                dash; until floor 2; free move_right; free jump; expect not raised 1 0; expect hearts 3 0; go 2680; wait 1""",
            # 모두 사냥한다. 저격수, 나란히 온 둘, 불러낸 셋을 차례로 등 뒤에서 쓰러뜨린다
            "hunt": """with dash,double_jump; cut 0 5; until night 3; go 1235; hold move_right; hold jump; wait 0.4; free jump; wait 0.03; hold jump; wait 0.3; dash; until floor 2; free move_right; free jump;
                chase 4 2; go 1770; hop 2090; until floor 2; face l; chase 3 3; chase 2 3; face r; wait 0.45; tap attack; go 1960; hop 2120; until floor 2; until before 8 2215 6; go 2262; until floor 2;
                face l; chase 8 3; chase 7 3; chase 6 3; expect dead 8 0; expect dead 7 0; expect dead 6 0; go 2680; wait 1""",
        },
        "rules": {
            "차단기를 내리면 남은 경비가 하나씩 차단기를 살피러 오고, 맨 뒤의 둘은 나란히 온다": "cut 0 5; until night 3; expect mood 1 UNAWARE 0; until mood 1 SEEKING 1; expect mood 3 UNAWARE 0; until mood 3 SEEKING 2; expect mood 2 UNAWARE 0; until before 1 1215 5; until before 2 1300 12; expect before 3 1400 0; expect hearts 3 0; expect not raised 1 0",
            "저격수와 드론은 어둠에 숨은 요원을 못 본다": "cut 0 1 2 3; until night 3; put 1640 448; wait 2.5; expect hearts 3 0; put 1000 600; wait 3; expect hearts 3 0; expect mood 4 UNAWARE 0; expect mood 5 UNAWARE 0",
            "저격수는 한 발만 쏘고 숨은 요원은 못 맞히고, 한자리에서 이어 쏘는 요원은 맞힌다": "cut 0 1 2 3 5; until night 3; put 1420 600; face l; tap attack; wait 2.5; expect hearts 3 0; hold attack; wait 2.5; free attack; expect not hearts 3 0",
            "무전이 끝나도 불은 켜지지 않고 증원만 온다": "cut 0 5; until night 3; hp 30; put 1300 600; until raised 1 8; expect not alarm 0; until crew 2 5; expect crew 2 0; wait 2; expect not alarm 0",
            "그 자리를 벗어나면 증원은 못 찾고 돌아간다": "cut 0 5; until night 3; hp 60; put 1300 600; until raised 1 8; slay 1; slay 2; slay 3; until crew 2 5; put 140 600; until not crew 1 40; expect not crew 1 0",
            "쓰러지면 내린 차단기 앞에 다시 서고, 내리기 전에 쓰러뜨린 적은 다시 서지 않는다": "cut 0 5; until night 3; wait 1; slay 1; slay 4; fall; wait 2; expect level -1 438 0; expect hearts 3 0; expect open 0; expect dead 0 0; expect dead 5 0; expect not dead 1 0; expect not dead 4 0",
            "아무도 쓰러뜨리지 않고 차단기를 내렸으면 넷이 살피러 오고, 쓰러졌다가 다시 서면 차단기 왼쪽은 비어 있다": "cut; until night 3; until mood 0 SEEKING 1; until mood 1 SEEKING 1; until mood 3 SEEKING 2; fall; wait 2; expect dead 0 0; expect dead 5 0; expect not dead 1 0; expect not dead 2 0; expect not dead 3 0; expect not dead 4 0",
            "불이 꺼지는 사이에 쓰러져도 내린 차단기 앞에 다시 선다": "cut 0 5; wait 0.4; fall; until night 3; wait 2; expect level -1 438 0; expect hearts 2 0; expect open 0; expect not dead 1 0",
            "케이블을 끊어 두었으면 차단기를 살피러 오던 경비가 하늘빛 전기를 밟고 굳어 서고, 저절로 쓰러지지는 않는다": "hp 9; put 400 600; face r; tap attack; wait 0.5; tap attack; wait 0.5; tap attack; wait 4; cut; until night 3; until reels 3 13; expect alive 3 3 0; expect not raised 1 0; wait 5; expect alive 3 3 0",
            "문 앞의 셋은 자리를 지키다가 총소리를 듣고 줄지어 나온다": "cut 0 1 2 3 5; until night 3; put 1860 600; face r; wait 3; expect mood 6 UNAWARE 0; tap attack; go 1440; until before 6 2000 9; expect before 7 2100 0; expect before 8 2150 0; expect not raised 1 0; expect hearts 3 0",
        },
        "falls": (0.0, 1.5),
        "lost": (1.0, 4.0),
    },
    "control_corridor": {
        "ways": {
            # 빈 윤곽을 알아보고 쏜다. 첫째와 둘째 만남에서는 거짓을 찢은 총알이 뒤에 선 주인까지 쓰러뜨리고, 셋째와 넷째 만남에서는 총소리에 달려오는 둘을 어둠 속에서 하나씩 받는다.
            # 셋째 만남의 발판에 선 하나는 그 밑으로 한 걸음 다가서야 총구가 닿는다
            "read": """wait 0.3; go 300; tap attack; wait 0.4; go 850; tap attack; wait 0.45; until man 2; tap attack; wait 0.45; until man 2; tap attack; wait 0.4; go 1500; tap attack; wait 0.45; until man 2; tap attack; wait 0.45; until man 2; tap attack; wait 0.4;
                go 1620; until man 1; tap attack; wait 0.4; go 2589; wait 0.3; tap attack; wait 0.45; until man 2; tap attack; wait 0.45; until man 2; tap attack; wait 0.45; until man 2; tap attack; wait 0.4; go 3380; wait 0.4""",
            # 손전등으로 소리 없이 찢는다. 등을 보인 하나는 뒤에 붙어 쓰러뜨리고, 화면을 쏘아 꺼서 둘째 만남의 셋을 어두운 바닥으로 불러낸다
            "torch": """wait 0.3; tap skill; wait 0.1; tap skill; chase 1 6; go 800; tap skill; go 878; tap skill; go 666; face r; until lamp 2; tap attack; wait 0.45; until man 4; tap attack; wait 0.3; go 760; until man 4; tap attack;
                wait 0.3; go 858; until man 4; tap attack; wait 0.45; go 1540; tap skill; wait 0.1; tap skill; go 1620; until man 2; tap attack; wait 0.45; until man 3; tap attack; wait 0.45; until man 3; tap attack; wait 0.45;
                go 2630; tap skill; wait 0.1; tap skill; until man 3; tap attack; wait 0.45; until man 3; tap attack; wait 0.45; go 2690; until man 3; tap attack; wait 0.4; go 3380; wait 0.4""",
            # 셋째 만남을 위로 넘는다. 손전등으로 거짓을 소리 없이 찢고, 발판에 선 하나를 뛰어들어 쓰러뜨린 다음, 등을 돌린 하나의 뒤로 내려서서 이어 쓰러뜨린다
            "over": """with dash,double_jump; wait 0.3; go 300; tap attack; wait 0.4; go 850; tap attack; wait 0.45; until man 2; tap attack; wait 0.45; until man 2; tap attack; wait 0.4; go 1540; tap skill; wait 0.1; tap skill; hop 1670; until floor 1; hop 1790; chase 10 3; until floor 1;
                chase 11 3; face r; hold attack; until dead 12 2; free attack; wait 0.4; go 2589; wait 0.3; tap attack; wait 0.45; until man 2; tap attack; wait 0.45; until man 2; tap attack; wait 0.45; until man 2; tap attack; wait 0.4; go 3380; wait 0.4""",
            # 멈추지 않고 달리면서 앞에 보이는 것을 쏜다
            "run": """with dash,double_jump; chase 1 6; go 840; hold move_right; hold attack; until dead 7 1.5; until dead 6 1.5; free attack; free move_right; go 1500; hold move_right; hold attack; until dead 12 3; free attack; free move_right;
                go 2589; hold move_right; hold attack; until dead 18 3; free attack; free move_right; go 3380; wait 0.3""",
        },
        "falls": (0.0, 1.5),
        "lost": (1.5, 4.0),
    },
    # 앞서가는 탐조등의 빛을 따라간다. 빛의 규칙은 tools/RuleSmoke.gd 의 dark_rail 이 본다
    "escape_conceal": {
        "ways": {
            # 되돌아오는 빛은 대시로 뚫고, 등 뒤에서 오는 수색대는 칸에 숨어 앞으로 보낸 뒤 뒤에서 쓰러뜨린다
            "dash": """with dash,double_jump; wait 0.3; go 1500; chase 0 6; go 1850; dash; go 2100; chase 1 6; chase 2 6; go 2680; hold move_right; until not beam 1 118 3; dash; tap attack; free move_right; chase 3 2;
                wait 0.4; dash; go 3240; hold move_down; until past 6 3270 6; until past 7 3270 3; until past 8 3270 3; free move_down; chase 8 3; dash; chase 7 3; chase 6 3; go 3880; wait 1""",
            # 대시와 이중 점프가 없는 요원. 빛이 되돌아오면 언제나 칸에 숨는다
            "hide": """wait 0.3; go 1500; chase 0 6; go 1770; hold move_down; until beam 0 -150 4; free move_down; go 2100; chase 1 6; chase 2 6; go 2820; hold move_down; until beam 1 -105 4; free move_down; chase 3 3;
                go 3240; hold move_down; until past 6 3270 6; until past 7 3270 3; until past 8 3270 3; free move_down; chase 8 3; chase 7 3; chase 6 3; chase 4 3; wait 0.25; face r; hold attack; until dead 5 3; free attack; go 3880; wait 1""",
            # 멈추지 않고 달린다. 마지막에도 숨지 않고 VEIL 의 소리에 비친 길로 곧장 나간다
            "run": """with dash,double_jump; go 1500; chase 0 6; go 1850; dash; go 2100; chase 1 6; chase 2 6; go 2680; hold move_right; until not beam 1 118 3; dash; tap attack; free move_right; chase 3 2; go 3880; wait 1""",
        },
        "falls": (0.0, 1.5),
        "lost": (1.0, 4.0),
    },
}
WAYS |= {f"{room}_{k}": v for room, r in ROOMS.items() for k, v in r["ways"].items()}


# 이 길은 어느 방의 것인가. 시험판의 첫 방이면 비운다.
def _room_of(way: str) -> str:
    return next((r for r in ["alley", *ROOMS] if way.startswith(r + "_")), "")


def _go(plan: str, a: argparse.Namespace, out: Path | None = None, room: str = "") -> tuple[int, str]:
    with tempfile.TemporaryDirectory(prefix="nightplay_", ignore_cleanup_errors=True) as td:
        way = WAYS.get(f"{room or a.room}_{plan}") or WAYS.get(plan, plan)      # 방을 따로 적었으면 길 이름에는 방을 붙이지 않아도 된다
        env = isolated_env(Path(td), {"NIGHT_PLAN": way, "NIGHT_FROM": str(a.frm), "NIGHT_HP": str(a.hp or ""),
                                      "NIGHT_FILM": a.film, "NIGHT_OUT": str(out.resolve()).replace("\\", "/") if out else "",
                                      "NIGHT_CAPTIONS": "1" if a.captions else "", "NIGHT_PICKS": getattr(a, "picks", ""), "NIGHT_SKILLS": a.skills})
        if a.touch:
            env["SHOT_TOUCH"] = "1"
        env["EOY_NIGHT_ROOM"] = room or a.room or _room_of(plan)
        if plan == "cards":
            env |= {"NIGHT_CARDS": "1", "EOY_TRY": "dark"}
        if plan == "flow":
            env["NIGHT_FLOW"] = "1"
        if out is None:
            try:
                return run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", "tools/night_play.tscn"], env, a.timeout)
            except subprocess.TimeoutExpired as late:       # 멈춘 데까지를 읽을 수 있어야 까닭을 안다
                log = str(late.output or "") + str(late.stderr or "")
                last = next((ln for ln in reversed(log.splitlines()) if "[NIGHT]" in ln), "로그 없음").replace("[NIGHT] ", "")
                return -1, f"{log}\n[NIGHT] FAIL: {a.timeout}초를 넘겼다. 마지막 말은 {last}\n"
        window = [a.size if x == "1280x720" else x for x in WINDOW_ARGS]
        return run_hidden(window + ["tools/night_play.tscn"], env, a.timeout)


# 꾀를 부리지 않는 사람은 끝까지 갈 수는 있되 값을 치러야 한다. 모두 합쳐 이만큼은 쓰러지고, 이보다 자주 쓰러지지는 않는다.
MEETS = 9                       # 한 방의 만남은 이보다 적다
FALLS: dict[str, tuple[float, float]] = {"": (1.0, 8.0), "alley": (0.4, 5.0)}


def _odds(a: argparse.Namespace) -> int:
    main_room = a.room not in ("", "alley")

    def one(seed: int) -> tuple[int, list[int], float, str, str, list[int], list[int]]:
        log = _go("; ".join([*filter(None, [ROOMS.get(a.room, {}).get("begin", "")]), f"casual 145 {seed}"]), a)[1]
        falls, lost, rang, act = [0] * MEETS, [0] * MEETS, [0] * MEETS, 0
        for ln in log.splitlines():
            act = min(int(m.group(1)), MEETS - 1) if (m := re.search(r"만남: \d -> (\d)", ln)) else act
            falls[act] += "쓰러짐:" in ln
            rang[act] += "경보: false -> true" in ln
            if m := re.search(r"하트: (\d+) -> (\d+)", ln):
                lost[act] += max(int(m.group(1)) - int(m.group(2)), 0)
        end = next((ln.split("[NIGHT] ", 1)[1].strip() for ln in reversed(log.splitlines()) if "끝. 출구" in ln), "로그 없음")
        if a.logs:
            Path(a.logs).mkdir(parents=True, exist_ok=True)
            Path(a.logs, f"{seed}.txt").write_text(log, encoding="utf-8")
        good = "출구 닿음" in end and "SCRIPT ERROR" not in log
        return seed, falls, float(end.split()[0]) if good else 0.0, end, "PASS" if good else "FAIL", lost, rang

    with ThreadPoolExecutor(5) as ex:
        runs = list(ex.map(one, range(1, a.runs + 1)))
    for seed, falls, secs, end, word, lost, rang in runs:
        print(word, seed, falls, f"{secs:.0f}초" if word == "PASS" else end, f"잃은 체력 {lost} 경보 {rang}" if main_room else "")
    room = ROOMS.get(a.room, {})
    meets = max([2] + [i for r in runs for k in (1, 5, 6) for i in range(MEETS) if r[k][i]]) + 1
    mean, hurt, bell = ([sum(r[k][i] for r in runs) / len(runs) for i in range(meets)] for k in (1, 5, 6))
    want, cost = FALLS.get(a.room, room.get("falls", (0.0, 99.0))), room.get("lost", (0.0, 99.0))
    fine = all(r[4] == "PASS" for r in runs) and want[0] <= sum(mean) <= want[1] and cost[0] <= sum(hurt) <= cost[1]
    print("PASS" if fine else "FAIL", "만남마다 쓰러진 횟수 평균 %s, 합 %.1f (바라는 범위 %.1f ~ %.1f), 걸린 시간 평균 %.0f초" % (
        [round(m, 1) for m in mean], sum(mean), *want, sum(r[2] for r in runs) / len(runs))
        + (", 만남마다 잃은 체력 평균 %s, 합 %.1f (바라는 범위 %.1f ~ %.1f), 경보가 울린 횟수 평균 %s" % (
            [round(h, 1) for h in hurt], sum(hurt), *cost, [round(b, 1) for b in bell]) if main_room else ""))
    return 0 if fine else 1


def _tell(log: str) -> bool:
    ok = True
    for ln in log.splitlines():
        if "SCRIPT ERROR" in ln or "ERROR:" in ln or "at: " in ln or "Parse Error" in ln:
            print(ln)
            ok = ok and "SCRIPT ERROR" not in ln and "Parse Error" not in ln
        elif "[NIGHT]" in ln:
            print(ln.split("[NIGHT] ", 1)[1])
    return ok and "[NIGHT] DONE" in log


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    for name in ("log", "pics", "cards", "flow", "check", "odds"):
        p = sp.add_parser(name)
        if name == "pics":
            p.add_argument("out")
        if name in ("cards", "flow"):
            p.add_argument("--out", default="")
        if name in ("log", "pics"):
            p.add_argument("plan")
        p.add_argument("--from", dest="frm", type=int, default=0)
        p.add_argument("--hp", type=int, default=0)
        p.add_argument("--film", default="")
        p.add_argument("--size", default="1280x720")
        p.add_argument("--touch", action="store_true")
        p.add_argument("--captions", action="store_true")
        p.add_argument("--room", default="")
        p.add_argument("--skills", default="")
        p.add_argument("--sheet", default="")
        p.add_argument("--cols", type=int, default=3)
        p.add_argument("--width", type=int, default=640)
        p.add_argument("--timeout", type=int, default=400 if name == "odds" else 200)
        if name == "odds":
            p.add_argument("--runs", type=int, default=12)
            p.add_argument("--logs", default="")
            p.add_argument("--picks", default="")
    a = ap.parse_args()
    if a.cmd == "odds":
        return _odds(a)
    if a.cmd == "log":
        return 0 if _tell(_go(a.plan, a)[1]) else 1
    if a.cmd == "flow" and not a.room:
        ap.error("flow 는 --room 으로 본편의 방을 적는다")
    if a.cmd in ("cards", "flow") and not a.out:
        return 0 if _tell(_go(a.cmd, a)[1]) else 1
    if a.cmd in ("pics", "cards", "flow"):
        out = Path(a.out)
        fresh(out)
        ok = _tell(_go(a.plan if a.cmd == "pics" else a.cmd, a, out)[1])
        if a.sheet:
            cmd_sheet(argparse.Namespace(dir=str(out), path=a.sheet, cols=a.cols, width=a.width, match=""))
        return 0 if ok else 1
    bad = 0
    ways = [w for w in WAYS if not a.room or _room_of(w) == a.room]
    rules = [] if a.room else [(n, p, "") for n, p in RULES.items()]
    rules += [(n, p, room) for room, r in ROOMS.items() if a.room in ("", room) for n, p in r.get("rules", {}).items()]
    rooms = [r for r in ROOMS if a.room in ("", r)]
    if not ways:
        print(f"FAIL {a.room} 에 적어 둔 길이 없다(ROOMS)")
        return 1
    with ThreadPoolExecutor(4) as ex:
        for name, (rc, log) in zip(ways, ex.map(lambda n: _go(n, a), ways)):
            last = next((ln.split("[NIGHT] ", 1)[1] for ln in reversed(log.splitlines()) if "끝. 출구" in ln), "로그 없음")
            good = "출구 닿음, 쓰러진 횟수 0," in last and "SCRIPT ERROR" not in log and "FAIL:" not in log
            bad += not good
            print("PASS" if good else "FAIL", name, last)
        for (name, _, _), (rc, log) in zip(rules, ex.map(lambda r: _go(r[1], a, None, r[2]), rules)):
            lost = [ln.split("[NIGHT] ", 1)[-1] for ln in log.splitlines() if "FAIL:" in ln or "SCRIPT ERROR" in ln]
            good = not lost and "PASS:" in log and "[NIGHT] DONE" in log
            bad += not good
            print("PASS" if good else "FAIL", name, " / ".join(lost))
        for room, (rc, log) in zip(rooms, ex.map(lambda r: _go("flow", argparse.Namespace(**{**vars(a), "room": r})), rooms)):
            lost = [ln.split("[NIGHT] ", 1)[-1] for ln in log.splitlines() if "[NIGHT] FAIL" in ln or "SCRIPT ERROR" in ln]
            good = not lost and "[NIGHT] DONE" in log
            bad += not good
            print("PASS" if good else "FAIL", room, "지도에서 들어가 출구로 나가기까지", " / ".join(lost) if lost or good else "끝까지 가지 못했다")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
