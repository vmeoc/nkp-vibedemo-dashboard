/* vibe.js - behaviours of the platform UI kit (profile "static-web"). No dependencies.
   - .reveal            fades in when scrolled into view
   - [data-count="1200"] counts up when visible (optional data-suffix="+", data-prefix="€")
   - [data-countdown="2027-03-15T09:00:00"] live countdown (days / hours / minutes / seconds)
   - .nav gets a stronger background after scrolling */
(function () {
  "use strict";
  document.documentElement.classList.add("js");
  // Safety net: whatever happens, show everything after 2.5 s.
  setTimeout(function () {
    document.querySelectorAll(".reveal").forEach(function (el) { el.classList.add("visible"); });
  }, 2500);

  var io = "IntersectionObserver" in window ? new IntersectionObserver(function (entries) {
    entries.forEach(function (entry) {
      if (!entry.isIntersecting) return;
      entry.target.classList.add("visible");
      if (entry.target.hasAttribute("data-count")) countUp(entry.target);
      io.unobserve(entry.target);
    });
  }, { threshold: 0.15 }) : null;

  function countUp(el) {
    var target = parseFloat(el.getAttribute("data-count")) || 0;
    var prefix = el.getAttribute("data-prefix") || "";
    var suffix = el.getAttribute("data-suffix") || "";
    var start = null, duration = 1600;
    function step(ts) {
      if (start === null) start = ts;
      var p = Math.min((ts - start) / duration, 1);
      var eased = 1 - Math.pow(1 - p, 3);
      var value = Math.round(target * eased);
      el.textContent = prefix + value.toLocaleString() + suffix;
      if (p < 1) requestAnimationFrame(step);
    }
    requestAnimationFrame(step);
  }

  function countdown(el) {
    var end = new Date(el.getAttribute("data-countdown")).getTime();
    if (isNaN(end)) return;
    var names = ["Days", "Hours", "Minutes", "Seconds"];
    el.innerHTML = names.map(function (n) {
      return '<div class="unit"><div class="value">00</div><div class="name">' + n + "</div></div>";
    }).join("");
    var values = el.querySelectorAll(".value");
    function tick() {
      var d = Math.max(0, end - Date.now()) / 1000;
      var parts = [Math.floor(d / 86400), Math.floor(d % 86400 / 3600), Math.floor(d % 3600 / 60), Math.floor(d % 60)];
      parts.forEach(function (v, i) { values[i].textContent = String(v).padStart(2, "0"); });
    }
    tick();
    setInterval(tick, 1000);
  }

  document.addEventListener("DOMContentLoaded", function () {
    document.querySelectorAll(".reveal, [data-count]").forEach(function (el) {
      if (io) io.observe(el); else { el.classList.add("visible"); if (el.hasAttribute("data-count")) countUp(el); }
    });
    document.querySelectorAll("[data-countdown]").forEach(countdown);
    var nav = document.querySelector(".nav");
    if (nav) {
      var onScroll = function () { nav.style.background = window.scrollY > 40 ? "rgba(11,15,26,.85)" : ""; };
      window.addEventListener("scroll", onScroll, { passive: true });
      onScroll();
    }
  });
})();
