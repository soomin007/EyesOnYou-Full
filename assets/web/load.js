/* 게임을 받는 동안 보이는 화면(웹). 화면 가운데를 가로지르는 복도를 요원이 달린다. 요원이 서 있는 자리가 받은 만큼이고, 지나온 쪽이 밝다.
   밝은 쪽의 끝과 요원은 늘 같은 자리에 있다. 전에는 등이 한 칸씩 켜져 밝은 쪽이 요원보다 화면 너비의 40% 까지 앞서 나가서,
   요원과 불빛 가운데 어느 것이 받은 만큼인지 알 수 없었다(2027-01-01).
   숫자는 복도 밑의 가운데에 가만히 있다. 요원의 발밑에서 함께 움직이게 했더니 읽기 어렵다는 말을 들었다(2027-01-01).
   숫자는 받은 만큼이 아니라 요원이 지금 서 있는 자리를 적는다. 빨리 받을 때는 요원이 달려가는 동안 숫자만 앞서 가서, 화면의 35% 자리에 63% 라고 적혀 있었다.
   처음에는 제목이 적힌 벽을 위에 두고 그 밑에 복도를 깔았는데, 상관없는 그림 둘을 쌓은 것으로 보인다는 지적을 받고 복도만 크게 남겼다(2027-01-01).
   다 받으면 90% 이고, 엔진이 켜지는 동안 99% 까지 오른다. 다 받은 때를 100% 로 적었더니 게임이 켜질 때까지 몇 초씩 100% 에 멈춰 있었다(2027-01-01).
   켜진 복도(on)와 꺼진 복도(off)는 같은 빠르기로 흐르는 같은 그림이고, 켜진 쪽은 요원의 앞에서 흐려지며 끝난다.
   받는 것이 멈추면 요원도 멈춰 서고 연결이 원활하지 않다고 알린다. 더 오래 멈춰 있거나 받다가 끊기면 다시 시도하는 단추가 나온다. 다시 들어오기 시작하면 요원이 이어서 달린다.
   엔진이 켜지는 동안에는 자바스크립트가 멈추므로, 그때도 움직여야 하는 것은 CSS 의 transform 과 opacity 로만 움직인다.
   복도는 요원에 붙어서 흐른다. 옆으로 흘려 찍은 사진처럼 번진 그림이고, 달리는 빠르기의 6할로 지나간다.
   또렷한 복도를 달리는 빠르기 그대로 흘렸더니 기둥과 등 끝이 한 프레임에 17픽셀씩 건너뛰어 번쩍였고, 엔진이 켜지느라 프레임이 떨어지면 더 심해져서
   눈이 아프다는 말을 들었다(2027-01-02). 지금은 15프레임까지 떨어져도 번진 폭이 건너뛴 거리보다 넓어서 이어져 보인다.
   다 받고 엔진이 켜지는 몇 초 동안에는 화면이 1초에 3~40장밖에 그려지지 않고 0.5초씩 멈추기도 한다. 그래서 거의 다 받으면(RUSH)
   옆으로 달라지는 데가 하나도 없는 그림(rush.webp)으로 바뀐다. 가로줄만 남으므로 몇 장을 건너뛰어도 배경에서는 표가 나지 않는다.
   tools/web_files.py 가 index.html 옆의 load/ 로 옮기고, export_presets.cfg 의 head_include 가 부른다.
   이 파일이 오지 않아도 엔진의 기본 화면(그림과 막대)이 그대로 나온다.
   복도와 요원은 tools/bake/load.py 가 만든다. 숫자의 글꼴은 Pretendard 에서 숫자와 % 만 남긴 것이다. */
(function () {
	'use strict';
	var d = document, box = null, go = null, num = null, seen = null, k = 0;
	var from = 0, to = 0, since = 0, dur = 0;      // 요원의 자리(0~1). from 에서 to 로 가는 중이다
	var LEFT = 6, FAR = 84;                        // 0% 에서 요원이 서는 자리(화면 너비의 %)와, 거기서 100% 까지의 거리
	var GOT = 0.9, WAKE = 5.4;                     // 다 받았을 때 적는 비율과, 거기서 99% 까지 오르는 데 걸리는 시간(초). 켜지는 데 얼마나 걸리는지는 미리 알 수 없어 넉넉히 잡았다
	var last = false;                              // 다 받고 엔진이 켜지기를 기다리는 중이다
	var BAY = 670;                                 // 기둥과 기둥 사이 한 칸을 달리는 시간(ms)
	var EDGE = 74, FADE = 76;                      // 밝은 쪽이 끝나는 자리와 흐려지는 폭(h). 요원의 등 뒤에서는 다 밝고, 총구 앞에서 어두워진다
	var RUSH = 0.88;                               // 이만큼 받으면 복도가 가로줄만 남을 만큼 번진다
	var WALL = 250;                                // 뒤의 복도가 지나가는 빠르기. 1초에 몇 h
	var RUN = 418;                                 // 요원이 달리는 빠르기. 1초에 몇 h (h 는 복도를 245로 나눈 높이다)
	var STOP = 5000, ASK = 15000;                  // 새로 들어온 것이 없으면 요원이 멈추는 때와, 단추가 나오는 때(ms)
	var was = -1, came = 0;                        // 마지막으로 본 받은 양과, 그것이 바뀐 때
	var SAY = {
		ko: ['네트워크 연결이 원활하지 않습니다', '다시 시도'],
		en: ['Your connection is unstable', 'Try Again'],
		ja: ['通信が不安定です', '再試行'],
		zh: ['网络连接不稳定', '重试'],
		es: ['La conexión es inestable', 'Reintentar'],
		pt: ['A conexão está instável', 'Tentar novamente'],
		fr: ['La connexion est instable', 'Réessayer'],
		de: ['Die Verbindung ist instabil', 'Erneut versuchen'],
		ru: ['Нестабильное соединение', 'Повторить']
	};
	var SANS = 'Pretendard,"Apple SD Gothic Neo","Malgun Gothic",system-ui,sans-serif';
	// 요원의 발밑 그늘. 그림에 담으면 옅은 단계가 나이테처럼 보여서 여기서 부드럽게 그린다
	var SHADE = 'radial-gradient(closest-side,rgba(0,0,0,.62),rgba(0,0,0,.36) 38%,rgba(0,0,0,.1) 74%,transparent) calc(var(--h)*6) calc(var(--h)*90.5)/calc(var(--h)*74) calc(var(--h)*13) no-repeat';
	var TICK = 'linear-gradient(#9fe8fb,#9fe8fb) ';  // 단추의 네 귀퉁이. 게임 속의 고른 단추와 같은 모양이다
	var css =
		'@font-face{font-family:LoadNum;src:url(data:font/woff;base64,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) format("woff")}' +
		'#load{--u:min(.078125vw,.138889vh);--h:max(calc(var(--u)*1.66),min(.23vw,.2vh));position:fixed;left:0;top:0;right:0;bottom:0;z-index:20;background:#080a0d;overflow:hidden;pointer-events:none;transition:opacity .45s ease}' +      // u 는 1280x720 의 1px, h 는 복도의 자. 세로로 긴 화면에서는 복도를 더 키운다
		'#load .hall{position:absolute;left:0;right:0;top:calc(50% - var(--h)*130);height:calc(var(--h)*245)}' +
		'#load .go,#load .end{position:absolute;left:0;top:0;width:100%;height:100%;will-change:transform}' +
		'#load .go{transform:translateX(' + LEFT + '%)}' +
		'#load .off,#load .on,#load .who{position:absolute;top:0;height:100%;overflow:hidden;opacity:0;transition:opacity .35s ease}' +
		'#load.seen .off,#load.seen .on,#load.seen .who{opacity:1}' +      // 그림이 아직 오지 않았을 때도 숫자는 보인다
		'#load .off{left:calc(var(--h)*-220);width:calc(100vw + var(--h)*220)}' +
		'#load .on{left:calc(var(--h)*' + EDGE + ' - 125vw);width:125vw;-webkit-mask-image:linear-gradient(to left,transparent 0,#000 calc(var(--h)*' + FADE + '));mask-image:linear-gradient(to left,transparent 0,#000 calc(var(--h)*' + FADE + '))}' +
		'#load .off i,#load .on i{position:absolute;left:0;top:0;height:100%;width:calc(100% + var(--h)*1120);background:url(load/hall.webp) repeat-x;background-size:calc(var(--h)*1120) calc(var(--h)*490);animation:load-hall ' + Math.round(1120 / WALL * 1000) + 'ms linear infinite;will-change:transform}' +
		'#load .off i{background-position:0 calc(var(--h)*-245)}' +
		'#load .off b,#load .on b{position:absolute;left:0;top:0;width:100%;height:100%;background:url(load/rush.webp) repeat-x;background-size:calc(var(--h)*8) calc(var(--h)*490);opacity:0;transition:opacity .8s linear;will-change:opacity}' +
		'#load .off b{background-position:0 calc(var(--h)*-245)}#load.rush .off b,#load.rush .on b{opacity:1}' +
		'#load .on i{background-position:calc(125vw - var(--h)*' + (220 + EDGE) + ') 0}' +
		'#load .who{left:calc(var(--h)*-35);top:calc(var(--h)*105);width:calc(var(--h)*108.5);height:calc(var(--h)*108.5);background:' + SHADE + '}' +
		'#load .who i{position:absolute;left:0;top:0;width:1600%;height:100%;background:url(load/run.webp) 0 0/100% 100% no-repeat;animation:load-run ' + BAY * 0.7 + 'ms steps(16) infinite;will-change:transform;transition:opacity .18s}' +
		'#load .who u{position:absolute;left:0;top:0;width:100%;height:100%;background:url(load/stand.webp) 0 0/100% 100% no-repeat;opacity:0;transition:opacity .18s}' +
		'#load.halt .who i{opacity:0}#load.halt .who u{opacity:1}#load.halt i{animation-play-state:paused}' +
		// 멈춰 서면 지나가던 복도도 어두워진다. 번진 채로 환하게 멈춰 있으면 잘못 나온 것처럼 보인다.
		// 두 겹을 옅게 만들면 밑에 겹친 자리의 끝이 세로줄로 비치므로, 요원의 뒤에 바탕색을 한 겹 덮는다
		'#load .dim{position:absolute;left:-125vw;top:0;width:250vw;height:100%;background:#080a0d;opacity:0;transition:opacity .35s ease}#load.halt .dim{opacity:.6}' +
		'#load .low{position:absolute;left:0;right:0;top:calc(50% + var(--h)*115 + 1.3em);text-align:center;font-size:max(16px,calc(var(--u)*17))}' +
		'#load .say{margin:.8em 1em 0;font:500 1em/1.5 ' + SANS + ';color:#b9c4cf;opacity:0;visibility:hidden;transition:opacity .25s}' +
		'#load .again{margin-top:.8em;padding:.7em 1.8em;border:0;outline:0;font:600 1.06em/1.2 ' + SANS + ';color:#edffff;cursor:pointer;visibility:hidden;pointer-events:auto;background:' +
		['0 0', '100% 0', '0 100%', '100% 100%'].map(function (at) { return TICK + at + '/.8em .11em no-repeat,' + TICK + at + '/.11em .8em no-repeat'; }).join(',') + ',#1f4d59}' +
		'#load .again:hover,#load .again:focus{background-color:#2c6877}' +
		'#load.halt .say{opacity:1;visibility:visible}#load.ask .again{visibility:visible}' +
		'@media (max-height:520px){#load .low{top:calc(50% + var(--h)*115 + .4em)}#load .say{display:inline-block;margin:.6em .9em 0 0}#load .again{margin:0;padding:.5em 1.1em;font-size:1em}}' +
		'#load .num{font:24px/1 LoadNum,sans-serif;font-size:max(16px,calc(var(--u)*32));font-feature-settings:"tnum";color:#e8ddc8;height:1em;overflow:hidden}' +
		'#load .num b{display:block;font-weight:400;will-change:transform}' +
		'@keyframes load-end{to{transform:translateX(' + (FAR * (0.99 - GOT)).toFixed(2) + '%)}}' +
		'@keyframes load-hall{to{transform:translateX(calc(var(--h)*-1120))}}' +
		'@keyframes load-run{to{transform:translateX(-100%)}}' +
		'@media (prefers-reduced-motion:reduce){#load i{animation:none!important}#load .who i{transform:translateX(-31.25%)}}';

	var pics = ['hall', 'run', 'stand', 'rush'].map(function (n) {
		var im = new Image();
		im.src = 'load/' + n + '.webp';
		return im;
	});

	function clock() { return window.performance && performance.now ? performance.now() : Date.now(); }

	// 요원이 지금 서 있는 자리(0~1).
	function here(t) { return dur > 0 ? from + (to - from) * Math.min(1, (t - since) / dur) : to; }

	// 요원을 받은 만큼의 자리로 보내고, 서 있는 자리를 숫자로 적는다. 요원은 달리는 빠르기보다 빨리 가지 않는다.
	// 다 받자마자 엔진이 켜지느라 자바스크립트가 멈춘다. 그 바로 앞에 걸어 둔 움직임은 멈추지 않고 끝까지 이어진다.
	function show() {
		var part = k * GOT, t = clock(), at = here(t);
		if (!last) { num.textContent = Math.floor(at * 100 + 0.001) + '%'; }
		if (part - to < 0.002 && !(k >= 1 && to < GOT)) { return; }
		var wide = window.innerWidth || 1280, h = (box.firstChild.offsetHeight || 406) / 245;
		from = at;
		to = part;
		since = t;
		dur = Math.max(600, (to - from) * FAR / 100 * wide / (RUN * h) * 1000);
		go.style.transition = 'transform ' + Math.round(dur) + 'ms linear';
		go.style.transform = 'translateX(' + (LEFT + FAR * to) + '%)';
		if (k >= 1 && !last) { wake(Math.floor(at * 100 + 0.001)); }
	}

	// 숫자는 now 부터 99 까지를 세로로 늘어놓고 한 칸씩 올린다. 자바스크립트로 고쳐 쓰면 엔진이 켜지는 동안 멈춘다.
	// 요원이 90% 자리까지 달려가는 동안(dur) 거기까지 오르고, 나머지 아홉은 엔진이 켜지는 동안 오른다.
	function wake(now) {
		var rows = [], n = 100 - now, run = 90 - now, all = dur + WAKE * 1000, st = d.createElement('style');
		last = true;
		for (var i = now; i < 100; i++) { rows.push(i + '%'); }
		num.innerHTML = '<b>' + rows.join('<br>') + '</b>';
		st.textContent = '@keyframes load-num{0%{transform:none;animation-timing-function:' + (run > 0 ? 'steps(' + run + ')' : 'linear') + '}' +
			(dur / all * 100).toFixed(3) + '%{transform:translateY(' + (-run / n * 100).toFixed(4) + '%);animation-timing-function:steps(9)}' +
			'100%{transform:translateY(' + (-(n - 1) / n * 100).toFixed(4) + '%)}}';
		d.head.appendChild(st);
		num.firstChild.style.animation = 'load-num ' + Math.round(all) + 'ms forwards';
		box.querySelector('.end').style.animation = 'load-end ' + WAKE + 's linear ' + Math.round(dur) + 'ms forwards';
	}

	function read(p) {
		var v = p && p.hasAttribute('value') ? p.value : 0, t = clock();
		if (v !== was) { was = v; came = t; }
		if (v && p.max > 0) { k = Math.max(k, Math.min(1, v / p.max)); }
		if (k > RUSH) { box.classList.add('rush'); }
		show();
		rest(k < 1 && t - since >= dur ? t - came : 0);                      // 받은 만큼의 자리까지 다 달려간 다음에만 멈춘다
	}

	// 새로 들어온 것이 없이 ms 가 지났다.
	function rest(ms) {
		var ask = ms > ASK, had = box.classList.contains('ask');
		if (ms > STOP && dur > 0) {                                           // 달려가던 길이면 지금 있는 자리에 세운다
			from = to = here(clock());
			dur = 0;
			go.style.transition = 'none';
			go.style.transform = 'translateX(' + (LEFT + FAR * to) + '%)';
			num.textContent = Math.floor(to * 100 + 0.001) + '%';
		}
		box.classList.toggle('halt', ms > STOP);
		box.classList.toggle('ask', ask);
		if (ask && !had) { box.querySelector('.again').focus(); }
	}

	function close() {
		if (seen) { seen.disconnect(); }
		if (box && box.parentNode) { box.parentNode.removeChild(box); }
	}

	function tick() {
		var s = d.getElementById('status'), p = d.getElementById('status-progress'), n = d.getElementById('status-notice');
		if (s && n && n.style.display === 'block') {                          // 엔진이 멈추고 오류를 적었다
			if (k < 1 && /fetch|network|load/i.test(n.textContent) && !/feature/i.test(n.textContent)) { rest(ASK + 1); return; }      // 받다가 끊긴 것이면 다시 시도하게 하고
			close();                                                          // 다른 오류면 그 글을 가리지 않는다
			return;
		}
		if (!s && d.readyState !== 'loading') {                               // 게임이 시작되면 엔진이 이 칸을 지운다
			last = true;
			num.textContent = '100%';
			box.style.opacity = '0';
			setTimeout(close, 500);
			return;
		}
		if (p && !seen && window.MutationObserver) {
			seen = new MutationObserver(function () { if (p.value >= p.max) { read(p); } });      // 다 받은 순간은 기다리지 않고 바로 적는다
			seen.observe(p, { attributes: true });
		}
		if (pics[0].complete && pics[1].complete) { box.classList.add('seen'); }
		read(p);
		setTimeout(tick, 60);
	}

	function build() {
		var st = d.createElement('style'), say = SAY[(navigator.language || 'en').slice(0, 2).toLowerCase()] || SAY.en;
		st.textContent = css;
		d.head.appendChild(st);
		box = d.createElement('div');
		box.id = 'load';
		box.innerHTML = '<div class="hall"><div class="end"><div class="go"><div class="off"><i></i><b></b></div><div class="on"><i></i><b></b></div><div class="dim"></div><div class="who"><i></i><u></u></div></div></div></div>' +
			'<div class="low"><div class="num">0%</div><p class="say" role="status"></p><button type="button" class="again"></button></div>';
		box.querySelector('.say').textContent = say[0];
		box.querySelector('.again').textContent = say[1];
		box.querySelector('.again').onclick = function () { location.reload(); };
		d.body.appendChild(box);
		go = box.querySelector('.go');
		num = box.querySelector('.num');
		d.addEventListener('visibilitychange', function () { came = clock(); });      // 가려진 탭에서는 엔진이 받은 양을 적지 않는다. 돌아온 때부터 다시 잰다
		tick();
	}

	if (d.body) { build(); } else {
		new MutationObserver(function (m, o) {
			if (d.body) { o.disconnect(); build(); }
		}).observe(d.documentElement, { childList: true });
	}
}());
