// Analysis picker: search + category filter over the rows of #analysis-picker.
// Filtering is client side. A chosen row sends studio_nav (studio.js) and this
// file closes the dialog. The dialog opens through [data-info-open] (studio.js).
(function () {
  "use strict";

  var dlg = null;
  var cat = "all";

  function parts() {
    dlg = dlg || document.getElementById("analysis-picker");
    if (!dlg) return null;
    return {
      search: dlg.querySelector(".picker-search"),
      rows: Array.prototype.slice.call(dlg.querySelectorAll(".picker-row")),
      chips: dlg.querySelectorAll(".chip-filter"),
      empty: dlg.querySelector(".picker-empty"),
      count: dlg.querySelector(".picker-count"),
      hint: dlg.querySelector(".picker-hint")
    };
  }

  function visibleRows(p) {
    return p.rows.filter(function (r) { return !r.hidden; });
  }

  function apply() {
    var p = parts();
    if (!p) return;
    var words = p.search.value.trim().toLowerCase().split(/\s+/).filter(Boolean);
    var shown = 0;
    p.rows.forEach(function (r) {
      var cats = (r.getAttribute("data-cats") || "").split(" ");
      var text = r.getAttribute("data-text") || "";
      var ok = (cat === "all" || cats.indexOf(cat) !== -1) &&
               words.every(function (w) { return text.indexOf(w) !== -1; });
      r.hidden = !ok;
      if (ok) shown++;
    });
    p.chips.forEach(function (c) {
      var on = c.getAttribute("data-picker-cat") === cat;
      c.classList.toggle("is-active", on);
      c.setAttribute("aria-pressed", on ? "true" : "false");
      if (on) p.hint.textContent = c.getAttribute("data-hint") || "";
    });
    p.empty.hidden = shown !== 0;
    p.count.textContent = shown === p.rows.length
      ? p.rows.length + (p.rows.length === 1 ? " analysis" : " analyses")
      : shown + " of " + p.rows.length + " analyses";
  }

  function reset() {
    var p = parts();
    if (!p) return;
    cat = "all";
    p.search.value = "";
    apply();
  }

  // opening: start from a clean list and put the cursor in the search box
  document.addEventListener("click", function (e) {
    var open = e.target.closest('[data-info-open="analysis-picker"]');
    if (open) {
      reset();
      setTimeout(function () { var p = parts(); if (p) p.search.focus(); }, 0);
      return;
    }
    if (!dlg || !dlg.open) return;
    var chip = e.target.closest(".chip-filter");
    if (chip && dlg.contains(chip)) {
      cat = chip.getAttribute("data-picker-cat");
      apply();
    } else if (e.target.closest(".picker-clear")) {
      reset();
      parts().search.focus();
    } else if (e.target.closest(".picker-row")) {
      dlg.close(); // studio.js has already sent the navigation request
    }
  });

  document.addEventListener("input", function (e) {
    if (e.target.classList && e.target.classList.contains("picker-search")) apply();
  });

  // keyboard: Enter picks the first match; arrows move through the list
  document.addEventListener("keydown", function (e) {
    if (!dlg || !dlg.open || !dlg.contains(e.target)) return;
    var p = parts();
    var rows = visibleRows(p);
    var inSearch = e.target === p.search;
    var idx = rows.indexOf(e.target);
    if (e.key === "Enter" && inSearch && rows.length) {
      e.preventDefault();
      rows[0].click();
    } else if (e.key === "ArrowDown" && (inSearch || idx !== -1)) {
      e.preventDefault();
      var next = rows[idx + 1];
      if (next) next.focus();
    } else if (e.key === "ArrowUp" && idx !== -1) {
      e.preventDefault();
      if (idx === 0) p.search.focus(); else rows[idx - 1].focus();
    }
  });

  document.addEventListener("DOMContentLoaded", apply);
})();
