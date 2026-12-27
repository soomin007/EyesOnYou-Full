# itch.io 에 올릴 때 쓰는 자료

페이지를 만들고 공개하는 일은 직접 해야 한다. 여기에는 칸마다 넣을 말과 그림, 올리는 순서를 적어 둔다.
게임이 바뀌면 이 문서의 숫자(스테이지, 방, 결말, 언어)부터 고친다.

## 올리는 순서

이 일은 제작자가 지금 버전을 처음부터 끝까지 해 보고 고칠 것을 고친 다음에 시작한다. ZIP 과 소개 사진도 그때 만든다.
먼저 만들어 두면 하나를 고칠 때마다 다시 만들어야 한다.

1. 프로젝트 폴더에서 아래를 차례로 돌려 올릴 파일을 만든다. `build/web` 에 웹 빌드가 생기고, ZIP 은 `build/eyes-on-you-web.zip` 이다.
   ```powershell
   python tools/web_check.py build build/web --sound
   ```
   ```powershell
   python tools/web_files.py build/web --zip build/eyes-on-you-web.zip
   ```
2. itch.io 에서 Create new project 를 누르고 Kind of project 를 **HTML** 로 고른다.
3. ZIP 을 올리고 "This file will be played in the browser" 를 켠다.
4. Embed options 는 **Embed in page, 1280 x 720** 으로 하고 **Mobile friendly** 와 **Fullscreen button** 을 켠다.
   Click to play 는 켜진 채로 둔다. 그래야 브라우저가 소리를 막지 않는다. 여러 스레드용 옵션(SharedArrayBuffer)은 필요 없다.
5. 아래 표대로 칸을 채우고 그림을 넣는다.
6. Draft 로 저장해 PC 와 폰에서 한 번씩 열어 본다. 소리가 나는지, 새로고침한 뒤 이어하기가 남는지 본다.
7. 괜찮으면 Public 으로 바꾼다.

ZIP 규정은 압축을 풀었을 때 500MB 이하, 파일 1,000개 이하, 파일 하나에 200MB 이하이고 index.html 이 맨 위에 있어야 한다.
지금 빌드는 모두 안에 들어온다.

## 칸마다 넣을 값

| 칸 | 값 |
|---|---|
| Title | Eyes on You |
| Short description | Shoot out the cables and the rookie AI on your radio takes over the facility's machines. How many should it keep? |
| Classification | Games |
| Release status | In development 또는 Released (직접 정한다) |
| Pricing | No payments 또는 Donate (직접 정한다. 브라우저 게임은 유료로 팔 수 없다) |
| Genre | Action |
| Tags | 2d, side-scroller, action-platformer, sci-fi, robots, multiple-endings, story-rich, singleplayer, godot |
| Average session | 직접 플레이해 재 본 시간으로 고른다 |
| Languages | English, Korean, Japanese, Chinese (Simplified), Spanish (Latin America), Portuguese (Brazil), French, German, Russian |
| Inputs | Keyboard, Mouse, Gamepad (any), Touchscreen |
| Accessibility | Configurable controls, Subtitles |
| AI Disclosure | 아래 설명을 읽고 직접 정한다 |

**AI 사용 표시.** 이 게임의 음악은 Suno 로 만들었다. 효과음은 대부분 코드로 합성했고 일부는 ElevenLabs 로 만들었다. 코드와 그림, 문장의 초안, 번역에는 Claude 를 썼다.
itch.io 는 생성형 AI 로 만든 것이 들어 있으면 편집 화면의 AI Disclosure 에서 표시해 달라고 한다. 게임 에셋과 사운드트랙은
표시하지 않으면 목록에서 빠질 수 있다고 못 박았고, 게임은 부탁하는 정도로 적혀 있다. 사실대로 표시하는 쪽을 권한다.
표시한 프로젝트는 AI Assisted 목록에도 함께 나온다. 게임의 크레딧에는 이미 세 도구가 모두 적혀 있어서, 표시하지 않으면 서로 어긋난다.

## 짧은 소개 후보

목록에서 제목 밑에 뜨는 한 줄이다. 첫 번째를 골랐다. 무엇을 하는지, 무엇이 다른지, 분위기가 어떤지가 한 줄에 다 들어간다.

1. Shoot out the cables and the rookie AI on your radio takes over the facility's machines. How many should it keep?
2. Break into a robot-guarded facility with a first-day AI in your ear. Listening to it is optional.
3. Cut a turret's cable and it changes sides. Your AI has been waiting for you to ask.
4. A side-scrolling break-in where the voice on your radio is learning the job too.
5. Shoot, dash and double-jump through a facility while a rookie AI turns its own machines on it.
6. The AI on your radio recommends a route before every stage. You don't have to take it.
7. Fifteen stages, one voice on the radio. How much you leave in its hands decides how the job ends.

## 본문 (English)

> **You're breaking into a facility guarded by robots. The voice on your radio is VEIL, a tactical AI on its first day in the field.**
>
> The turrets, steam vents and freight trains in here run on cables, and whatever is at the far end doesn't want you around. Put three shots into a junction box and the cable snaps. VEIL grabs the loose end, and the turret that had you pinned swings around and starts on the guards.
>
> Twice on the way in, you decide what happens to those machines. Leave them with VEIL and they wake up to help you further down. Cut VEIL's cable too, and they're dead metal for everybody, you included. What you left in its hands, and what you do with the thing you came for, picks one of nine endings.
>
> VEIL also draws a line around every guard it can find and recommends a route before every stage. It's usually right. When it isn't, it says so. Partway in, the map starts showing recommendations that VEIL didn't make.
>
> ### Fighting
>
> Guards shoot what they see and come looking when they hear a gun. They're much worse at noticing what's right behind them.
>
> Getting close pays off. A guard you take down at short range drops a shard, and four shards give you back a heart. Pick the same guard off from across the room and you stay safe, but you get no shard. Dash through an attack at the last moment and you earn one too.
>
> Each time you level up you pick one of three cards: a triple shot, a glide, a barrier that eats one hit, a second chance when you go down.
>
> ### In the dark
>
> Most of the facility is lit, and you can run and gun your way through it. Seven rooms aren't. In those the guards can hardly see past their own flashlights, and you find your way by the lines VEIL draws along the floors and around the guards. VEIL lines up your shots, too. Come up right behind a guard and one shot drops it without a sound. From the front its vest stops the first few rounds, and the noise brings the others.
>
> Each of the seven works differently. Shafts of light cut across the old storm drain, and since you can't shoot them out, you dash through. The substation stays lit until you pull the breaker yourself. In the control corridor somebody has been taking VEIL's outlines off the guards and standing them up where there's nobody.
>
> On the map, a dark route always has a lit one next to it.
>
> ### Getting through
>
> Before each stage you choose between two or three places. There are 36, and most of them are built around one problem: cover that breaks while you hide behind it, a tunnel caving in behind the train you just stole, a corridor swept by a scanner you can turn on the guards, a lift shaft full of them. One playthrough shows you less than half.
>
> ### In the game
>
> - 15 stages across five acts, two boss fights, nine endings
> - Story Mode: five stages and unlimited health
> - Keyboard and mouse, gamepad, or touch on a phone held sideways
> - Remappable keys, captions for important sounds, and switches for screen shake and flashes
> - Runs in the browser. Your progress is saved in that browser, so use the same one next time
>
> ### Controls
>
> | | Keyboard | Gamepad |
> |---|---|---|
> | Move | A / D or arrow keys | Left stick |
> | Jump, double jump | Space, Z or Up | A |
> | Drop down | S | Down |
> | Shoot | J or X | X |
> | Dash | K, C or Shift | B |
> | Special skill | L or V | Y |
> | Pause | Esc | Start |
>
> ### Languages
>
> The game was written in Korean. The other eight languages were translated with AI and haven't been checked by native speakers. If a line reads wrong, leave a comment with the language and what it should say.
>
> ### Made with
>
> Godot 4.8. Music generated with Suno. Most of the sound effects are synthesized in code, and the rest come from ElevenLabs. Code, art, writing and translations made with help from Claude.

## 본문 (한국어)

영어 본문 아래에 이어 붙인다. itch.io 는 영어로 읽는 사람이 많아 영어를 먼저 둔다.

> **로봇이 지키는 시설에 침투합니다. 무전기 너머에는 오늘이 첫 현장인 전술 AI, VEIL이 있습니다.**
>
> 시설의 포탑과 증기 배관과 화물 열차는 케이블로 움직입니다. 케이블 저편에는 요원을 반기지 않는 무언가가 있습니다. 접속함을 세 번 쏘면 케이블이 끊기고, 그 끝을 VEIL이 붙잡습니다. 방금까지 요원을 쏘던 포탑이 돌아서서 경비들을 쏘기 시작합니다.
>
> 시설로 들어가는 동안 두 번, 빼앗은 장치를 어떻게 할지 정합니다. VEIL에게 맡겨 두면 더 깊은 곳에서 요원을 도우러 깨어납니다. VEIL의 케이블까지 끊어 버리면 요원도 VEIL도 쓰지 못합니다. 무엇을 맡겼는지, 그리고 찾아낸 물건을 어떻게 하기로 했는지에 따라 아홉 가지 결말 가운데 하나를 보게 됩니다.
>
> VEIL은 찾아낸 경비마다 몸을 따라 윤곽을 그려 주고, 스테이지마다 갈 길을 하나씩 추천합니다. 대개는 맞습니다. 틀리면 틀렸다고 말합니다. 시설 깊은 곳에 들어서면, VEIL이 올리지 않은 추천이 지도에 뜨기 시작합니다.
>
> **전투**
>
> 경비는 눈에 보이면 쏘고, 총소리가 들리면 찾아옵니다. 등 뒤는 잘 못 봅니다. 가까이에서 쓰러뜨리면 회복 조각이 나오고, 네 개를 모으면 체력 한 칸이 찹니다. 멀리서 쏘면 안전하지만 조각은 없습니다. 공격이 닿기 직전에 대시해도 조각을 하나 얻습니다. 레벨이 오를 때마다 카드 세 장 가운데 하나를 골라 스킬을 키웁니다.
>
> **불 꺼진 방**
>
> 시설은 대부분 불이 켜져 있어서 달리고 쏘며 밀고 나갈 수 있습니다. 그런데 일곱 방에는 불이 꺼져 있습니다. 거기서는 경비가 바로 앞밖에 못 보고, 요원은 VEIL이 그려 주는 바닥과 윤곽을 보며 움직입니다. 총구도 VEIL이 경비에게 맞춰 줍니다. 경비의 등 뒤에 바짝 붙어서 쏘면 소리 없이 한 발에 쓰러뜨릴 수 있습니다. 앞에서는 방탄조끼가 몇 발을 막아 내고, 그 사이에 총소리를 들은 다른 경비들이 찾아옵니다.
>
> 방마다 할 일이 다릅니다. 옛 배수로에 드는 빛은 총으로 끌 수 없어서 대시로 가로질러야 하고, 변전소는 요원이 차단기를 내리기 전까지 환합니다. 통제실 복도에서는 누군가 VEIL이 그린 윤곽을 떼어다 아무도 없는 자리에 세워 둡니다.
>
> 지도에서 불 꺼진 길 옆에는 늘 밝은 길이 있으니, 내키지 않으면 돌아가도 됩니다.
>
> **길**
>
> 스테이지마다 두세 곳 가운데 하나를 고릅니다. 맵은 모두 36곳이고, 저마다 다른 문제를 냅니다. 숨어 있는 동안 부서지는 엄폐물이 있고, 열차를 빼앗아 타야 빠져나갈 수 있는 무너지는 갱도가 있고, 스캔 빔이 훑고 지나가는 복도와 경비가 가득한 화물 승강기가 있습니다. 한 번 끝내서는 절반도 다 못 봅니다.
>
> **구성**
>
> - 다섯 막 15스테이지, 보스전 둘, 결말 아홉 가지
> - 스토리 모드: 다섯 스테이지, 체력 무제한
> - 키보드와 마우스, 게임패드, 가로로 든 폰의 터치
> - 키 설정, 중요한 소리의 자막, 흔들림과 번쩍임 끄기
> - 설치 없이 브라우저에서 바로 됩니다. 진행 상황은 그 브라우저에 저장됩니다

## 그림

| 자리 | 파일 | 크기 |
|---|---|---|
| Cover image | `docs/release/itch/cover.png` | 630 x 500 |
| Screenshots | `docs/release/itch/shot_1.png` ~ `shot_8.png` | 1280 x 720 |
| 본문 맨 위 영상 | `docs/release/itch/play.gif` | 480 x 270, 4.3초 |

사진은 차례대로 서버 복도에서 VEIL 이 전기 장치를 빼앗아 경비를 쓰러뜨리는 장면, 최종 보스의 팔을 열차로 들이받는 장면, 붕괴 갱도에서 떨어지는 열차를 두고 구덩이를 뛰어넘는 장면, 불 꺼진 옛 배수로에서 경비의 등 뒤로 다가가 조용히 쓰러뜨리는 장면, 함정 통로에서 접속함을 부수는 사이 자폭병이 터지기 직전인 장면, VEIL 이 증기로 SENTINEL 을 떨어뜨리는 장면, 열차가 들어온 길 고르기 화면, 지하 승강장의 열차 위에서 낯선 목소리를 듣는 장면이다. 모두 영어판이고 디버그 표시를 감추고 찍었다.
맨 앞의 사진이 가장 먼저 보이므로, 이 게임에만 있는 장면을 둔다. 요원이 접속함을 부수고 VEIL 이 그 장치를 이어받는 장면이다. 어두운 방은 일곱 곳뿐이라 사진도 한 장만 넣는다.
영상은 서버 복도에서 장치를 빼앗는 장면, 붕괴 갱도의 도약, 최종 보스를 들이받는 열차로 이어진다.
2026-12-27 밤에 대사를 점 글씨로 바꾼 다음 다시 찍었다. 표지는 2026-12-24에 VEIL 의 새 얼굴로 그린 것이다(`tools/CoverShot.gd`).
그림 한 장이 3MB를 넘으면 올라가지 않는다는 글이 있어 영상은 2.7MB로 줄여 두었다.
게임 화면이 바뀌면 아래처럼 다시 찍는다. 영상은 찍은 장면들을 ffmpeg 로 이어 만든다. 어두운 방은 ffmpeg 가 고르는 색에 빨강과 초록이 거의 들지 않으므로,
채도가 높은 점을 여러 번 세어 고른 색 143가지를 `paletteuse` 에 준다.

```powershell
$env:EOY_LANG='en'; python tools/fun_probe.py film shot.jpg --only route_server_hall:1 --style fighter --clean --at 156,260,4
```

붕괴 갱도는 앞선 막에서 장치를 맡긴 판으로 찍어야 열차가 마주 온다. 이때는 `HELD=1` 을 함께 준다.
최종 보스전은 `tools/final_play.py` 로 찍는다. 팔을 들이받는 장면은 첫째 단계의 1500번째 프레임부터 나온다.

```powershell
$env:EOY_LANG='en'; $env:UI_CLEAN='1'; python tools/final_play.py pics shots reads --room 0 --film 1500,1620,4 --sheet shot.jpg
```

어두운 방은 `tools/night_play.py` 로 찍는다. 방마다 적어 둔 길의 이름은 그 파일의 `ROOMS` 에 있다.

```powershell
$env:EOY_LANG='en'; python tools/night_play.py pics shots roof --room sewers --film 40,600,4 --sheet shot.jpg
```

길 고르기 화면은 `tools/map_shots.py` 로, SENTINEL 이 떨어지는 장면은 `tools/sentinel_film.tscn` 으로 찍는다.

```powershell
$env:EOY_LANG='en'; $env:UI_CLEAN='1'; python tools/map_shots.py run shots --scene ui --only routemap_arrive
```

```powershell
python tools/hidden_desktop.py --env FILM_OUT=shots --env FILM_JOB=steam --env FILM_TALK=1 --env EOY_LANG=en --env UI_CLEAN=1 -- --path . --audio-driver Dummy --windowed --resolution 1280x720 --fixed-fps 60 res://tools/sentinel_film.tscn
```

페이지 색은 게임 화면과 맞춘다. 배경 `#0b0e16`, 글 상자 `#11151f`, 글자 `#d6dde8`, 링크 `#5fd4e6`.

## 참고한 글

- [itch.io HTML5 문서](https://itch.io/docs/creators/html5), [itch.io 품질 지침](https://itch.io/docs/creators/quality-guidelines), [itch.io 페이지 꾸미기](https://itch.io/docs/creators/design)
- [What makes a good game page on itch.io](https://itch.io/t/4901815/what-makes-a-good-game-page-on-itchio): 첫 줄에서 무엇을 하는 게임인지 알려 준다.
- [My project short descriptions are too boring](https://itch.io/t/4976086/my-project-short-descriptions-too-boring): 짧은 소개는 따로 여러 벌을 써 보고 고른다.
- [How to write a kickass game description](https://www.moddb.com/tutorials/how-to-write-a-kickass-game-description), [Kenney: tips for game promotion](https://www.kenney.nl/learn/tips-for-game-promotion): 설정보다 하는 일을 먼저, 부풀린 말은 빼고, 그림은 게임이 가장 잘 보이는 장면으로.
