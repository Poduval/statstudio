/* Home page: gallery filter chips and the floating three-dot project menu. */
(function () {
  "use strict";

  // ---- gallery filter: show the cards of one group, or all ----
  document.addEventListener("click", function (e) {
    var chip = e.target.closest(".gallery .chip");
    if (!chip) return;
    var gallery = chip.closest(".gallery");
    var id = chip.getAttribute("data-filter");
    gallery.querySelectorAll(".chip").forEach(function (c) {
      var on = c === chip;
      c.classList.toggle("is-on", on);
      c.setAttribute("aria-pressed", on ? "true" : "false");
    });
    var shown = 0;
    gallery.querySelectorAll(".cap").forEach(function (card) {
      var hit = id === "all" || (card.getAttribute("data-cat") || "").split(" ").indexOf(id) >= 0;
      card.hidden = !hit;
      if (hit) shown++;
    });
    var empty = gallery.querySelector(".gallery-empty");
    if (empty) empty.hidden = shown > 0;
    var scroller = gallery.querySelector(".gallery-scroll");
    if (scroller) scroller.scrollTop = 0;
  });

  // ---- project menu: placed with fixed coordinates so the scrolling project
  // list does not clip it; opens upwards when there is no room below ----
  function place(details) {
    var menu = details.querySelector(".menu");
    var btn = details.querySelector("summary");
    if (!menu || !btn) return;
    var r = btn.getBoundingClientRect();
    var h = menu.offsetHeight;
    var below = r.bottom + 4 + h <= window.innerHeight - 8;
    menu.style.left = Math.max(8, r.right - menu.offsetWidth) + "px";
    menu.style.top = Math.max(8, below ? r.bottom + 4 : r.top - h - 4) + "px";
  }
  document.addEventListener("toggle", function (e) {
    if (e.target.matches && e.target.matches("details.proj-menu[open]")) place(e.target);
  }, true);
  function closeMenus() {
    document.querySelectorAll("details.proj-menu[open]").forEach(function (d) { d.removeAttribute("open"); });
  }
  window.addEventListener("resize", closeMenus);
  document.addEventListener("scroll", function (e) {
    if (e.target.closest && e.target.closest(".menu")) return;
    closeMenus();
  }, true);
  document.addEventListener("keydown", function (e) { if (e.key === "Escape") closeMenus(); });
})();
