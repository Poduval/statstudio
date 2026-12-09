// Core glue: navigation, toasts, theme toggle, tabs. Talks to Shiny only
// through Shiny.setInputValue and custom message handlers.
(function () {
  "use strict";

  var S = (window.StatStudio = window.StatStudio || {});

  S.setInput = function (name, value) {
    if (window.Shiny && Shiny.setInputValue) Shiny.setInputValue(name, value, { priority: "event" });
  };

  // Ask Shiny to re-measure outputs after something became visible.
  S.refresh = function () {
    setTimeout(function () { window.dispatchEvent(new Event("resize")); }, 30);
  };

  S.toast = function (message, type) {
    var host = document.querySelector(".toasts");
    if (!host) return;
    var el = document.createElement("div");
    el.className = "toast " + (type || "info");
    el.setAttribute("role", type === "error" ? "alert" : "status");
    el.textContent = message;
    host.appendChild(el);
    var ttl = type === "error" || type === "warn" ? 6500 : 3800;
    setTimeout(function () {
      el.classList.add("is-leaving");
      setTimeout(function () { el.remove(); }, 300);
    }, ttl);
  };

  // Elements carrying data-set-input send their data-value to that input.
  document.addEventListener("click", function (e) {
    var el = e.target.closest("[data-set-input]");
    if (!el || el.disabled) return;
    var ask = el.getAttribute("data-confirm");
    if (ask && !window.confirm(ask)) return;
    S.setInput(el.getAttribute("data-set-input"), el.getAttribute("data-value"));
  });

  // Rows that act as buttons (the Data page column table): Enter or Space click them.
  document.addEventListener("keydown", function (e) {
    if ((e.key !== "Enter" && e.key !== " ") || e.target.tagName !== "TR") return;
    if (!e.target.hasAttribute("data-set-input")) return;
    e.preventDefault();
    e.target.click();
  });

  // Analysis info popup: native <dialog>, opened by [data-info-open="<id>"].
  document.addEventListener("click", function (e) {
    var open = e.target.closest("[data-info-open]");
    if (open) {
      var dlg = document.getElementById(open.getAttribute("data-info-open"));
      if (dlg && dlg.showModal) dlg.showModal();
      return;
    }
    if (e.target.closest("[data-info-close]")) {
      var d = e.target.closest("dialog");
      if (d) d.close();
    } else if (e.target.tagName === "DIALOG" && e.target.classList.contains("info-dialog")) {
      e.target.close(); // click on the backdrop
    }
  });

  // Dropdown menus built on <details>: close on outside click or after a choice.
  document.addEventListener("click", function (e) {
    document.querySelectorAll("details.move-menu[open]").forEach(function (d) {
      if (!d.contains(e.target) || e.target.closest(".menu button, .menu a")) d.removeAttribute("open");
    });
  });

  // Theme toggle
  function syncThemeIcon() {
    var dark = document.documentElement.getAttribute("data-theme") === "dark";
    var btn = document.querySelector(".theme-toggle");
    if (btn) btn.setAttribute("aria-pressed", dark ? "true" : "false");
  }
  document.addEventListener("click", function (e) {
    if (!e.target.closest(".theme-toggle")) return;
    var next = document.documentElement.getAttribute("data-theme") === "dark" ? "light" : "dark";
    document.documentElement.setAttribute("data-theme", next);
    try { localStorage.setItem("studio-theme", next); } catch (err) {}
    syncThemeIcon();
  });

  // Result tabs (pure CSS/JS, no Bootstrap). A tabset with data-key (one per
  // project item) remembers its tab, so redrawing the card keeps the tab.
  var tabMemory = {};
  function showTab(set, id) {
    set.querySelectorAll(".tab-btn").forEach(function (b) { b.classList.toggle("is-active", b.getAttribute("data-tab") === id); });
    set.querySelectorAll(".tab-panel").forEach(function (p) {
      p.classList.toggle("is-active", p.getAttribute("data-tab") === id);
    });
  }
  document.addEventListener("click", function (e) {
    var btn = e.target.closest(".tab-btn");
    if (!btn) return;
    var set = btn.closest(".tabset");
    var id = btn.getAttribute("data-tab");
    showTab(set, id);
    if (set.getAttribute("data-key")) tabMemory[set.getAttribute("data-key")] = id;
    S.refresh();
  });
  function restoreTabs(root) {
    var sets = root.matches && root.matches(".tabset[data-key]") ? [root] : [];
    if (root.querySelectorAll) sets = sets.concat(Array.prototype.slice.call(root.querySelectorAll(".tabset[data-key]")));
    var changed = false;
    sets.forEach(function (set) {
      var id = tabMemory[set.getAttribute("data-key")];
      if (id && set.querySelector('.tab-btn[data-tab="' + id + '"]')) { showTab(set, id); changed = true; }
    });
    if (changed) S.refresh();
  }
  document.addEventListener("DOMContentLoaded", function () {
    var host = document.querySelector(".project .items");
    if (!host || !window.MutationObserver) return;
    new MutationObserver(function (records) {
      records.forEach(function (r) {
        r.addedNodes.forEach(function (n) { if (n.nodeType === 1) restoreTabs(n); });
      });
    }).observe(host, { childList: true, subtree: true });
  });

  // ---- Busy indicator ------------------------------------------------------
  // Shiny announces shiny:busy / shiny:idle. Only a wait longer than 0.4 s is
  // shown, so quick clicks cause no flicker; running an analysis says so.
  var busyTimer = null;
  var busyText = "Working\u2026";
  function showBusy(on) {
    var root = document.querySelector(".studio-root");
    var label = document.querySelector(".busy-label");
    if (!root || !label) return;
    if (on) label.textContent = busyText;
    root.classList.toggle("is-busy", on);
    if (!on) busyText = "Working\u2026";
  }
  // Preview / Save to project of a wizard run the analysis
  document.addEventListener("click", function (e) {
    if (e.target.closest('.wizard button[id$="-preview"], .wizard button[id$="-save"]')) busyText = "Running the analysis\u2026";
  }, true);
  document.addEventListener("DOMContentLoaded", function () {
    if (!window.jQuery) return;
    var $d = window.jQuery(document);
    $d.on("shiny:busy", function () {
      clearTimeout(busyTimer);
      busyTimer = setTimeout(function () { showBusy(true); }, 400);
    });
    $d.on("shiny:idle shiny:disconnected", function () {
      clearTimeout(busyTimer);
      showBusy(false);
    });
  });

  // ---- URL and history -----------------------------------------------------
  // The address shows the current view (#/project). The server still decides
  // which view is shown (studio.js only asks); back/forward ask again, and the
  // address is corrected when the server refuses.
  var current = "landing";
  var titles = { landing: "Home", "new": "New project", datasets: "Data library", dataset: "Data set",
                 overview: "Data", project: "Analyses", report: "Report" };
  var projectViews = ["overview", "project", "report"];

  function hashView() {
    var m = /^#\/?([a-z0-9-]+)$/.exec(window.location.hash || "");
    return m ? m[1] : "landing";
  }

  function isProjectView(v) { return projectViews.indexOf(v) !== -1 || v.indexOf("wiz-") === 0; }

  function setTitle(view) {
    var el = document.querySelector('.view[data-view="' + view + '"] .wiz-title h1');
    var label = el ? el.firstChild.textContent.trim() : (titles[view] || "");
    document.title = label ? label + " \u00b7 STATS Studio" : "STATS Studio";
  }

  // push an entry when the server moved to a new view (not for back/forward)
  function syncUrl(view) {
    if (!(window.history && history.pushState)) return;
    if (history.state && history.state.view === view) return;
    history.pushState({ view: view }, "", "#/" + view);
  }

  // after asking for `want`, make the address match what is really shown
  function verifyUrl(want, delay) {
    setTimeout(function () {
      if (current !== want && history.replaceState) history.replaceState({ view: current }, "", "#/" + current);
    }, delay);
  }

  window.addEventListener("popstate", function (e) {
    var want = (e.state && e.state.view) || hashView();
    if (want === current) return;
    S.setInput("studio_nav", want);
    verifyUrl(want, 800);
  });

  function whenConnected(fn) {
    var app = window.Shiny && Shiny.shinyapp;
    if (app && app.isConnected && app.isConnected()) { fn(); return; }
    if (window.jQuery) window.jQuery(document).one("shiny:connected", fn);
    else document.addEventListener("shiny:connected", fn, { once: true });
  }

  // a reload on #/report etc.: ask for the project that was open (see studio:project)
  function restoreFromUrl(want) {
    if (want === "landing") return;
    if (want === "new" || want === "datasets") { S.setInput("studio_nav", want); return; }
    if (!isProjectView(want)) return;
    var id = null;
    try { id = localStorage.getItem("studio-last-project"); } catch (err) {}
    if (id) S.setInput("studio_resume", { id: id, view: want });
    verifyUrl(want, 2500);
  }

  function showView(view) {
    current = view;
    setTitle(view);
    document.querySelectorAll(".view").forEach(function (v) {
      v.classList.toggle("is-active", v.getAttribute("data-view") === view);
    });
    var analyses = view === "project" || view.indexOf("wiz-") === 0;
    var inProject = analyses || view === "overview" || view === "report";
    var root = document.querySelector(".studio-root");
    if (root) root.setAttribute("data-section", inProject ? "project" : "app");
    document.querySelectorAll(".crumb").forEach(function (c) {
      var target = c.getAttribute("data-view-btn");
      var on = target === view || (target === "project" && analyses) || (target === "datasets" && view === "dataset");
      c.classList.toggle("is-active", on);
      if (on) c.setAttribute("aria-current", "page"); else c.removeAttribute("aria-current");
    });
    window.scrollTo(0, 0);
    S.refresh();
  }

  // Code dialog: shows R code with a copy-to-clipboard icon.
  function copyText(text) {
    if (navigator.clipboard && window.isSecureContext) {
      return navigator.clipboard.writeText(text).catch(function () { return copyFallback(text); });
    }
    return copyFallback(text);
  }

  function copyFallback(text) {
    return new Promise(function (resolve, reject) {
      var ta = document.createElement("textarea");
      ta.value = text; ta.style.position = "fixed"; ta.style.opacity = "0";
      document.body.appendChild(ta); ta.select();
      var ok = false;
      try { ok = document.execCommand("copy"); } catch (e) { ok = false; }
      ta.remove();
      if (ok) resolve(); else reject(new Error("copy failed"));
    });
  }

  // ---- R code viewer: sections, chapters and analyses, highlighted --------
  function esc(t) { return t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;"); }

  var TOKEN = /(#.*$)|("(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*')|(\b\d+\.?\d*(?:[eE][+-]?\d+)?\b)|(\b(?:function|if|else|for|while|repeat|break|next|TRUE|FALSE|NULL|NA|NA_real_|NA_integer_|NA_character_|Inf)\b)|(`[^`]*`|[A-Za-z.][\w.]*(?=\())/g;

  function highlightLine(line) {
    var out = "", last = 0, m;
    TOKEN.lastIndex = 0;
    while ((m = TOKEN.exec(line)) !== null) {
      out += esc(line.slice(last, m.index));
      var cls = m[1] ? "c" : m[2] ? "s" : m[3] ? "n" : m[4] ? "k" : "f";
      out += '<span class="tok-' + cls + '">' + esc(m[0]) + "</span>";
      last = m.index + m[0].length;
    }
    return out + esc(line.slice(last));
  }

  // Highlighted HTML of a block of lines; embedded raw strings (the data) stay plain.
  function highlightLines(lines) {
    var raw = null;
    return lines.map(function (line) {
      if (raw !== null) {
        if (line.indexOf(raw) !== -1) { raw = null; return highlightLine(line); }
        return esc(line);
      }
      var st = /r"(-*)\(/.exec(line);
      if (st && line.indexOf(")" + st[1] + '"', st.index) === -1) {
        raw = ")" + st[1] + '"';
        return esc(line);
      }
      return highlightLine(line);
    }).join("\n");
  }

  // Split the script at its banners: rule, "# TITLE", rule ("=" sections/chapters, "-" analyses).
  function parseCode(code) {
    var lines = code.replace(/\n$/, "").split("\n");
    var root = { level: 0, title: "", lines: [], kids: [] };
    var cur = root, chapter = null;
    var rule = /^# (=|-)\1{20,}$/;
    for (var i = 0; i < lines.length; i++) {
      var r = rule.exec(lines[i]);
      if (r && i + 2 < lines.length && /^# \S/.test(lines[i + 1]) && lines[i + 2] === lines[i]) {
        var title = lines[i + 1].slice(2);
        var kind = (/^(SECTION|CHAPTER|ANALYSIS)(?: [\d.]+)?:\s*/.exec(title) || [null, "SECTION"])[1];
        var node = { level: r[1] === "=" ? 1 : 2, kind: kind.toLowerCase(), lines: [], kids: [],
                     title: title };
        if (node.level === 1) { root.kids.push(node); chapter = node.kind === "chapter" ? node : null; }
        else (chapter || root).kids.push(node);
        cur = node;
        i += 2;
        continue;
      }
      cur.lines.push(lines[i]);
    }
    return root;
  }

  function trimBlank(lines) {
    var a = 0, b = lines.length;
    while (a < b && !lines[a].trim()) a++;
    while (b > a && !lines[b - 1].trim()) b--;
    return lines.slice(a, b);
  }

  function nodeText(n) {
    return trimBlank(n.lines).concat(n.kids.map(nodeText)).join("\n\n");
  }

  var COPY_SVG = '<svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="1.8" ' +
    'stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="8" y="8" width="12" height="12" rx="2"/>' +
    '<path d="M16 8V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h2"/></svg>';

  function copyWithToast(text, msg) {
    copyText(text).then(
      function () { S.toast(msg, "success"); },
      function () { S.toast("Could not copy. Select the code and copy it manually.", "error"); });
  }

  function renderNode(n, toc, idPrefix, counter) {
    var id = idPrefix + (counter.n++);
    var sec = document.createElement("details");
    sec.className = "code-sec code-sec-" + n.kind;
    sec.id = id;
    sec.open = !/^SECTION: (Data|Column types)$/.test(n.title);
    var sum = document.createElement("summary");
    var label = n.title.replace(/^(SECTION|CHAPTER|ANALYSIS)(?= [\d.]+:|:)\s*/, "");
    var tag = n.kind === "section" ? "Section" : n.kind === "chapter" ? "Chapter" : "Analysis";
    var m = /^(?:\w+)\s+([\d.]+):\s*(.*)$/.exec(n.title);
    sum.innerHTML = '<span class="code-tag">' + tag + (m ? " " + esc(m[1]) : "") + '</span>' +
      '<span class="code-sec-title"></span>' +
      '<button type="button" class="code-sec-copy" title="Copy this part" aria-label="Copy this part">' + COPY_SVG + '</button>';
    sum.querySelector(".code-sec-title").textContent = m ? m[2] : label.replace(/^:\s*/, "");
    sum.querySelector(".code-sec-copy").addEventListener("click", function (e) {
      e.preventDefault(); e.stopPropagation();
      copyWithToast(nodeText(n), "Copied: " + sum.querySelector(".code-sec-title").textContent);
    });
    sec.appendChild(sum);
    var own = trimBlank(n.lines);
    if (own.length) {
      var pre = document.createElement("pre");
      pre.className = "code-body";
      pre.innerHTML = "<code>" + highlightLines(own) + "</code>";
      sec.appendChild(pre);
    }
    var ttl = sum.querySelector(".code-sec-title").textContent;
    var item = { id: id, level: n.level, kind: n.kind, tag: tag + (m ? " " + m[1] : ""), title: ttl,
                 same: m && ttl === tag + " " + m[1] };
    toc.push(item);
    n.kids.forEach(function (k) { sec.appendChild(renderNode(k, toc, idPrefix, counter)); });
    return sec;
  }

  S.showCode = function (title, code) {
    var old = document.querySelector(".code-dialog");
    if (old) old.remove();
    var wrap = document.createElement("div");
    wrap.className = "code-dialog";
    wrap.innerHTML =
      '<div class="code-panel" role="dialog" aria-modal="true" aria-label="R code">' +
      '<div class="code-head"><h3></h3><span class="code-actions">' +
      '<button type="button" class="code-text-btn code-fold" aria-label="Collapse all parts">Collapse all</button>' +
      '<button type="button" class="icon-btn code-copy" title="Copy all code" aria-label="Copy all code">' + COPY_SVG.replace(/16/g, "18") + '</button>' +
      '<button type="button" class="icon-btn code-close" title="Close" aria-label="Close">×</button>' +
      '</span></div><div class="code-main"><nav class="code-toc" aria-label="Outline"></nav>' +
      '<div class="code-scroll"></div></div></div>';
    wrap.querySelector("h3").textContent = title;

    var root = parseCode(code), toc = [], counter = { n: 0 };
    var scroll = wrap.querySelector(".code-scroll");
    var head = trimBlank(root.lines);
    if (head.length) {
      var intro = document.createElement("pre");
      intro.className = "code-body code-intro";
      intro.innerHTML = "<code>" + highlightLines(head) + "</code>";
      scroll.appendChild(intro);
    }
    root.kids.forEach(function (k) { scroll.appendChild(renderNode(k, toc, "code-part-", counter)); });
    if (!root.kids.length && !head.length) {
      var plain = document.createElement("pre");
      plain.className = "code-body"; plain.textContent = code; scroll.appendChild(plain);
    }

    var nav = wrap.querySelector(".code-toc");
    if (toc.length > 1) {
      toc.forEach(function (t) {
        var a = document.createElement("a");
        a.href = "#" + t.id;
        a.className = "code-toc-" + t.kind + (t.level === 2 ? " is-sub" : "");
        a.textContent = t.same ? t.tag : t.tag + ": " + t.title;
        a.title = a.textContent;
        a.addEventListener("click", function (e) {
          e.preventDefault();
          var el = wrap.querySelector("#" + t.id);
          for (var p = el; p && p !== scroll; p = p.parentElement) if (p.tagName === "DETAILS") p.open = true;
          el.scrollIntoView({ block: "start", behavior: "smooth" });
        });
        nav.appendChild(a);
      });
    } else {
      nav.remove();
      wrap.querySelector(".code-main").classList.add("no-toc");
    }

    var folded = false;
    wrap.querySelector(".code-fold").addEventListener("click", function (e) {
      folded = !folded;
      wrap.querySelectorAll("details.code-sec").forEach(function (d) { d.open = !folded; });
      e.currentTarget.textContent = folded ? "Expand all" : "Collapse all";
      e.currentTarget.setAttribute("aria-label", folded ? "Expand all parts" : "Collapse all parts");
    });
    function close() { wrap.remove(); document.removeEventListener("keydown", onKey); }
    function onKey(e) { if (e.key === "Escape") close(); }
    wrap.addEventListener("click", function (e) { if (e.target === wrap) close(); });
    wrap.querySelector(".code-close").addEventListener("click", close);
    wrap.querySelector(".code-copy").addEventListener("click", function () {
      copyWithToast(code, "R code copied to the clipboard.");
    });
    document.addEventListener("keydown", onKey);
    document.body.appendChild(wrap);
    wrap.querySelector(".code-copy").focus();
  };

  function register() {
    Shiny.addCustomMessageHandler("studio:code", function (m) { S.showCode(m.title, m.code); });
    Shiny.addCustomMessageHandler("studio:view", function (m) { showView(m.view); syncUrl(m.view); });
    Shiny.addCustomMessageHandler("studio:project", function (m) {
      try { if (m.id) localStorage.setItem("studio-last-project", m.id); } catch (err) {}
    });
    Shiny.addCustomMessageHandler("studio:reset", function (_m) {
      document.dispatchEvent(new CustomEvent("studio:reset"));
    });
    Shiny.addCustomMessageHandler("studio:toast", function (m) { S.toast(m.message, m.type); });
  }

  document.addEventListener("DOMContentLoaded", function () {
    syncThemeIcon();
    var wanted = hashView();
    showView("landing");
    if (window.history && history.replaceState) history.replaceState({ view: "landing" }, "", "#/landing");
    if (window.Shiny && Shiny.addCustomMessageHandler) register();
    else document.addEventListener("shiny:connected", register, { once: true });
    whenConnected(function () { restoreFromUrl(wanted); });
  });
})();
