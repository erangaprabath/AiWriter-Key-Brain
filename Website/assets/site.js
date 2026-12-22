// Key Brain website: the live demo, the header border and reveal-on-scroll.
(function () {
  var reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  // Header gets a border once the page scrolls.
  var header = document.querySelector(".site-header");
  if (header) {
    var onScroll = function () { header.classList.toggle("scrolled", window.scrollY > 8); };
    window.addEventListener("scroll", onScroll, { passive: true });
    onScroll();
  }

  // Sections fade in as they come into view.
  var reveals = document.querySelectorAll(".reveal");
  if ("IntersectionObserver" in window && !reduced) {
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (e) {
        if (e.isIntersecting) { e.target.classList.add("in"); io.unobserve(e.target); }
      });
    }, { rootMargin: "0px 0px -8% 0px" });
    reveals.forEach(function (el) { io.observe(el); });
  } else {
    reveals.forEach(function (el) { el.classList.add("in"); });
  }

  // The iPhone: type in Singlish, tap To English, send, get a reply. Loops.
  (function phoneDemo() {
    var phone = document.querySelector("[data-phone-demo]");
    if (!phone) return;
    var chat = phone.querySelector(".phone-chat");
    var field = phone.querySelector(".phone-field");
    var text = field.querySelector(".ft");
    var strip = phone.querySelector(".kb-strip");
    var tool = phone.querySelector("[data-tool]");
    var send = phone.querySelector(".send");
    var keys = {};
    phone.querySelectorAll("[data-k]").forEach(function (k) { keys[k.getAttribute("data-k")] = k; });

    var scenes = [
      { typed: "mata heta enna bæ, online karamuda?", english: "I can't come tomorrow. Can we do it online?", reply: "Sure, I'll send you a link.", next: "Can you share the slides too?" },
      { typed: "ow, mama dan yawannam", english: "Yes, I'll send them now.", reply: "Perfect, thanks!", next: "What time is the review?" },
      { typed: "10ta witara, late wenna epa", english: "Around 10. Don't be late!", reply: "Haha, I won't 😄", next: "Are we still meeting tomorrow?" }
    ];

    function bubble(kind, value) {
      var b = document.createElement("p");
      b.className = "bubble " + kind;
      b.textContent = value;
      chat.appendChild(b);
      while (chat.children.length > 4) chat.removeChild(chat.firstElementChild);
    }

    if (reduced) {
      bubble("out", scenes[0].english);
      bubble("in", scenes[0].reply);
      text.textContent = scenes[1].english;
      field.classList.add("converted");
      strip.classList.add("is-done");
      return;
    }

    var wait = function (ms) { return new Promise(function (r) { setTimeout(r, ms); }); };
    var running = false;

    async function play(scene) {
      // Type it, key by key.
      text.textContent = "";
      for (var i = 0; i < scene.typed.length; i++) {
        var ch = scene.typed[i];
        var key = keys[ch.toLowerCase()];
        if (key) key.classList.add("down");
        text.textContent += ch;
        await wait(ch === " " ? 70 : 55 + Math.random() * 45);
        if (key) key.classList.remove("down");
      }
      await wait(600);
      // Tap To English.
      tool.classList.add("tap");
      await wait(220);
      tool.classList.remove("tap");
      field.classList.add("working");
      await wait(900);
      field.classList.remove("working");
      text.textContent = scene.english;
      text.classList.remove("swap"); void text.offsetWidth; text.classList.add("swap");
      field.classList.add("converted");
      strip.classList.add("is-done");
      send.classList.add("ready");
      await wait(1900);
      // Send.
      send.classList.add("tap");
      await wait(160);
      send.classList.remove("tap", "ready");
      bubble("out", scene.english);
      text.textContent = "";
      field.classList.remove("converted");
      strip.classList.remove("is-done");
      await wait(1100);
      bubble("in", scene.reply);
      await wait(1000);
      bubble("in", scene.next);
      await wait(1300);
    }

    async function loop() {
      if (running) return;
      running = true;
      for (var n = 0; ; n = (n + 1) % scenes.length) await play(scenes[n]);
    }

    if ("IntersectionObserver" in window) {
      new IntersectionObserver(function (entries, obs) {
        if (entries[0].isIntersecting) { obs.disconnect(); loop(); }
      }, { threshold: .3 }).observe(phone);
    } else {
      loop();
    }
  })();

  // The demo: types a message, "presses" the shortcut, shows the English.
  var demo = document.querySelector("[data-demo]");
  if (!demo) return;
  var tabs = Array.prototype.slice.call(demo.querySelectorAll(".demo-tab"));
  var typed = demo.querySelector(".demo-typed span");
  var out = demo.querySelector(".demo-out");
  var press = demo.querySelector(".demo-press");
  var done = demo.querySelector(".done");
  var lang = demo.querySelector("[data-lang]");
  var index = 0, timer = null, auto = true;

  function clear() { clearTimeout(timer); }

  function show(i) {
    clear();
    index = i;
    var tab = tabs[i];
    tabs.forEach(function (t, n) {
      t.setAttribute("aria-selected", n === i ? "true" : "false");
      t.tabIndex = n === i ? 0 : -1;
    });
    var text = tab.getAttribute("data-typed");
    var english = tab.getAttribute("data-english");
    lang.textContent = tab.getAttribute("data-name");
    out.classList.add("hidden");
    done.classList.remove("on");
    demo.classList.remove("is-done");
    press.classList.remove("pressed");

    if (reduced) {
      typed.textContent = text;
      out.textContent = english;
      out.classList.remove("hidden");
      done.classList.add("on");
      demo.classList.add("is-done");
      return;
    }

    typed.textContent = "";
    var n = 0;
    (function type() {
      n += 1;
      typed.textContent = text.slice(0, n);
      if (n < text.length) { timer = setTimeout(type, 34); return; }
      timer = setTimeout(function () {
        press.classList.add("pressed");
        timer = setTimeout(function () {
          press.classList.remove("pressed");
          out.textContent = english;
          out.classList.remove("hidden");
          done.classList.add("on");
          demo.classList.add("is-done");
          if (auto) timer = setTimeout(function () { show((index + 1) % tabs.length); }, 3200);
        }, 650);
      }, 500);
    })();
  }

  tabs.forEach(function (tab, i) {
    tab.addEventListener("click", function () { auto = false; show(i); });
    tab.addEventListener("keydown", function (e) {
      var d = e.key === "ArrowRight" ? 1 : e.key === "ArrowLeft" ? -1 : 0;
      if (!d) return;
      e.preventDefault();
      auto = false;
      var next = (index + d + tabs.length) % tabs.length;
      tabs[next].focus();
      show(next);
    });
  });

  // Start when the demo is on screen.
  if ("IntersectionObserver" in window) {
    var started = false;
    new IntersectionObserver(function (entries, obs) {
      if (entries[0].isIntersecting && !started) { started = true; obs.disconnect(); show(0); }
    }).observe(demo);
  } else {
    show(0);
  }
})();
