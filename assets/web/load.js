/* 게임을 받는 동안 보이는 화면(웹). 벽의 제목 밑에서 요원이 복도를 달린다. 요원이 서 있는 자리가 받은 만큼이고, 지나온 쪽은 등이 켜진다.
   다 받으면 90% 이고, 엔진이 켜지는 동안 99% 까지 오른다. 다 받은 때를 100% 로 적었더니 게임이 켜질 때까지 몇 초씩 100% 에 멈춰 있었다(2027-01-01).
   엔진이 켜지는 동안에는 자바스크립트가 멈추므로, 그때도 움직여야 하는 것은 CSS 의 transform 과 opacity 로만 움직인다.
   복도는 요원에 붙어서 흐른다. 요원이 화면에서 앞으로 나가는 동안에도 발밑의 바닥은 늘 달리는 빠르기로 지나가므로 발이 미끄러지지 않는다.
   tools/web_files.py 가 index.html 옆의 load/ 로 옮기고, export_presets.cfg 의 head_include 가 부른다.
   이 파일이 오지 않아도 엔진의 기본 화면(그림과 막대)이 그대로 나온다.
   벽은 tools/SplashShot.gd 가 찍고, 복도와 요원은 tools/bake/load.py 가 만든다. 숫자의 글꼴은 Pretendard 에서 숫자와 % 만 남긴 것이다. */
(function () {
	'use strict';
	var d = document, box = null, go = null, num = null, seen = null, k = 0;
	var from = 0, to = 0, since = 0, dur = 0;      // 요원의 자리(0~1). from 에서 to 로 가는 중이다
	var LEFT = 9, FAR = 74;                        // 0% 와 100% 에서 요원이 서는 자리(화면 너비의 %)와 그 사이
	var GOT = 0.9, WAKE = 5.4;                     // 다 받았을 때 적는 비율과, 거기서 99% 까지 오르는 데 걸리는 시간(초). 켜지는 데 얼마나 걸리는지는 미리 알 수 없어 넉넉히 잡았다
	var last = false;                              // 다 받고 엔진이 켜지기를 기다리는 중이다
	var RUN = 420;                                 // 요원이 달리는 빠르기. 1280x720 화면의 1초에 몇 px
	var css =
		'@font-face{font-family:LoadNum;src:url(data:font/woff;base64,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) format("woff")}' +
		'#load{--u:min(.078125vw,.138889vh);position:fixed;left:0;top:0;right:0;bottom:0;z-index:20;background:#080a0d;overflow:hidden;pointer-events:none;transition:opacity .45s ease}' +
		'#load .pic{position:absolute;left:50%;top:50%;width:min(100vw,177.78vh);height:min(56.25vw,100vh);transform:translate(-50%,-50%);background:url(load/wall.webp) center/100% 100% no-repeat}' +
		'@media (max-aspect-ratio:17/10){#load .pic{-webkit-mask-image:linear-gradient(transparent 0,#000 9%);mask-image:linear-gradient(transparent 0,#000 9%)}}' +      // 위아래가 남는 창에서는 벽의 위쪽 끝이 잘려 보이지 않게 바탕색에 묻는다
		'#load .glow{position:absolute;left:0;top:0;width:100%;height:100%;background:radial-gradient(36% 44% at 51.3% 5%,rgba(255,220,170,.16),rgba(255,220,170,0) 100%);animation:load-glow 2.6s ease-in-out infinite alternate;will-change:opacity}' +
		'#load .hall{position:absolute;left:0;right:0;top:calc(50% + var(--u)*76);height:calc(var(--u)*245);overflow:hidden;opacity:0;transition:opacity .35s ease}' +
		'#load .go,#load .end{position:absolute;left:0;top:0;width:100%;height:100%;will-change:transform}' +
		'#load .go{transform:translateX(' + LEFT + '%)}' +
		'#load .off,#load .on,#load .who{position:absolute;top:0;height:100%;overflow:hidden}' +
		'#load .off{left:calc(var(--u)*-220);width:calc(100vw + var(--u)*220)}' +
		'#load .on{left:calc(var(--u)*95 - 125vw);width:125vw;-webkit-mask-image:linear-gradient(to left,transparent 0,#000 calc(var(--u)*110));mask-image:linear-gradient(to left,transparent 0,#000 calc(var(--u)*110))}' +
		'#load .off i,#load .on i{position:absolute;left:0;top:0;height:100%;width:calc(100% + var(--u)*1120);background:url(load/hall.webp) repeat-x;background-size:calc(var(--u)*1120) calc(var(--u)*490);animation:load-hall 2.666667s linear infinite;will-change:transform}' +
		'#load .off i{background-position:0 calc(var(--u)*-245)}' +
		'#load .on i{background-position:calc(125vw - var(--u)*315) 0}' +
		'#load .who{left:calc(var(--u)*-35);top:calc(var(--u)*105);width:calc(var(--u)*108.5);height:calc(var(--u)*108.5)}' +
		'#load .who i{position:absolute;left:0;top:0;width:1600%;height:100%;background:url(load/run.webp) 0 0/100% 100% no-repeat;animation:load-run .466667s steps(16) infinite;will-change:transform}' +
		'#load .num{position:absolute;right:max(16px,calc(var(--u)*30));top:calc(50% + var(--u)*322);font:17px/1 LoadNum,sans-serif;font-size:max(13px,calc(var(--u)*19));font-feature-settings:"tnum";color:#e8ddc8;height:1em;overflow:hidden;text-align:right}' +
		'#load .num b{display:block;font-weight:400;animation:load-num ' + WAKE + 's steps(9) forwards;will-change:transform}' +
		'@keyframes load-glow{from{opacity:.3}to{opacity:1}}' +
		'@keyframes load-num{to{transform:translateY(-90%)}}' +
		'@keyframes load-end{to{transform:translateX(' + (FAR * (0.99 - GOT)).toFixed(2) + '%)}}' +
		'@keyframes load-hall{to{transform:translateX(calc(var(--u)*-1120))}}' +
		'@keyframes load-run{to{transform:translateX(-100%)}}' +
		'@media (prefers-reduced-motion:reduce){#load .glow,#load i{animation:none!important}#load .who i{transform:translateX(-31.25%)}}';

	var pics = ['wall', 'hall', 'run'].map(function (n) {
		var im = new Image();
		im.src = 'load/' + n + '.webp';
		return im;
	});

	function clock() { return window.performance && performance.now ? performance.now() : Date.now(); }

	// 받은 만큼을 숫자로 적고, 요원을 그 자리로 보낸다. 요원은 달리는 빠르기보다 빨리 가지 않는다.
	// 다 받자마자 엔진이 켜지느라 자바스크립트가 멈춘다. 그 바로 앞에 걸어 둔 움직임은 멈추지 않고 끝까지 이어진다.
	function show() {
		var part = k * GOT;
		if (!last) { num.textContent = Math.floor(part * 100 + 0.001) + '%'; }
		if (part - to < 0.002 && !(k >= 1 && to < GOT)) { return; }
		var t = clock(), wide = window.innerWidth || 1280, u = Math.min(wide / 1280, (window.innerHeight || 720) / 720);
		var at = dur > 0 ? from + (to - from) * Math.min(1, (t - since) / dur) : to;
		from = at;
		to = part;
		since = t;
		dur = Math.max(600, (to - from) * FAR / 100 * wide / (RUN * u) * 1000);
		go.style.transition = 'transform ' + Math.round(dur) + 'ms linear';
		go.style.transform = 'translateX(' + (LEFT + FAR * to) + '%)';
		if (k >= 1 && !last) { wake(); }
	}

	// 숫자는 90% 부터 99% 까지를 세로로 늘어놓고 한 칸씩 올린다. 자바스크립트로 고쳐 쓰면 엔진이 켜지는 동안 멈춘다.
	function wake() {
		var rows = [];
		last = true;
		for (var i = 90; i < 100; i++) { rows.push(i + '%'); }
		num.innerHTML = '<b>' + rows.join('<br>') + '</b>';
		box.querySelector('.end').style.animation = 'load-end ' + WAKE + 's linear ' + Math.round(dur) + 'ms forwards';
	}

	function read(p) {
		if (p && p.hasAttribute('value') && p.max > 0) { k = Math.max(k, Math.min(1, p.value / p.max)); }
		show();
	}

	function close() {
		if (seen) { seen.disconnect(); }
		if (box && box.parentNode) { box.parentNode.removeChild(box); }
	}

	function tick() {
		var s = d.getElementById('status'), p = d.getElementById('status-progress'), n = d.getElementById('status-notice');
		if (s && n && n.style.display === 'block') { close(); return; }      // 오류를 알리는 글을 가리지 않는다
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
		if (pics[1].complete && pics[2].complete) { box.children[1].style.opacity = '1'; }
		read(p);
		setTimeout(tick, 120);
	}

	function build() {
		var st = d.createElement('style');
		st.textContent = css;
		d.head.appendChild(st);
		box = d.createElement('div');
		box.id = 'load';
		box.innerHTML = '<div class="pic"><div class="glow"></div></div>' +
			'<div class="hall"><div class="end"><div class="go"><div class="off"><i></i></div><div class="on"><i></i></div><div class="who"><i></i></div></div></div></div><div class="num">0%</div>';
		d.body.appendChild(box);
		go = box.querySelector('.go');
		num = box.querySelector('.num');
		tick();
	}

	if (d.body) { build(); } else {
		new MutationObserver(function (m, o) {
			if (d.body) { o.disconnect(); build(); }
		}).observe(d.documentElement, { childList: true });
	}
}());
