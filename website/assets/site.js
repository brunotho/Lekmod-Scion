// Page search (the search icon in the header; kept in the URL as ?q=), the sidebar contents with the
// "you are here" marker, the phone sidebar toggle, download links and the policy tree panels.
// Without JavaScript every page still shows everything.
(function () {
  "use strict";

  var $ = function (sel, root) { return (root || document).querySelector(sel); };
  var $$ = function (sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); };
  var main = $("main.content");

  // --- Search ------------------------------------------------------------------------------------
  var searchToggle = $(".search-toggle"), searchBar = $("#search-bar"), search = $("#site-search");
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
      if (searchBar) searchBar.hidden = false;
      if (searchToggle) searchToggle.setAttribute("aria-expanded", "true");
      apply();
    }
    if (searchToggle && searchBar) {
      searchToggle.addEventListener("click", function () {
        var open = searchBar.hidden;
        searchBar.hidden = !open;
        searchToggle.setAttribute("aria-expanded", open ? "true" : "false");
        if (open) { search.focus(); } else if (search.value) { search.value = ""; apply(); }
      });
      search.addEventListener("keydown", function (e) {
        if (e.key === "Escape") { search.value = ""; apply(); searchBar.hidden = true; searchToggle.setAttribute("aria-expanded", "false"); searchToggle.focus(); }
      });
    }
    // "/" opens the search, as on most sites
    document.addEventListener("keydown", function (e) {
      if (e.key === "/" && document.activeElement !== search && !/input|textarea|select/i.test(document.activeElement.tagName)) {
        e.preventDefault();
        if (searchBar) { searchBar.hidden = false; }
        if (searchToggle) { searchToggle.setAttribute("aria-expanded", "true"); }
        search.focus();
      }
    });
  }

  // --- Sidebar contents: the section and subsection in view are marked, the current section's list is open --
  function updateActive() {
    var sections = $$("[data-section]").filter(function (s) { return !s.hidden && s.offsetParent !== null; });
    if (!sections.length) return;
    var line = (parseInt(getComputedStyle(document.documentElement).getPropertyValue("--header-h"), 10) || 56) + 32;
    var current = null;
    sections.forEach(function (s) { if (s.getBoundingClientRect().top <= line) current = s; });
    if (!current) current = sections[0];
    var top = current.dataset.parent || current.dataset.section;
    $$("[data-section-link]").forEach(function (a) {
      var id = a.dataset.sectionLink;
      a.classList.toggle("active", id === current.dataset.section);
      a.classList.toggle("active-parent", id === top && id !== current.dataset.section);
    });
    $$(".toc-section").forEach(function (li) { li.classList.toggle("open", li.dataset.toc === top); });
    // keep the marked entry visible in a long sidebar
    var act = $(".toc a.active");
    var bar = $("#sidebar");
    if (act && bar && bar.scrollHeight > bar.clientHeight) {
      var r = act.getBoundingClientRect(), b = bar.getBoundingClientRect();
      if (r.top < b.top + 40 || r.bottom > b.bottom - 40) bar.scrollTop += r.top - b.top - b.height / 3;
    }
  }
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

  // Close the phone page menu when clicking elsewhere.
  document.addEventListener("click", function (e) {
    $$(".page-menu[open]").forEach(function (d) { if (!d.contains(e.target)) d.removeAttribute("open"); });
  });
})();
