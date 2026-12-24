# VEIL 을 이 게임의 중심으로 세우는 방향

2026-12-24 에 사용자가 "VEIL 이 유일한 차별점인데 잘 안 살고 있다"고 짚은 뒤에 정리했다. 1절과 2절은 조사와 진단이고, 3절은 제안이다.
3절에서 사용자가 아직 정하지 않은 것은 줄 끝에 적었다.

## 1. 다른 게임은 어떻게 했나

| 게임 | 한 일 | 우리에게 주는 원리 |
| --- | --- | --- |
| Halo 3: ODST | 어두운 도시에서 바이저가 적을 윤곽선으로 그린다 | 어둠이 있어야 윤곽선이 값을 얻는다 |
| Batman: Arkham Asylum | 벽 너머까지 보이는 탐정 시야를 많은 사람이 끝까지 켜 두어 배경이 묻혔다 | 늘 켜진 공짜 정보는 배경이 된다 |
| Ghost Recon Advanced Warfighter | 동료나 무인기가 본 적에만 표시를 붙이고, 전파 방해가 걸리면 그 표시가 사라진다 | 직접 본 것은 다시 짚지 않는다. 그래야 누가 대신 봐 준 것이 드러난다 |
| Mark of the Ninja | 주인공이 못 보는 적은 플레이어에게도 보이지 않고 소리만 원으로 그려진다 | 옆에서 보는 화면에서는 먼저 가려야 알려 주는 일이 뜻을 갖는다 |
| Hellblade | 화면 표시 없이 목소리로 등 뒤의 공격을 알린다 | 눈이 닿지 않는 곳을 맡으면 꼭 필요한 목소리가 된다 |
| Titanfall 2 | 떨어져 있는 임무 하나를 두어 BT 의 빈자리를 겪게 한다 | 한 번은 빼앗아 보아야 값을 안다 |
| Left 4 Dead, Hades | 방금 일어난 일에 맞는 말을 조건표에서 고른다 | 지켜보고 있다는 느낌은 말의 양이 아니라 조건에서 나온다 |
| Metal Gear Solid 2, Portal | 내내 믿던 길잡이가 같은 통로로 속인다 | 배신은 익숙해진 버릇을 그대로 쓸 때 통한다 |

출처는 [ODST 체험기](https://kotaku.com/halo-3-odst-campaign-impressions-the-tension-bungie-b-452583540),
[Arkham 아트 디렉터의 말](https://www.gameinformer.com/b/news/archive/2010/07/14/rocksteady-to-tone-down-x-ray-vision-in-arkham-asylum-2.aspx),
[Ghost Recon 안내서](https://www.ghostrecon.net/html/AM-Tactical-Control.htm),
[Mark of the Ninja 의 다섯 규칙](https://www.gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules),
[Hellblade 리뷰](https://www.videogamer.com/reviews/hellblade-senuas-sacrifice-review1),
[Titanfall 2 개발진 소개](https://news.xbox.com/en-us/2016/09/29/building-single-player-titanfall-2/),
[Left 4 Dead 발표 정리](https://emshort.blog/2012/03/16/gdc-2012-talk-on-dynamic-dialogue/),
[Hades 인터뷰](https://www.gamedeveloper.com/design/how-supergiant-weaves-narrative-rewards-into-i-hades-i-cycle-of-perpetual-death),
[Portal 인터뷰](https://www.gamedeveloper.com/business/still-alive-kim-swift-and-erik-wolpaw-talk-portal),
[Metal Gear Solid 2 분석](https://www.wurb.com/stack/?p=154)이다.
미군 야투경의 윤곽 표시는 [L3Harris](https://www.l3harris.com/all-capabilities/enhanced-night-vision-goggle-binocular-envg-b)와
[TWZ](https://www.twz.com/37605/the-view-through-the-armys-new-night-vision-goggles-looks-straight-out-of-a-video-game.md)를 보았다.

## 2. 우리 게임의 문제

- **이미 보이는 것을 다시 짚었다.** 옆에서 보는 화면이라 적이 모두 보이는데, 그 위에 마름모를 얹었다. 없어도 되는 표시였다.
- **입이 막혀 있었다.** 화면 밖의 적을 말로 알리는 기능이 2026-08-15 부터 걸어가며 만나는 적에게는 한 번도 나오지 않았다([`known_issues.md`](known_issues.md)).
- **VEIL 이 있어서 할 수 있는 일이 없고, 사라져도 잃는 것이 적다.** 전파 방해나 시야 붕괴가 연출로만 남는다.
- **방금 한 일을 알아보지 못한다.** 맞거나, 아슬아슬하게 이기거나, 같은 자리에서 여러 번 쓰러져도 아무 말이 없다.

## 3. 방향

VEIL 은 요원이 볼 수 없는 것을 본다. 그래서 함께 있으면 할 수 있는 일이 생기고, 없어지면 바로 느껴져야 한다.

1. **어둠 속의 눈.** 불이 꺼지면 적은 앞을 못 보고, 요원은 VEIL 이 그려 주는 윤곽으로 본다. 변전소 셋째 방은 이미 차단기를 내려야 문이 열리므로
   그 순간 불이 꺼지게 하면 된다. 다음에 나오는 블랙아웃 방은 통신까지 끊긴 곳이라, 같은 어둠을 VEIL 없이 지나게 된다.
   4막부터는 윤곽이 끊겨 보이고, 5막에서는 라이벌이 어둠 속에 가짜 윤곽을 그린다. 배우고, 기대고, 잃고, 속는 순서가 된다. (사용자 결정을 기다린다)
2. **등 뒤의 눈.** 늘 떠 있는 화살표를 없애고, 화면 밖의 적이 쏘려는 순간에만 그 방향을 요원 곁에 짧게 켜고 말로 알린다. (사용자 결정을 기다린다)
3. **지켜본 티.** 방금 한 일에 맞는 말을 고른다. 전파 방해 장치를 부수면 시야가 돌아오면서 둘레의 적이 한꺼번에 드러난다. (사용자 결정을 기다린다)

새 단추는 만들지 않는다. 셋 다 화면에 늘 떠 있는 것을 줄이는 쪽이다.

**재는 법.** 같은 방을 VEIL 을 켜고 끈 채로 돌려 맞은 횟수를 견준다. 차이가 없으면 아직 장식이다. 말의 양은 `tools/fun_probe.py run` 의 `said`(말의 수)와
`hush`(가장 긴 침묵) 칸으로 본다.

## 4. 이미 한 것 (2026-12-24)

- 마름모를 없애고 적의 몸을 따라 윤곽을 긋는다. 공격이 임박하면 주황으로 바뀌고 조준틀이 조여든다(`ActorRig.veil_line`, `VeilSight._look`).
- 화면 귀퉁이의 눈이 짚은 적과 위험한 쪽을 보고, 말할 때 깜빡이고, 전파 방해에서 헤맨다(`VeilEye.glance`, `blink`, `lose`).
- 말로 알리는 기능을 되살리고, 등 뒤와 위아래, 화면 밖에서 겨누는 적에게만 쓰게 했다(`VeilSight._unseen_side`).

물린 적이 있는 것은 다시 꺼내지 않는다. 흔들리는 자막, 라이벌이 말할 때의 번쩍임, 잦은 소개 대사, 너무 이른 방향 콜, 넓힌 정찰 반경이다.
