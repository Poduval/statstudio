// help_tip(): places the popover next to its (i) button. The browser's popover
// handles opening, Esc and outside clicks; browsers without it get a small
// class-based fallback.
(function () {
  "use strict";

  var native = typeof HTMLElement !== "undefined" && Object.prototype.hasOwnProperty.call(HTMLElement.prototype, "popover");

  function place(pop, btn) {
    var b = btn.getBoundingClientRect();
    var w = pop.offsetWidth, h = pop.offsetHeight, gap = 8;
    var left = Math.min(Math.max(8, b.left + b.width / 2 - w / 2), window.innerWidth - w - 8);
    var top = b.bottom + gap;
    if (top + h > window.innerHeight - 8 && b.top - gap - h > 8) top = b.top - gap - h;
    pop.style.left = Math.round(left) + "px";
    pop.style.top = Math.round(Math.max(8, top)) + "px";
  }

  function invoker(pop) {
    return document.querySelector('.help-tip[popovertarget="' + pop.id + '"]');
  }

  // native popover: position once it is shown (so its size is known)
  document.addEventListener("toggle", function (e) {
    var pop = e.target;
    if (!pop.classList || !pop.classList.contains("help-pop") || e.newState !== "open") return;
    var btn = invoker(pop);
    if (btn) place(pop, btn);
  }, true);

  function closeAll(except) {
    document.querySelectorAll(".help-pop.is-open").forEach(function (p) { if (p !== except) p.classList.remove("is-open"); });
  }

  if (!native) {
    document.addEventListener("click", function (e) {
      var btn = e.target.closest(".help-tip");
      if (!btn) { if (!e.target.closest(".help-pop")) closeAll(null); return; }
      var pop = document.getElementById(btn.getAttribute("popovertarget"));
      if (!pop) return;
      closeAll(pop);
      pop.classList.toggle("is-open");
      if (pop.classList.contains("is-open")) place(pop, btn);
    });
    document.addEventListener("keydown", function (e) { if (e.key === "Escape") closeAll(null); });
  }

  // a popover would drift away from its button when the page scrolls or resizes
  function dismiss() {
    document.querySelectorAll(".help-pop").forEach(function (p) {
      if (native && p.matches(":popover-open")) p.hidePopover();
      p.classList.remove("is-open");
    });
  }
  window.addEventListener("resize", dismiss);
  window.addEventListener("scroll", dismiss, true);
})();
