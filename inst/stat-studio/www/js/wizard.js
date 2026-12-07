// Wizard behaviour: variable search, plot options toggle.
(function () {
  "use strict";
  var S = window.StatStudio;

  function register() {
    Shiny.addCustomMessageHandler("studio:scroll-to", function (m) {
      var el = document.getElementById(m.id);
      if (el) el.scrollIntoView({ behavior: "smooth", block: "start" });
    });
  }
  document.addEventListener("DOMContentLoaded", function () {
    if (window.Shiny && Shiny.addCustomMessageHandler) register();
    else document.addEventListener("shiny:connected", register, { once: true });
  });

  // a fresh visit starts with an empty variable search
  document.addEventListener("studio:reset", function () {
    document.querySelectorAll(".wizard .var-search").forEach(function (q) { q.value = ""; });
  });

  // [data-open-details="<id>"] opens that <details> (the plot options) and scrolls to it;
  // sliders inside measure themselves again once they are visible.
  document.addEventListener("click", function (e) {
    var btn = e.target.closest("[data-open-details]");
    if (!btn) return;
    var d = document.getElementById(btn.getAttribute("data-open-details"));
    if (!d) return;
    d.open = true;
    d.scrollIntoView({ behavior: "smooth", block: "nearest" });
  });
  document.addEventListener("toggle", function (e) {
    if (e.target.classList && e.target.classList.contains("plot-options-card")) S.refresh();
  }, true);

  document.addEventListener("input", function (e) {
    var box = e.target.closest(".var-search");
    if (!box) return;
    var q = box.value.trim().toLowerCase();
    box.closest(".data-pane").querySelectorAll(".chip-list .chip").forEach(function (c) {
      var name = (c.getAttribute("data-var") || "").toLowerCase();
      c.classList.toggle("is-hidden", q !== "" && name.indexOf(q) === -1);
    });
  });

})();
