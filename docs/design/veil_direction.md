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
[Left 4 Dead 발표 정리](https://emshort.blog/2012/03/16/gdc-2012-talk-on-dynamic-dialogue/),
[Hades 인터뷰](https://www.gamedeveloper.com/design/how-supergiant-weaves-narrative-rewards-into-i-hades-i-cycle-of-perpetual-death),
[Portal 인터뷰](https://www.gamedeveloper.com/business/still-alive-kim-swift-and-erik-wolpaw-talk-portal),
[Metal Gear Solid 2 분석](https://www.wurb.com/stack/?p=154)이다.
Titanfall 2 의 임무 이야기는 출처를 찾지 못했다. [개발진이 쓴 소개 글](https://news.xbox.com/en-us/2016/09/29/building-single-player-titanfall-2/)에는 BT 와 함께 싸우는 이야기만 있다.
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
   4막부터는 윤곽이 끊겨 보이고, 5막에서는 라이벌이 어둠 속에 가짜 윤곽을 그린다. 배우고, 기대고, 잃고, 속는 순서가 된다.
   (2026-12-24 사용자가 좋다고 했다. 변전소 셋째 방은 만들었고, 규칙은 5절에 있다)
2. **등 뒤의 눈.** 늘 떠 있는 화살표를 없애고, 화면 밖의 적이 쏘려는 순간에만 그 방향을 요원 곁에 짧게 켜고 말로 알린다. (사용자 결정을 기다린다)
3. **지켜본 티.** 방금 한 일에 맞는 말을 고른다. 전파 방해 장치를 부수면 시야가 돌아오면서 둘레의 적이 한꺼번에 드러난다. (사용자 결정을 기다린다)
4. **배운 것을 써먹기.** 3막의 방 하나에서는 VEIL 이 스스로 불을 끈다. 변전소에서 차단기를 내려 본 요원이라면 그때 배웠다고 말하고 끈다.
   첫 현장에 나온 AI 가 요원에게서 배우고 있다는 것을 말이 아니라 하는 일로 보여 준다. BioShock Infinite 의 엘리자베스는 늘 돕지 않고
   [결정적인 때에 나서며](https://news.softpedia.com/news/BioShock-Infinite-s-Elizabeth-Was-a-Challenge-to-Create-Says-Ken-Levine-340869.shtml),
   나설 때는 [이름을 부르거나 몸짓을 크게 해서](https://news.softpedia.com/news/BioShock-Infinite-Used-Theater-Techniques-to-Make-Elizabeth-Believable-Says-Programmer-433140.shtml)
   눈길을 끈다. 우리도 불을 끄기 전에 VEIL 이 먼저 말하고, 얼굴이 배전반 쪽을 본다. (사용자 결정을 기다린다)

새 단추는 만들지 않는다. 앞의 셋은 화면에 늘 떠 있는 것을 줄이는 쪽이다.

**재는 법.** 같은 방을 VEIL 을 켜고 끈 채로 돌려 맞은 횟수를 견준다. 차이가 없으면 아직 장식이다. 말의 양은 `tools/fun_probe.py run` 의 `said`(말의 수)와
`hush`(가장 긴 침묵) 칸으로 본다.

## 4. 이미 한 것 (2026-12-24)

- 마름모를 없애고 적의 몸을 따라 윤곽을 긋는다. 공격이 임박하면 주황으로 바뀌고 조준틀이 조여든다(`ActorRig.veil_line`, `VeilSight._look`).
- 말로 알리는 기능을 되살리고, 등 뒤와 위아래, 화면 밖에서 겨누는 적에게만 쓰게 했다(`VeilSight._unseen_side`).
- 불이 꺼지는 방을 만들었다(5절).
- 눈알이던 모습을 천을 두른 얼굴로 바꿨다(6절).

물린 적이 있는 것은 다시 꺼내지 않는다. 흔들리는 자막, 라이벌이 말할 때의 번쩍임, 잦은 소개 대사, 너무 이른 방향 콜, 넓힌 정찰 반경이다.

## 5. 불이 꺼지는 방

게임 전체를 어둡게 하지 않는다. VEIL 이 그어 주는 선은 밝은 방과 견줄 때 쓸모가 느껴지고, 늘 어두우면 눈이 지치고 폰에서는 보이지 않는다.
대신 불이 꺼지는 방을 이야기의 마디마다 둔다. 빛과 어둠은 둘로 딱 가른다. 얼마나 어두운지를 재게 하면 화면만 보고는 숨었는지 알 수 없다.
마크 오브 더 닌자가 [같은 까닭으로 둘로 갈랐고](https://gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules),
스플린터 셀을 만든 사람도 [어디나 어슴푸레하면 숨을 곳을 읽기 어렵다](https://pcgamer.com/games/sim/the-director-of-the-best-splinter-cell-game-reckons-that-modern-lighting-engines-are-making-stealth-games-so-much-harder-to-read)고 했다.

규칙과 숫자는 `scripts/LightsOut.gd` 한 곳에 있다. 적의 눈과 VEIL 의 표시와 셰이더가 같은 값을 본다.

| 무엇 | 값 | 까닭 |
|---|---|---|
| 적이 앞을 보는 거리 | 240px, 부채꼴 | 불이 켜져 있을 때(560px)의 절반이 안 된다. 요원의 탄(495px)이 먼저 닿는다 |
| 붙으면 들키는 거리 | 62px | 몸이 스치면 어느 쪽에 있든 안다 |
| 총구의 불빛에 드러나는 시간 | 1초 | 연달아 쏘면 계속 드러나 있고, 한 발 쏘고 옮기면 다시 숨는다 |
| 싸우던 적이 놓치는 조건 | 300px 밖에서 1.6초 | 놓치면 머리 위에 물음표가 뜬다. 다시 숨었다는 것을 알 수 있어야 쏘고 옮기는 놀이가 된다 |
| 숨은 요원의 밝기 | 0.42배 | 요원의 몸이 곧 숨었는지를 알려 준다. 드러나면 제 밝기로 돌아온다 |

- 장면의 차례는 `scripts/stage/StageDark.gd` 에 있다. 0초에 전기가 끊기고, 0.9초에 VEIL 이 요원의 자리에서부터 방을 훑으며 줄을 긋고, 1.7초에 말한다.
- 불은 한 번 꺼지고 다시 켜지지 않는다. 깜빡이지 않는다(광과민).
- 출구의 등, 문의 등, 레버의 등, 적의 몸에 달린 등은 배터리로 켜져 있다. 멀리서 보이는 출구의 빛이 갈 곳을 알려 준다.
- 다른 방에서 쓰려면 맵 자료에 `"lights": "lever"` 를 적고 관문을 레버로 둔다. 레버가 문에서 멀면 `mid_gate.wire` 에 전선의 길을 적는다.
- 지키는 검사는 `qa.py --only rule` 의 `lights_out` 이다.

## 6. VEIL 의 모습

사용자의 말(2026-12-24): "veil 눈깔 이미지가 좀 비호감인 것 같아. 눈깔 둥둥 떠다니는 것도 그렇고. 좀 더 호감형 이미지로 만들어줄 수 있어?"
혼자 떠 있는 눈동자는 감시하는 쪽의 그림이라, 곁에서 봐 주는 VEIL 보다 라이벌에게 어울린다. 라이벌은 지금처럼 살아 있는 눈으로 남긴다.

VEIL 은 베일이다. 몸이 없으니 두른 천만이 모습을 알려 준다. 두건 모양의 천 속은 어둡고 두 눈만 빛난다. 천의 올은 광섬유이고 끝에서 빛이 새어 나온다.

- 눈은 둘이고 세로로 긴 둥근 꼴이다. 얼굴의 눈이 크고 단순할수록 다가가기 쉽게 느낀다는 [로봇 눈 연구](https://www.ri.cmu.edu/publications/the-effects-of-eye-design-on-the-perception-of-social-robots)와
  [로봇 얼굴 157개를 견준 조사](https://spectrum.ieee.org/what-people-see-in-157-robot-faces)를 따랐다. 입과 코는 없다. 어두운 얼굴에 눈만 빛나는 인물이
  호감을 얻은 본보기로 [파이널 판타지 9의 비비](https://en.wikipedia.org/wiki/Vivi_Ornitier)를 보았다.
- 눈이 먼저 움직이고 고개가 뒤따른다. 깜빡임은 짧고 때가 고르지 않다([로봇을 사람처럼 보이게 하는 법](https://makezine.com/article/technology/robotics/10-ways-to-make-your-robot-more-humanlike/)).
- 떠다니지 않는다. 어깨까지 있는 상반신이 정해진 칸에 앉아 있다.
- 표정은 다섯이다. 평소, 적을 짚을 때, 위험할 때, 웃을 때(방을 깼을 때와 문이 열렸을 때), 걱정할 때(요원이 다쳤을 때와 체력이 하나 남았을 때).
- 전파 방해에서는 눈이 헤매고, 시야가 무너진 뒤에는 천의 올이 하나씩 꺼지고 한쪽 눈이 흐려진다.
- 그리는 곳은 `scripts/ui/VeilFace.gd` 하나다. 화면 귀퉁이, 튜토리얼, 타이틀의 O 두 개가 같은 눈을 쓴다. 표정과 크기를 한 장에 찍어 보려면 `tools/veil_sheet.tscn` 을 돌린다.
