# 번역 지침

게임 안의 한국어 문장을 다른 언어로 옮길 때 지키는 것들을 모았다. 번역은 `locale/<말>.po` 에 있고,
한국어 원문이 그대로 열쇠다. 대사의 뜻과 자리는 `docs/dialogue/` 의 대본집에서 확인한다.

## 옮기는 순서

1. `python tools/i18n.py todo <말> <파일.json>` 으로 아직 옮기지 않은 문장을 뽑는다. 문장마다 나오는 자리와 설명이 붙는다.
2. JSON 의 각 줄에 `tr` 을 채운다.
3. `python tools/i18n.py check <말> <파일.json>` 으로 자리표시, 꼬리표, 줄 수를 견준 다음 `fill <말> <파일.json>` 으로 넣는다.
   게임은 `.po` 가 아니라 그것들을 묶은 `locale/book.bin` 을 읽는다. `fill` 이 묶음까지 새로 만들지만, `.po` 를 손으로 고쳤으면 `python tools/i18n.py pack` 을 돌린다.
4. 일본어와 중국어는 `python tools/i18n.py fonts <일본어 글꼴> <중국어 글꼴>` 로 번역문에 나오는 글자만 글꼴에 담는다.
5. `EOY_LANG=<말> LOC_LEAK=1 python tools/map_shots.py run <폴더> --scene ui` 로 화면을 찍어 넘치는 자리와 한국어가 남은 자리를 본다.

## 그대로 두는 말

VEIL, ARCTURUS, SENTINEL, SILO-7, PALIMPSEST, Eyes on You, STAGE, SCORE, XP, LV, T1~T3 은 옮기지 않는다.
키 이름(W, SPACE, ESC, D-Pad)도 그대로 둔다.

## 꼴을 지켜야 하는 것

- `%d`, `%s`, `%%` 는 수와 순서가 원문과 같아야 한다.
- `[b]`, `[[ ]]`, `[SUB]` 같은 꼬리표는 그대로 둔다. `[[ ]]` 는 강조할 낱말을 감싼다.
- 조작 안내는 `키 : 하는 일   키 : 하는 일` 꼴이다. 쌍점 앞뒤에 빈칸 하나, 항목 사이에 빈칸 셋을 지킨다.
- `|` 로 나뉜 낱말 묶음은 도감 설명에서 굵게 칠할 낱말이다. 번역한 설명 안에 똑같은 꼴로 나와야 한다.
- 원문의 줄바꿈(`\n`)은 뜻이 나뉘는 자리다. 말의 순서가 달라지면 옮겨도 되지만 줄 수는 지킨다.
- 긴 줄표(U+2014)는 쓰지 않는다. 쉼표나 마침표로 끊는다.

## 길이

메뉴, 단추, 이름표는 짧을수록 좋다. 화면이 넘치면 글자를 줄이지만, 작은 글자는 읽기 어렵다.
전투 중에 뜨는 자막은 두 줄(알파벳으로 110자쯤)을 넘기지 않는다. 뜻이 같은 짧은 말이 있으면 그쪽을 고른다.

## 말투

| 화자 | 어떤 말인가 | 옮길 때 |
|---|---|---|
| VEIL | 요원의 귀에 있는 전술 AI. 짧게 보고한다. 요원을 이름 대신 요원이라고 부른다 | 군 무전의 간결함. 높임을 가리는 언어에서는 높여 부른다(usted, vous, Sie, Вы, です・ます). 연애하는 말투, 다정한 별명, 과장은 쓰지 않는다 |
| VEIL(가까워진 뒤) | 같은 목소리인데 어깨에 힘이 빠졌다 | 부름말은 바꾸지 않고 문장만 풀어 준다. 구어의 줄임꼴을 써도 된다 |
| VEIL-1, VEIL-2 | 폐기된 옛 빌드. 사람처럼 머뭇거린다 | 말끝이 흐려지는 자리를 살린다 |
| 라이벌 | 시설 쪽의 또 다른 VEIL. 정중한데 어긋나 있다 | 끝까지 예의 바르게. 위협을 부드럽게 말한다 |
| SENTINEL | 방어 설비. 사람이 아니다 | 주어 없는 통보문 |
| ARCTURUS 문서 | 회사의 내부 기록 | 메마른 공문체. 농담처럼 읽히면 안 된다 |
| 화면의 안내 | 메뉴, 설정, 요령, 스킬과 도감의 설명, 소리 자막. VEIL 이 하는 말이 아니다 | 그 언어의 게임들이 흔히 쓰는 짧은 말. 자리마다의 말투와 한 가지 것을 부르는 이름은 [`../design/ui_text.md`](../design/ui_text.md) 를 따른다 |

원문을 낱말대로 따라가지 않는다. 그 언어로 만든 게임에서 그 자리에 있을 법한 말인지를 먼저 묻는다.
한국어의 주어 생략은 그대로 두면 누가 하는 일인지 사라지므로, 필요한 곳에서는 주어를 살린다.

## 언어마다 정해 둔 것

부르는 말을 고르는 언어에서는 한 언어 안에서 섞지 않는다. 메뉴와 단추처럼 명령이 필요한 자리는 부르는 말이 드러나지 않게
이름씨나 으뜸꼴로 쓴다(독일어 `Leertaste drücken`, 스페인어 `Mantener para salir`). 그래야 VEIL 의 높임말과 부딪히지 않는다.
요원과 VEIL 의 성별이 드러나는 꼴은 피한다. 과거형이나 형용사에 성이 붙는 언어에서는 문장을 바꾼다.
관사나 대명사 때문에 VEIL 의 성을 꼭 골라야 하면 여성형 하나로 맞춘다(프랑스어 elle, 스페인어 la otra, 포르투갈어 a VEIL, 러시아어 версия). 독일어는 das VEIL, 영어는 it 이다.

| 말 | 부르는 말 | 문장부호와 꼴 | 조심할 것 |
|---|---|---|---|
| en | you, Agent | 따옴표는 "곧은 것", 줄임표는 ... | VEIL 은 이름으로, 라이벌은 it 이나 that signal. 줄임꼴(you're, it's)은 cold 에서도 쓰되 덜 쓴다 |
| ja | エージェント. あなた는 쓰지 않는다 | 、。！？「」…… 는 전각, 숫자와 영문은 반각. 낱말 사이를 띄우지 않는다 | VEIL cold 는 です・ます 보고체, warm 은 ですね・ましょう. 안내문은 "~してください" 를 줄줄이 쓰지 말고 체언으로 끊는다. 자막 한 줄은 25자 안쪽 |
| zh_CN | 您, 特工 | ，。！？：“”（）…… 는 전각. 숫자와 영문은 반각 | "进行", "的" 를 겹쳐 쓰는 번역투를 피한다. 느낌표는 원문에 있을 때만. 자막 한 줄은 24자 안쪽 |
| es | usted, agente | ¿ ¡ 를 빠뜨리지 않는다. 제목은 첫 글자만 대문자 | 스페인과 중남미에서 다 통하는 말을 고른다. listo/lista 같은 성이 붙는 형용사 대신 "Todo listo" 처럼 돌린다 |
| pt_BR | você, agente | 제목은 첫 글자만 대문자 | 포르투갈식 표현(telemóvel, ecrã)을 쓰지 않는다. VEIL 이 obrigado/obrigada 라고 말하지 않게 "Agradeço" 로 돌린다 |
| fr | vous, Agent | ; ! ? 앞에는 좁은 붙임 빈칸(U+202F), : 앞과 « » 안쪽에는 붙임 빈칸(U+00A0). 조작 안내의 `키 : 하는 일` 은 원문의 빈칸을 그대로 둔다 | prêt(e) 처럼 성이 갈리는 말을 피한다. 대문자에도 악센트를 붙인다(É, À) |
| de | Sie, Agent | 따옴표는 „ “ | 이어 붙인 긴 낱말은 단추를 넘친다. 짧은 다른 말을 찾거나 줄표로 나눈다. 단추는 으뜸꼴 |
| ru | вы(소문자), агент | 따옴표는 « ». ё 는 뜻이 갈릴 때만 | "A 는 B 다" 를 긴 줄표로 잇는 꼴은 쓰지 못하므로 동사가 있는 문장으로 쓴다. VEIL 의 과거형(заметил/заметила)은 성이 드러나니 "есть сигнал", "вижу" 처럼 현재나 이름씨로 돌린다. 메뉴에서 칸을 옮기는 것은 Навигация 이다 |

참고한 자료: [독일어에서 du 와 Sie](https://inlingogames.com/blog/8-important-factors-when-localizing-games-into-german/),
[프랑스어의 붙임 빈칸](https://gamedeveloper.com/production/that-magic-character-only-french-translators-use),
[일본어 자막 규격](https://backlothelp.netflix.com/hc/en-us/articles/215767517),
[중국어 문장부호](https://localize.proton.me/t/guidance-for-chinese-simplified/3424),
[러시아어에서 성을 드러내지 않는 법](https://www.w3.org/2018/12/games-workshop/slides/22-gender-inclusiveness-in-localization.pdf),
[스페인어의 두 갈래](https://www.keywordsstudios.com/en/about-us/news-events/news/localization-guide-choosing-between-eu-and-latam-spanish-for-your-video-game/).

## 함께 쓰는 낱말

번역하는 사람이 달라도 같은 것을 같은 말로 부르기 위한 표다. 더 나은 말이 있으면 표와 번역 파일을 함께 고친다.
낱말은 뜻이 맞는지보다 그 언어의 플레이어가 게임에서 쓰는 말인지를 보고 고른다. 2026년 말까지 조준선이 "aim line", "Ziellinie", "照準線"이었고,
가시가 일본어로 바늘(針)이었고, 증기가 나오는 구멍이 스페인어와 포르투갈어로 "출구"(salida, saída)였다. 셋 다 낱말마다 옮겨서 생긴 일이다.
대명사가 무엇을 가리키는지도 본다. "먼저 부숴 주세요"의 그것이 방해 장치인지 배전함인지 여섯 언어에서 알 수 없었다.

| 한국어 | en | ja | zh_CN | es | pt_BR | fr | de | ru |
|---|---|---|---|---|---|---|---|---|
| 게임 시작 | Start Game | ゲームを始める | 开始游戏 | Iniciar partida | Iniciar jogo | Commencer | Spiel starten | Начать игру |
| 이어하기 | Continue | つづきから | 继续游戏 | Continuar | Continuar | Continuer | Fortsetzen | Продолжить |
| 설정 | Settings | 設定 | 设置 | Ajustes | Configurações | Paramètres | Einstellungen | Настройки |
| 돌아가기 | Back | 戻る | 返回 | Volver | Voltar | Retour | Zurück | Назад |
| 게임 종료 | Quit Game | ゲームを終了 | 退出游戏 | Salir del juego | Sair do jogo | Quitter le jeu | Spiel beenden | Выйти из игры |
| 점프, 더블 점프 | Jump, Double Jump | ジャンプ, 二段ジャンプ | 跳跃, 二段跳 | Saltar, Doble salto | Pular, Pulo duplo | Sauter, Double saut | Springen, Doppelsprung | Прыжок, Двойной прыжок |
| 대시 | Dash | ダッシュ | 冲刺 | Impulso | Arrancada | Ruée | Sprint | Рывок |
| 사격 | Shoot | 射撃 | 射击 | Disparar | Atirar | Tirer | Schießen | Стрельба |
| 활강 | Glide | 滑空 | 滑翔 | Planeo | Planar | Planer | Gleiten | Парение |
| 방어막 | Barrier | バリア | 护盾 | Barrera | Barreira | Barrière | Barriere | Барьер |
| 체력 한 칸, 하트 | heart | ハート | 心 | corazón | coração | cœur | Herz | сердце |
| 회복 조각 | heal shard | 回復のかけら | 治疗碎片 | fragmento de vida | fragmento de vida | fragment de soin | Heilsplitter | осколок здоровья |
| 레벨 업 | Level Up | レベルアップ | 升级 | Subida de nivel | Novo nível | Niveau supérieur | Stufenaufstieg | Новый уровень |
| 스킬 트리 | Skill Tree | スキルツリー | 技能树 | Árbol de habilidades | Árvore de habilidades | Arbre de compétences | Fähigkeitenbaum | Дерево навыков |
| 신뢰 | Trust | 信頼 | 信任 | Confianza | Confiança | Confiance | Vertrauen | Доверие |
| 요원 | Agent | エージェント | 特工 | agente | agente | Agent | Agent | агент |
| 구역 | sector | 区画 | 区域 | sector | setor | secteur | Sektor | сектор |
| 표시 | marker | マーカー | 标记 | marca | marcador | marqueur | Markierung | метка |
| 경비 | guard | 警備兵 | 守卫 | guardia | guarda | garde | Wache | охранник |
| 정찰병 | patrol guard | 巡回兵 | 巡逻兵 | guardia de patrulla | guarda de patrulha | garde en patrouille | Patrouille | патрульный |
| 저격수 | sniper | 狙撃兵 | 狙击手 | francotirador | sniper | tireur d'élite | Scharfschütze | снайпер |
| 드론 | drone | ドローン | 无人机 | dron | drone | drone | Drohne | дрон |
| 방패병 | shield guard | 盾兵 | 盾卫 | guardia con escudo | guarda com escudo | garde au bouclier | Schildträger | щитоносец |
| 자폭병 | bomber | 自爆兵 | 自爆兵 | robot bomba | robô-bomba | robot-bombe | Sprengroboter | робот-камикадзе |
| 유탄병 | grenadier | 擲弾兵 | 掷弹兵 | granadero | granadeiro | grenadier | Grenadier | гренадер |
| 통신병 | radio guard | 通信兵 | 通信兵 | guardia con radio | guarda com rádio | opérateur radio | Funker | связист |
| 경비 로봇 | guard robot | 警備ロボット | 守卫机器人 | robot de guardia | robô de guarda | robot de garde | Wachroboter | робот-охранник |
| 대형 로봇 | heavy robot | 大型ロボット | 大型机器人 | robot pesado | robô pesado | robot lourd | schwerer Roboter | тяжелый робот |
| 조준선 | laser sight | レーザーサイト | 瞄准线 | mira láser | mira laser | visée laser | Ziellaser | лазерный прицел |
| 레이저 (건드리면 포탑이 쏘는 선) | laser | レーザー | 激光 | láser | laser | laser | Laser | лазер |
| 배전함 | junction box | 配電盤 | 配电箱 | caja | caixa | boîtier | Kasten | щиток |
| 포탑 | turret | タレット | 炮塔 | torreta | torreta | tourelle | Geschütz | турель |
| 서치라이트 | searchlight | サーチライト | 探照灯 | reflector | holofote | projecteur | Suchscheinwerfer | прожектор |
| 프레스 | hanging weight | 吊り荷 | 吊锤 | contrapeso | contrapeso | contrepoids | hängende Last | груз |
| 증기 구멍 | steam vent | 蒸気の噴き出し口 | 蒸汽喷口 | rejilla de vapor | grade de vapor | bouche de vapeur | Dampfdüse | паровая решетка |
| 가시 | spikes | トゲ | 尖刺 | pinchos | espinhos | pics | Stacheln | шипы |
| 유탄 | grenade | グレネード | 榴弹 | granada | granada | grenade | Granate | граната |
| 기관총 | machine gun | マシンガン | 机枪 | ametralladora | metralhadora | mitrailleuse | Maschinengewehr | пулемет |
| 저격총 | sniper rifle | 狙撃銃 | 狙击枪 | rifle de francotirador | rifle de precisão | fusil de précision | Scharfschützengewehr | снайперская винтовка |
| 발판 | platform | 足場 | 平台 | plataforma | plataforma | plateforme | Plattform | платформа |
| 코어 | core | コア | 核心 | reactor | núcleo | réacteur | Kern | ядро |
| 엔딩 | ending | エンディング | 结局 | final | final | fin | Ende | концовка |
| 방해 장치 | jammer | 妨害装置 | 干扰器 | inhibidor | bloqueador de sinal | brouilleur | Störsender | глушилка |
| 엄폐물 | cover | 遮蔽物 | 掩体 | cobertura | cobertura | abri | Deckung | укрытие |
| 핵심부 (막3의 이름, SENTINEL 이 지키는 방) | The Core | 中枢区画 | 核心区 | Núcleo | Núcleo | Noyau | Kernsektor | Ядро |
| 심장부 (드라이브가 있는 가장 안쪽) | the heart of the facility | 施設の最深部 | 设施最深处 | el corazón de la instalación | o coração da instalação | le cœur du site | das Herz der Anlage | сердце комплекса |
| 이전 빌드, 폐기 | predecessor, retired | 前のビルド, 廃棄 | 前一版本, 报废 | versión anterior, retirada | versão anterior, desativada | version précédente, mise au rebut | Vorgängerversion, ausgemustert | прошлая версия, списана |

