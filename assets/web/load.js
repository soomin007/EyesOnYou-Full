/* 게임을 받는 동안 보이는 화면(웹). 벽의 등이 받은 만큼 밝아지고, VEIL 의 눈이 마우스나 손가락을 따라 움직인다.
   엔진이 켜지는 동안에는 자바스크립트가 멈추므로, 그때도 움직여야 하는 것(둘러보기, 깜빡임, 등빛)은 CSS 의 transform 과 opacity 로만 움직인다.
   tools/web_files.py 가 index.html 옆의 load/ 로 옮기고, export_presets.cfg 의 head_include 가 부른다.
   이 파일이 오지 않아도 엔진의 기본 화면(그림과 막대)이 그대로 나온다. 벽 그림은 tools/SplashShot.gd 가 찍는다. */
(function () {
	'use strict';
	var d = document, box = null, eye = null, bar = null, lit = [], k = 0, rest = 0;
	var LAMP = '51.5% 9%';                         // 그림 속 등의 자리
	var css =
		'#load{position:fixed;left:0;top:0;right:0;bottom:0;z-index:20;background:#080a0d;overflow:hidden;pointer-events:none;transition:opacity .45s ease}' +
		'#load .pic{position:absolute;left:50%;top:50%;width:min(100vw,177.78vh);height:min(56.25vw,100vh);transform:translate(-50%,-50%)}' +
		'#load .wall{position:absolute;left:0;top:0;width:100%;height:100%;background:url(load/wall.webp) center/100% 100% no-repeat}' +
		'#load .edge{position:absolute;left:-1px;top:-1px;right:-1px;bottom:-1px;box-shadow:inset 0 0 5vw 2.5vw #080a0d}' +     // 그림의 네 끝을 바탕색에 묻는다
		'#load .off{filter:brightness(.16) saturate(.6)}' +
		'#load .on{opacity:0;transition:opacity .6s linear;will-change:opacity}' +
		'#load .on:nth-of-type(2){-webkit-mask-image:radial-gradient(34% 40% at ' + LAMP + ',#000 20%,transparent 100%);mask-image:radial-gradient(34% 40% at ' + LAMP + ',#000 20%,transparent 100%)}' +
		'#load .on:nth-of-type(3){-webkit-mask-image:radial-gradient(52% 78% at ' + LAMP + ',#000 45%,transparent 100%);mask-image:radial-gradient(52% 78% at ' + LAMP + ',#000 45%,transparent 100%)}' +
		'#load .glow{position:absolute;left:0;top:0;width:100%;height:100%;background:radial-gradient(38% 46% at ' + LAMP + ',rgba(255,220,170,.20),rgba(255,220,170,0) 100%);animation:load-glow 2.6s ease-in-out infinite alternate;will-change:opacity}' +
		'#load .eye{position:absolute;left:27.7%;top:56.02%;width:1.8%;height:4.84%;transition:transform .22s ease-out;will-change:transform}' +
		'#load .look,#load .lid{position:absolute;left:0;top:0;width:100%;height:100%;will-change:transform}' +
		'#load .look{animation:load-look 11s ease-in-out infinite}' +
		'#load .lid{border-radius:48%;background:radial-gradient(#dcfaff 0,#79e4ff 78%,#5fd6f6 100%);box-shadow:0 0 .7vw .1vw rgba(110,226,255,.55),0 0 2.6vw .5vw rgba(90,205,240,.26);animation:load-lid 5.6s linear infinite}' +
		'#load .bar{position:absolute;left:50%;bottom:7%;width:min(420px,60%);height:4px;margin-left:calc(min(420px,60%) / -2);border-radius:2px;overflow:hidden;background:rgba(255,255,255,.14)}' +
		'#load .bar i{display:block;width:100%;height:100%;background:#e8ddc8;transform:scaleX(0);transform-origin:0 0;transition:transform .3s linear}' +
		'#load .full{animation:load-busy 1.1s ease-in-out infinite alternate}' +
		'@keyframes load-glow{from{opacity:.35}to{opacity:1}}' +
		'@keyframes load-busy{from{opacity:1}to{opacity:.35}}' +
		'@keyframes load-look{0%,14%{transform:none}18%,34%{transform:translate(30%,4%)}38%,52%{transform:translate(-28%,2%)}57%,70%{transform:translate(12%,16%)}75%,100%{transform:none}}' +
		'@keyframes load-lid{0%,95%,100%{transform:none}97.5%{transform:scale(1.12,.08)}}' +
		'@media (prefers-reduced-motion:reduce){#load .glow,#load .look,#load .lid{animation:none}}';

	new Image().src = 'load/wall.webp';

	function part(from, to) { return Math.max(0, Math.min(1, (k - from) / (to - from))); }

	function show() {
		lit[0].style.opacity = part(0, 0.35);
		lit[1].style.opacity = part(0.2, 0.7);
		lit[2].style.opacity = part(0.5, 1);
		bar.firstChild.style.transform = 'scaleX(' + k + ')';
		if (k >= 1) { bar.className = 'bar full'; }
	}

	// 마우스나 손가락을 따라본다. 한동안 움직임이 없으면 다시 혼자 둘러본다.
	function follow(e) {
		if (!eye) { return; }
		var r = eye.parentNode.getBoundingClientRect();
		var x = e.clientX - (r.left + r.width * 0.286), y = e.clientY - (r.top + r.height * 0.584);
		var far = Math.sqrt(x * x + y * y) || 1, pull = Math.min(1, far / (r.width * 0.12));
		eye.style.transform = 'translate(' + (x / far * pull * 32) + '%,' + (y / far * pull * 21) + '%)';
		eye.firstChild.style.animationPlayState = 'paused';
		eye.firstChild.style.animationName = 'none';
		clearTimeout(rest);
		rest = setTimeout(function () {
			eye.style.transform = '';
			eye.firstChild.style.animationPlayState = '';
			eye.firstChild.style.animationName = '';
		}, 2500);
	}

	function close() {
		window.removeEventListener('pointermove', follow, true);
		window.removeEventListener('pointerdown', follow, true);
		if (box && box.parentNode) { box.parentNode.removeChild(box); }
	}

	function tick() {
		var s = d.getElementById('status'), p = d.getElementById('status-progress'), n = d.getElementById('status-notice');
		if (s && n && n.style.display === 'block') { close(); return; }      // 오류를 알리는 글을 가리지 않는다
		if (!s && d.readyState !== 'loading') {                               // 게임이 시작되면 엔진이 이 칸을 지운다
			k = 1;
			show();
			box.style.opacity = '0';
			setTimeout(close, 500);
			return;
		}
		if (p && p.hasAttribute('value') && p.max > 0) { k = Math.max(k, p.value / p.max); }
		show();
		setTimeout(tick, 120);
	}

	function build() {
		var st = d.createElement('style');
		st.textContent = css;
		d.head.appendChild(st);
		box = d.createElement('div');
		box.id = 'load';
		box.innerHTML = '<div class="pic"><div class="wall off"></div><div class="wall on"></div><div class="wall on"></div><div class="wall on"></div>' +
			'<div class="glow"></div><div class="edge"></div><div class="eye"><div class="look"><div class="lid"></div></div></div></div><div class="bar"><i></i></div>';
		d.body.appendChild(box);
		lit = box.querySelectorAll('.on');
		eye = box.querySelector('.eye');
		bar = box.querySelector('.bar');
		window.addEventListener('pointermove', follow, true);
		window.addEventListener('pointerdown', follow, true);
		tick();
	}

	if (d.body) { build(); } else {
		new MutationObserver(function (m, o) {
			if (d.body) { o.disconnect(); build(); }
		}).observe(d.documentElement, { childList: true });
	}
}());
