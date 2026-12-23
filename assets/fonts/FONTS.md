# 번들 폰트 고지

| 파일 | 글꼴 | 저작권 | 라이선스 |
|---|---|---|---|
| Pretendard-Regular.otf | Pretendard | Copyright (c) 2021 Kil Hyung-jin | SIL Open Font License 1.1 (OFL.txt) |
| D2Coding.ttf | D2Coding 1.3.2 | Copyright (c) 2015 NAVER Corporation | SIL Open Font License 1.1 (OFL.txt) |
| NeoDunggeunmo.ttf | 네오둥근모 1.601 | Copyright (c) 2017-2021 Eunbin Jeong (Dalgona.) | SIL Open Font License 1.1 (OFL.txt) |
| han_ja.ttf | Droid Sans Japanese 1.20 | Digitized data copyright Google Corporation (c) 2009 | Apache License 2.0 (APACHE-2.0.txt) |
| han_zh.ttf | Droid Sans Fallback 2.31 | Digitized data copyright Google Corporation (c) 2006 | Apache License 2.0 (APACHE-2.0.txt) |

네오둥근모는 콘솔과 뷰어 양식에만 쓰는 픽셀 글꼴이라 안티앨리어싱, 힌팅, 서브픽셀을 끄고 임포트한다.

han_ja.ttf 와 han_zh.ttf 는 원본을 고친 것이다. 번역문에 나오는 글자만 남기고 나머지를 덜어 냈다.
번역이 바뀌면 `python tools/i18n.py fonts <일본어.ttf> <중국어.ttf>` 로 다시 만든다.
