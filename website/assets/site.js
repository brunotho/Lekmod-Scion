// Page search (the field in the header searches the page shown; kept in the URL as ?q=), the sidebar contents with the
// "you are here" marker, the phone sidebar toggle, download links and the policy tree panels.
// Without JavaScript every page still shows everything.
(function () {
  "use strict";

  var $ = function (sel, root) { return (root || document).querySelector(sel); };
  var $$ = function (sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); };
  var main = $("main.content");

  // --- Search ------------------------------------------------------------------------------------
  var searchToggle = $(".search-toggle"), searchBox = $(".header-search"), search = $("#site-search");
  // phones: the magnifier opens the field below the header
  var setSearchOpen = function (open) {
    if (!searchBox) return;
    searchBox.classList.toggle("open", open);
    if (searchToggle) searchToggle.setAttribute("aria-expanded", open ? "true" : "false");
  };
  if (search && main) {
    var items = $$("[data-search]", main);
    var apply = function () {
      var words = search.value.toLowerCase().split(/\s+/).filter(Boolean);
      var any = false;
      items.forEach(function (it) {
        var text = it.dataset.search;
        it.hidden = !words.every(function (w) { return text.indexOf(w) >= 0; });
        if (!it.hidden) any = true;
      });
      // hide subsections and sections that have nothing left (the intro always stays)
      $$(".subsection", main).forEach(function (s) {
        s.hidden = $$("[data-search]", s).length > 0 && $$("[data-search]", s).every(function (x) { return x.hidden; });
      });
      $$(".group", main).forEach(function (g) {
        var inner = $$("[data-search]", g);
        var shown = inner.filter(function (x) { return !x.hidden; }).length;
        g.hidden = inner.length > 0 && shown === 0;
        var count = $('[data-count-for="' + g.dataset.section + '"]');
        if (count) count.textContent = $$("article.card", g).filter(function (x) { return !x.hidden && !x.closest("[hidden]"); }).length;
      });
      $$("[data-section-link]").forEach(function (a) {
        var target = document.getElementById(a.dataset.sectionLink);
        a.parentNode.hidden = !!(target && (target.hidden || target.closest("[hidden]")));
      });
      var none = $("#no-results");
      if (none) none.hidden = any || !words.length;
      var p = new URLSearchParams(location.search);
      if (search.value.trim()) p.set("q", search.value.trim()); else p.delete("q");
      var qs = p.toString();
      history.replaceState(null, "", location.pathname + (qs ? "?" + qs : "") + location.hash);
      updateActive();
    };
    search.addEventListener("input", apply);
    var start = new URLSearchParams(location.search).get("q");
    if (start) {
      search.value = start;
      setSearchOpen(true);
      apply();
    }
    if (searchToggle) {
      searchToggle.addEventListener("click", function () {
        var open = !searchBox.classList.contains("open");
        setSearchOpen(open);
        if (open) { search.focus(); } else if (search.value) { search.value = ""; apply(); }
      });
    }
    search.addEventListener("keydown", function (e) {
      if (e.key === "Escape") { search.value = ""; apply(); setSearchOpen(false); search.blur(); }
    });
    // "/" opens the search, as on most sites
    document.addEventListener("keydown", function (e) {
      if (e.key === "/" && document.activeElement !== search && !/input|textarea|select/i.test(document.activeElement.tagName)) {
        e.preventDefault();
        setSearchOpen(true);
        search.focus();
      }
    });
  }

  // --- History page: compare two versions, filter by topic, search (all kept in the URL) ---------------
  var controls = $("#controls");
  if (controls) {
    var fromSel = $("#from"), toSel = $("#to"), hsearch = $("#history-search"), clear = $("#clear");
    var tagButtons = $$(".tag", controls);
    var cards = $$("#history article.card");
    var defaults = { from: fromSel.value, to: toSel.value };
    var p0 = new URLSearchParams(location.search);
    if (p0.get("from") !== null && $('option[value="' + p0.get("from") + '"]', fromSel)) fromSel.value = p0.get("from");
    if (p0.get("to") !== null && $('option[value="' + p0.get("to") + '"]', toSel)) toSel.value = p0.get("to");
    hsearch.value = p0.get("q") || "";
    var startTags = (p0.get("tags") || "").split(",").filter(Boolean);
    tagButtons.forEach(function (b) { b.setAttribute("aria-pressed", startTags.indexOf(b.dataset.tag) >= 0 ? "true" : "false"); });
    var selectedTags = function () {
      return tagButtons.filter(function (b) { return b.getAttribute("aria-pressed") === "true"; }).map(function (b) { return b.dataset.tag; });
    };
    var applyHistory = function () {
      var from = parseInt(fromSel.value, 10), to = parseInt(toSel.value, 10);
      if (from >= to) { from = to - 1; }
      var tags = selectedTags();
      var words = hsearch.value.toLowerCase().split(/\s+/).filter(Boolean);
      var any = false;
      cards.forEach(function (card) {
        var visible = 0;
        $$(".entry", card).forEach(function (e) {
          var r = parseInt(e.dataset.release, 10);
          e.hidden = !(r > from && r <= to);
          if (!e.hidden) visible++;
        });
        var cardTags = card.dataset.tags.split("|");
        var tagOk = tags.length === 0 || tags.some(function (t) { return cardTags.indexOf(t) >= 0; });
        var text = card.dataset.search;
        var searchOk = words.every(function (w) { return text.indexOf(w) >= 0; });
        card.hidden = !(visible > 0 && tagOk && searchOk);
        card.classList.toggle("multi", visible > 1);
        if (!card.hidden) any = true;
      });
      $$("#history .subsection").forEach(function (m) { m.hidden = $$(".card", m).every(function (c) { return c.hidden; }); });
      $$("#history .group").forEach(function (g) {
        var n = $$(".card", g).filter(function (c) { return !c.hidden; }).length;
        g.hidden = n === 0;
        var count = $('[data-count-for="' + g.dataset.section + '"]');
        if (count) { count.textContent = n; count.parentNode.parentNode.hidden = n === 0; }
      });
      $("#no-results").hidden = any;
      clear.hidden = !(tags.length || words.length);
      var p = new URLSearchParams();
      if (fromSel.value !== defaults.from) p.set("from", fromSel.value);
      if (toSel.value !== defaults.to) p.set("to", toSel.value);
      if (hsearch.value.trim()) p.set("q", hsearch.value.trim());
      if (tags.length) p.set("tags", tags.join(","));
      var qs = p.toString();
      history.replaceState(null, "", location.pathname + (qs ? "?" + qs : "") + location.hash);
      updateActive();
    };
    tagButtons.forEach(function (b) {
      b.addEventListener("click", function () {
        b.setAttribute("aria-pressed", b.getAttribute("aria-pressed") === "true" ? "false" : "true");
        applyHistory();
      });
    });
    [fromSel, toSel].forEach(function (s) { s.addEventListener("change", applyHistory); });
    hsearch.addEventListener("input", applyHistory);
    clear.addEventListener("click", function () {
      hsearch.value = "";
      tagButtons.forEach(function (b) { b.setAttribute("aria-pressed", "false"); });
      applyHistory();
    });
    applyHistory();
  }

  // --- Sidebar contents: the section and subsection in view are marked, the current section's list is open --
  var lastTop = null;
  var pinned = null;
  function pinFromHash() {
    var id = decodeURIComponent(location.hash.slice(1));
    pinned = id ? document.getElementById(id) : null;
    if (pinned && !pinned.hasAttribute("data-section")) pinned = null;
  }
  window.addEventListener("hashchange", function () { pinFromHash(); updateActive(); });
  ["wheel", "touchmove", "keydown", "mousedown"].forEach(function (ev) {
    window.addEventListener(ev, function (e) {
      if (ev === "mousedown" && e.target.closest && e.target.closest("a")) return;   // clicking an entry pins it
      pinned = null;
    }, { passive: true });
  });
  pinFromHash();
  function updateActive() {
    var sections = $$("[data-section]").filter(function (s) { return !s.hidden && s.offsetParent !== null; });
    if (!sections.length) return;
    var line = (parseInt(getComputedStyle(document.documentElement).getPropertyValue("--header-h"), 10) || 56) + 32;
    // in the last screen of the page the line slides down to the bottom edge, so the last sections (which can't
    // scroll up to the header) are marked one by one in order instead of all at once at the very bottom
    var de = document.documentElement, vh = window.innerHeight;
    var left = de.scrollHeight - (window.scrollY + vh), range = Math.min(vh, de.scrollHeight - vh);
    if (range > 0 && left < range) line += (vh - line) * Math.min(1, Math.max(0, 1 - left / range));
    var current = null;
    sections.forEach(function (s) { if (s.getBoundingClientRect().top <= line) current = s; });
    // a section jumped to from the contents stays marked while it is on screen, until you scroll yourself
    if (pinned) {
      var r = pinned.getBoundingClientRect();
      if (r.top < vh && r.bottom > 0) current = pinned; else pinned = null;
    }
    if (!current) current = sections[0];
    var top = current.dataset.parent || current.dataset.section;
    $$("[data-section-link]").forEach(function (a) {
      var id = a.dataset.sectionLink;
      a.classList.toggle("active", id === current.dataset.section);
      a.classList.toggle("active-parent", id === top && id !== current.dataset.section);
    });
    // the section in view opens its list when you enter it; a list you closed by hand stays closed until then
    if (top !== lastTop) {
      lastTop = top;
      $$(".toc-section").forEach(function (li) { li.classList.toggle("open", li.dataset.toc === top); });
    }
    // keep the marked entry visible in a long sidebar
    var act = $(".toc a.active");
    var bar = $("#sidebar");
    if (act && bar && bar.scrollHeight > bar.clientHeight) {
      var r = act.getBoundingClientRect(), b = bar.getBoundingClientRect();
      if (r.top < b.top + 40 || r.bottom > b.bottom - 40) bar.scrollTop += r.top - b.top - b.height / 3;
    }
  }
  // Civilopedia: clicking an open section's name in the contents closes its list, clicking it again opens it
  $$(".toc-collapsible .toc-section > a").forEach(function (a) {
    a.addEventListener("click", function (e) {
      var li = a.parentNode;
      if (!li.querySelector(".toc-sub")) return;
      if (li.classList.contains("open")) { e.preventDefault(); li.classList.remove("open"); }
      else { $$(".toc-section").forEach(function (x) { x.classList.toggle("open", x === li); }); }
    });
  });
  var ticking = false;
  window.addEventListener("scroll", function () {
    if (ticking) return;
    ticking = true;
    requestAnimationFrame(function () { ticking = false; updateActive(); });
  }, { passive: true });
  window.addEventListener("load", updateActive);
  updateActive();

  var toggle = $(".sidebar-toggle"), sidebar = $("#sidebar");
  if (toggle && sidebar) {
    toggle.addEventListener("click", function () {
      var open = sidebar.classList.toggle("open");
      toggle.setAttribute("aria-expanded", open ? "true" : "false");
    });
    $$("a", sidebar).forEach(function (a) {
      a.addEventListener("click", function () {
        sidebar.classList.remove("open");
        toggle.setAttribute("aria-expanded", "false");
      });
    });
  }

  // --- Downloads: straight to the release's zip (GitHub API); without it the links open the release page ---
  var assetUrl = function (apiPath) {
    return fetch("https://api.github.com/repos/" + apiPath)
      .then(function (r) { return r.ok ? r.json() : null; })
      .then(function (rel) {
        var zip = rel && (rel.assets || []).filter(function (x) { return /\.zip$/i.test(x.name); })[0];
        return zip ? zip.browser_download_url : null;
      })
      .catch(function () { return null; });
  };
  var cache = {};
  $$("[data-latest-asset]").forEach(function (a) {
    var key = a.dataset.latestAsset + "/releases/latest";
    (cache[key] = cache[key] || assetUrl(key)).then(function (url) { if (url) a.href = url; });
  });
  $$("[data-tag-asset]").forEach(function (a) {
    var key = a.dataset.tagAsset + "/releases/tags/" + a.dataset.tag;
    (cache[key] = cache[key] || assetUrl(key)).then(function (url) { if (url) a.href = url; });
  });

  // --- Policy trees: hovering or focusing a policy shows its text in the panel below the tree ---------
  $$(".ptree").forEach(function (tree) {
    var panel = $(".ptree-panel", tree);
    $$(".pnode, .pbar", tree).forEach(function (btn) {
      btn.removeAttribute("title");
      var show = function () {
        $$(".active", tree).forEach(function (x) { x.classList.remove("active"); });
        btn.classList.add("active");
        panel.innerHTML = btn.dataset.help || "";
        panel.classList.add("filled");
      };
      btn.addEventListener("mouseenter", show);
      btn.addEventListener("focus", show);
      btn.addEventListener("click", show);
    });
  });

  // --- Dark mode switch in the header (kept in localStorage; dark without a choice, user 2026-12-07) ---
  var themeBtn = $(".theme-switch");
  var isDark = function () {
    var t = document.documentElement.dataset.theme;
    return t ? t === "dark" : !!(window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches);
  };
  var themeLabel = function () { if (themeBtn) themeBtn.setAttribute("aria-checked", isDark() ? "true" : "false"); };
  if (themeBtn) {
    themeLabel();
    themeBtn.addEventListener("click", function () {
      var t = isDark() ? "light" : "dark";
      document.documentElement.dataset.theme = t;
      try { localStorage.setItem("lek-theme", t); } catch (e) {}
      themeLabel();
    });
  }

  // Close the header's arrow menu when clicking elsewhere.
  document.addEventListener("click", function (e) {
    $$(".more-menu[open]").forEach(function (d) { if (!d.contains(e.target)) d.removeAttribute("open"); });
  });
})();

// Report a bug (report.html): send the form to Web3Forms in the background and say whether it arrived
(function () {
  var form = document.getElementById("report-form");
  if (!form) return;
  var status = form.querySelector(".report-status");
  var button = form.querySelector("button[type=submit]");
  function say(text, isError) {
    status.textContent = text;
    status.hidden = false;
    status.classList.toggle("error", !!isError);
  }
  // the text box's label and hint follow the chosen kind (none chosen: the bug wording)
  var text = form.querySelector("#report-text");
  var label = form.querySelector(".report-text-label");
  // nothing chosen: our own hint under the choice box (the browser's bubble pointed at the first option; user, 2026-12-13)
  var kindHint = form.querySelector(".report-kind-hint");
  button.addEventListener("click", function (e) {
    if (!form.querySelector("input[name=kind]:checked")) {
      e.preventDefault();
      kindHint.hidden = false;
    }
  });
  form.querySelectorAll("input[name=kind]").forEach(function (r) {
    r.addEventListener("change", function () {
      kindHint.hidden = true;
      if (r.dataset.placeholder) text.placeholder = r.dataset.placeholder;
      if (r.dataset.label) label.textContent = r.dataset.label;
    });
  });
  form.addEventListener("submit", function (e) {
    e.preventDefault();
    if (/HERE$/.test(form.dataset.key || "")) {
      say("The form isn't connected yet. Please try again later.", true);
      return;
    }
    button.disabled = true;
    say("Sending...");
    fetch(form.action, { method: "POST", headers: { Accept: "application/json" }, body: new FormData(form) })
      .then(function (r) { return r.json(); })
      .then(function (data) {
        if (data && data.success) {
          form.reset();
          say("Thank you! Your report was sent.");
        } else {
          say("Sending failed: " + ((data && data.message) || "unknown error") + ". Please try again.", true);
        }
      })
      .catch(function () { say("Sending failed (no connection?). Please try again.", true); })
      .then(function () { button.disabled = false; });
  });
})();

// "(see Card Name)" links: pointing at one (or tapping it on a touch screen) shows that card in a small floating card next to
// the text, so the reader keeps their place. A click with a mouse still goes to the card. Without JavaScript: plain links.
(function () {
  "use strict";
  var links = Array.prototype.slice.call(document.querySelectorAll(".xref"));
  if (!links.length) return;
  var pop = null, owner = null, hideTimer = null, lastPointer = "mouse";
  var hide = function () {
    if (pop) pop.remove();
    pop = null; owner = null;
  };
  var hideSoon = function () { clearTimeout(hideTimer); hideTimer = setTimeout(hide, 250); };
  var show = function (a) {
    clearTimeout(hideTimer);
    if (owner === a) return;
    var card = a.dataset.card ? document.getElementById(a.dataset.card) : null;
    if (!card && !a.dataset.note) return; // the card is on another page: a plain link
    hide();
    pop = document.createElement("div");
    pop.className = "xref-pop";
    if (card) {
      var copy = card.cloneNode(true);
      copy.removeAttribute("id");
      copy.hidden = false;
      copy.removeAttribute("data-section");
      Array.prototype.slice.call(copy.querySelectorAll("[id]")).forEach(function (n) { n.removeAttribute("id"); });
      pop.appendChild(copy);
      var go = document.createElement("a");
      go.className = "xref-go";
      go.href = a.getAttribute("href");
      go.textContent = "Go to this card \u2192";
      pop.appendChild(go);
    } else {
      // a "details" note: its text is our own changelog HTML
      var note = document.createElement("div");
      note.className = "note-text";
      note.innerHTML = a.dataset.note;
      pop.appendChild(note);
    }
    document.body.appendChild(pop);
    owner = a;
    var r = a.getBoundingClientRect();
    var w = pop.offsetWidth;
    var left = Math.min(Math.max(8, r.left + window.scrollX), window.scrollX + document.documentElement.clientWidth - w - 8);
    var below = r.bottom + 6, h = pop.offsetHeight;
    var top = (below + h > window.innerHeight && r.top - h - 6 > 0) ? r.top - h - 6 : below;
    pop.style.left = left + "px";
    pop.style.top = (top + window.scrollY) + "px";
    pop.addEventListener("mouseenter", function () { clearTimeout(hideTimer); });
    pop.addEventListener("mouseleave", hideSoon);
  };
  links.forEach(function (a) {
    if (!a.dataset.note && !document.getElementById(a.dataset.card)) return;
    // the pointer type tells a mouse from a finger (a touch screen laptop has both)
    a.addEventListener("pointerdown", function (e) { lastPointer = e.pointerType; });
    a.addEventListener("pointerenter", function (e) { lastPointer = e.pointerType; if (e.pointerType === "mouse") show(a); });
    a.addEventListener("pointerleave", function (e) { if (e.pointerType === "mouse") hideSoon(); });
    a.addEventListener("click", function (e) {
      // a "details" note has no page to go to: a click (or the keyboard) toggles it
      if (a.dataset.note) { e.preventDefault(); if (owner === a && lastPointer !== "mouse") hide(); else show(a); return; }
      if (lastPointer === "mouse") { hide(); return; }
      // touch or pen: the first tap shows the card, the link inside it goes there
      if (owner !== a) { e.preventDefault(); show(a); }
    });
  });
  document.addEventListener("click", function (e) {
    if (pop && !pop.contains(e.target) && !(owner && owner.contains(e.target))) hide();
  });
  document.addEventListener("keydown", function (e) { if (e.key === "Escape") hide(); });
  // phones fire resize while scrolling (the address bar folds away): close only when the width changes
  var width = window.innerWidth;
  window.addEventListener("resize", function () { if (window.innerWidth !== width) { width = window.innerWidth; hide(); } });
})();
