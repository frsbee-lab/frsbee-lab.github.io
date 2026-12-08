/* Easter egg: the Konami code (↑ ↑ ↓ ↓ ← → ← → B A) releases a swarm of bumble bees.
   On phones/tablets: swipe up, up, down, down, left, right, left, right, then tap twice. */
(function () {
  var code = ["ArrowUp","ArrowUp","ArrowDown","ArrowDown","ArrowLeft","ArrowRight","ArrowLeft","ArrowRight","b","a"];
  var pos = 0, busy = false;
  function step(k) {
    pos = (k === code[pos]) ? pos + 1 : (k === code[0] ? 1 : 0);
    if (pos === code.length) { pos = 0; swarm(); }
  }
  document.addEventListener("keydown", function (e) { step(e.key.length === 1 ? e.key.toLowerCase() : e.key); });
  // touch: swipes for the arrows, taps for B and A
  var sx, sy;
  document.addEventListener("touchstart", function (e) { var t = e.changedTouches[0]; sx = t.clientX; sy = t.clientY; }, { passive: true });
  document.addEventListener("touchend", function (e) {
    var t = e.changedTouches[0], dx = t.clientX - sx, dy = t.clientY - sy;
    if (Math.max(Math.abs(dx), Math.abs(dy)) < 30) { step(pos === 8 ? "b" : pos === 9 ? "a" : "tap"); return; }
    step(Math.abs(dx) > Math.abs(dy) ? (dx > 0 ? "ArrowRight" : "ArrowLeft") : (dy > 0 ? "ArrowDown" : "ArrowUp"));
  }, { passive: true });

  var colors = [["#D9A23B", "#222019"], ["#D2692A", "#222019"], ["#D9A23B", "#A6402B"], ["#E9C46A", "#222019"]];
  function beeSVG(c) {
    return '<svg viewBox="0 0 60 40" width="100%" height="100%">' +
      '<ellipse class="w" cx="24" cy="10" rx="11" ry="6" fill="#F4EAD5" stroke="#222019" stroke-width="1.5" opacity=".85"/>' +
      '<ellipse class="w" cx="32" cy="9" rx="10" ry="5.5" fill="#F4EAD5" stroke="#222019" stroke-width="1.5" opacity=".85"/>' +
      '<ellipse cx="27" cy="24" rx="18" ry="12" fill="' + c[0] + '" stroke="#222019" stroke-width="2"/>' +
      '<path d="M20 13 v22 M29 12 v24" stroke="' + c[1] + '" stroke-width="4.5"/>' +
      '<path d="M9 24 l-5 0" stroke="#222019" stroke-width="2" stroke-linecap="round"/>' +
      '<circle cx="47" cy="22" r="7" fill="#222019"/>' +
      '<path d="M51 16 q4 -7 8 -8 M52 18 q5 -4 8 -3" stroke="#222019" stroke-width="1.6" fill="none" stroke-linecap="round"/></svg>';
  }
  function note(msg) {
    var n = document.createElement("div"); n.className = "frs-konami-note"; n.textContent = msg;
    document.body.appendChild(n); setTimeout(function () { n.classList.add("out"); }, 3200); setTimeout(function () { n.remove(); }, 4000);
  }
  function swarm() {
    if (busy) return; busy = true;
    var reduce = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    note("BUZZ. +30 lives (queens only).");
    if (reduce) { busy = false; return; }
    var W = window.innerWidth, H = window.innerHeight, n = W < 600 ? 12 : 22, done = 0;
    for (var i = 0; i < n; i++) (function (i) {
      var b = document.createElement("div"); b.className = "frs-bee"; b.setAttribute("aria-hidden", "true");
      var s = 26 + Math.random() * 30; b.style.width = s + "px"; b.style.height = (s * 2 / 3) + "px";
      b.innerHTML = beeSVG(colors[i % colors.length]); document.body.appendChild(b);
      var y0 = Math.random() * H * 0.9, amp = 20 + Math.random() * 60, waves = 2 + Math.random() * 3, frames = [];
      for (var f = 0; f <= 24; f++) {
        var t = f / 24, x = -80 + t * (W + 160), y = y0 + Math.sin(t * Math.PI * waves) * amp + (Math.random() - .5) * 10;
        var tilt = Math.cos(t * Math.PI * waves) * 18;
        frames.push({ transform: "translate(" + x + "px," + y + "px) rotate(" + tilt + "deg)" });
      }
      var a = b.animate(frames, { duration: 2600 + Math.random() * 2600, delay: i * 120 + Math.random() * 400, easing: "linear", fill: "both" });
      a.onfinish = function () { b.remove(); if (++done === n) busy = false; };
    })(i);
  }
})();
