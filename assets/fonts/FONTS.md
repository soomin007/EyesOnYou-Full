# 번들 폰트 고지

| 파일 | 글꼴 | 저작권 | 라이선스 |
|---|---|---|---|
| Pretendard-Regular.otf | Pretendard | Copyright (c) 2021 Kil Hyung-jin | SIL Open Font License 1.1 (OFL.txt) |
| D2Coding.ttf | D2Coding 1.3.2 | Copyright (c) 2015 NAVER Corporation | SIL Open Font License 1.1 (OFL.txt) |
| NeoDunggeunmo.ttf | 네오둥근모 1.601 | Copyright (c) 2017-2021 Eunbin Jeong (Dalgona.) | SIL Open Font License 1.1 (OFL.txt) |
| say_dots.ttf | 모나12(Mona12) 굵은 글씨를 추려 이름을 "EoY Say"로 바꾼 것 | Copyright (c) 2025, Monad ABXY | SIL Open Font License 1.1 (OFL.txt) |
| han_ja.ttf | Droid Sans Japanese 1.20 | Digitized data copyright Google Corporation (c) 2009 | Apache License 2.0 (APACHE-2.0.txt) |
| han_zh.ttf | Droid Sans Fallback 2.31 | Digitized data copyright Google Corporation (c) 2006 | Apache License 2.0 (APACHE-2.0.txt) |

메뉴와 설정, 숫자와 도움말은 Pretendard 이고, 누군가 하는 말과 시설의 안내판은 점 글씨다. VEIL 은 say_dots.ttf 로, 옛 VEIL 과 시설은 네오둥근모로 말한다.
어느 화면이 어느 글씨를 쓰는지는 `docs/design/ui_text.md` 의 "글씨"에 있다.

네오둥근모는 콘솔과 뷰어 양식에서 점이 딱 떨어지는 크기로만 쓰므로 안티앨리어싱, 힌팅, 서브픽셀을 끄고 임포트한다.
말에 쓸 때는 창의 크기에 따라 점이 반씩 걸치므로 `scripts/state/Loc.gd` 가 가장자리를 다듬는 것을 따로 만들어 쓴다.

say_dots.ttf 는 [모나12](https://github.com/MonadABXY/mona-font) 의 `web/Mona12-Bold.woff2` 를 고친 것이다. 한글 2,350자와 게임의 아홉 언어에 나오는 글자만 남겼다.
쌍지읒은 원본이 윗줄을 하나로 이어 그려서 '위쪽'이 '위족'으로 읽혔다. 그래서 쌍지읒으로 시작하는 글자의 윗줄을 두 개로 나눴다.
허가서가 고친 글꼴에 "Mona"라는 이름을 쓰지 못하게 하므로 이름을 바꿨다. `python tools/say_font.py <Mona12-Bold.woff2>` 로 다시 만들고, 빠진 글자는 `--check` 로 본다.

han_ja.ttf 와 han_zh.ttf 는 원본을 고친 것이다. 번역문에 나오는 글자만 남기고 나머지를 덜어 냈다.
번역이 바뀌면 `python tools/i18n.py fonts <일본어.ttf> <중국어.ttf>` 로 다시 만든다.
