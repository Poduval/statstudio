// Project page: drag-and-drop ordering of the chapter outline, and
// double-click to rename. Sends the new order of chapter ids to the input
// named by the list's data-reorder-input; the server renumbers.
(function () {
  "use strict";

  var S = window.StatStudio || {};
  var dragged = null;

  function clearMarks(list) {
    list.querySelectorAll(".drop-before, .drop-after").forEach(function (el) {
      el.classList.remove("drop-before", "drop-after");
    });
  }

  document.addEventListener("dragstart", function (e) {
    var item = e.target.closest && e.target.closest(".outline-list .outline-item");
    if (!item) return;
    dragged = item;
    item.classList.add("is-dragging");
    e.dataTransfer.effectAllowed = "move";
    e.dataTransfer.setData("text/plain", item.getAttribute("data-chapter-id"));
  });

  document.addEventListener("dragover", function (e) {
    var item = e.target.closest && e.target.closest(".outline-list .outline-item");
    if (!dragged || !item || item === dragged) return;
    e.preventDefault();
    var list = item.parentNode, box = item.getBoundingClientRect();
    clearMarks(list);
    item.classList.add(e.clientY < box.top + box.height / 2 ? "drop-before" : "drop-after");
  });

  document.addEventListener("drop", function (e) {
    var item = e.target.closest && e.target.closest(".outline-list .outline-item");
    if (!dragged || !item || item === dragged) return;
    e.preventDefault();
    var list = item.parentNode, before = item.classList.contains("drop-before");
    clearMarks(list);
    list.insertBefore(dragged, before ? item : item.nextSibling);
    var ids = Array.prototype.map.call(list.querySelectorAll(".outline-item"), function (el) {
      return el.getAttribute("data-chapter-id");
    });
    S.setInput && S.setInput(list.getAttribute("data-reorder-input"), ids);
  });

  document.addEventListener("dragend", function () {
    if (dragged) {
      dragged.classList.remove("is-dragging");
      clearMarks(dragged.parentNode || document);
    }
    dragged = null;
  });

  // Double-click a chapter in the outline: select it and edit its title.
  document.addEventListener("dblclick", function (e) {
    if (!e.target.closest(".outline-list .outline-item")) return;
    setTimeout(function () {
      var input = document.querySelector(".chapter-title input");
      if (input) { input.focus(); input.select(); }
    }, 250);
  });

  // Analyses that are not computed yet show a placeholder (.item-pending). When
  // one comes near the viewport its id is sent to the input in data-lazy-input,
  // batched, and the server computes it. The cards are drawn by Shiny later on,
  // so a MutationObserver finds the placeholders.
  if ("IntersectionObserver" in window && "MutationObserver" in window) {
    var queue = {}, timer = null;
    var flush = function () {
      timer = null;
      Object.keys(queue).forEach(function (input) {
        S.setInput && S.setInput(input, queue[input]);
      });
      queue = {};
    };
    var io = new IntersectionObserver(function (entries) {
      entries.forEach(function (en) {
        if (!en.isIntersecting) return;
        io.unobserve(en.target);
        var input = en.target.getAttribute("data-lazy-input");
        (queue[input] = queue[input] || []).push(en.target.getAttribute("data-lazy-id"));
      });
      if (!timer && Object.keys(queue).length) timer = setTimeout(flush, 60);
    }, { rootMargin: "300px 0px" });
    var watch = function (root) {
      if (root.nodeType !== 1) return;
      if (root.matches && root.matches(".item-pending")) io.observe(root);
      root.querySelectorAll && root.querySelectorAll(".item-pending").forEach(function (el) { io.observe(el); });
    };
    new MutationObserver(function (muts) {
      muts.forEach(function (m) { m.addedNodes.forEach(watch); });
    }).observe(document.body, { childList: true, subtree: true });
    watch(document.body);
  }

  // ---- analysis cards: the arrow folds a card to its title and result line.
  // A card is drawn again when its settings change, so folded ids are kept. ----
  var folded = new Set();
  function applyFold(card) {
    var id = card.getAttribute("data-item");
    var on = folded.has(id);
    card.classList.toggle("is-collapsed", on);
    var btn = card.querySelector(".item-toggle");
    if (btn) btn.setAttribute("aria-expanded", on ? "false" : "true");
  }
  document.addEventListener("click", function (e) {
    var btn = e.target.closest(".item-toggle");
    if (!btn) return;
    var card = btn.closest(".item-card");
    var id = card.getAttribute("data-item");
    if (folded.has(id)) folded["delete"](id); else folded.add(id);
    applyFold(card);
  });
  new MutationObserver(function (muts) {
    muts.forEach(function (m) {
      m.addedNodes.forEach(function (n) {
        if (n.nodeType !== 1) return;
        if (n.matches && n.matches(".item-card[data-item]")) applyFold(n);
        else if (n.querySelectorAll) n.querySelectorAll(".item-card[data-item]").forEach(applyFold);
      });
    });
  }).observe(document.body, { childList: true, subtree: true });
})();
