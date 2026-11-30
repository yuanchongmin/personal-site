/* ==========================================================================
   Interactions — progressive enhancement only.
   Navigation, content and links all work without this file.
   ========================================================================== */
(function () {
  "use strict";

  var doc = document;
  var root = doc.documentElement;

  /* ---------------------------------------------------------------- theme */
  var themeButton = doc.querySelector("[data-theme-toggle]");
  var themeMeta = doc.querySelector('meta[name="theme-color"]');

  function applyTheme(theme, persist) {
    root.dataset.theme = theme;
    if (themeMeta) {
      themeMeta.setAttribute("content", theme === "dark" ? "#0d0e10" : "#f3f0e8");
    }
    if (themeButton) {
      themeButton.setAttribute(
        "aria-label",
        theme === "dark" ? "切换浅色模式" : "切换深色模式"
      );
      themeButton.setAttribute("title", theme === "dark" ? "切换浅色模式" : "切换深色模式");
    }
    if (persist) {
      try {
        localStorage.setItem("theme", theme);
      } catch (err) {}
    }
  }

  applyTheme(root.dataset.theme === "dark" ? "dark" : "light", false);

  if (themeButton) {
    themeButton.addEventListener("click", function () {
      applyTheme(root.dataset.theme === "dark" ? "light" : "dark", true);
    });
  }

  /* ---------------------------------------------------------------- header */
  var header = doc.querySelector("[data-header]");

  if (header) {
    var onScroll = function () {
      header.classList.toggle("is-scrolled", window.scrollY > 4);
    };
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
  }

  /* ---------------------------------------------------------------- mobile nav */
  var navButton = doc.querySelector(".menu-toggle");
  var nav = doc.querySelector("#site-nav");

  function setNav(open) {
    doc.body.classList.toggle("nav-open", open);
    if (navButton) {
      navButton.setAttribute("aria-expanded", open ? "true" : "false");
      navButton.setAttribute("aria-label", open ? "关闭导航菜单" : "打开导航菜单");
    }
  }

  if (navButton && nav) {
    navButton.addEventListener("click", function () {
      setNav(!doc.body.classList.contains("nav-open"));
    });

    nav.addEventListener("click", function (event) {
      if (event.target.closest("a")) setNav(false);
    });

    doc.addEventListener("keydown", function (event) {
      if (event.key === "Escape") setNav(false);
    });

    window.addEventListener("resize", function () {
      if (window.innerWidth > 900) setNav(false);
    });
  }

  /* ---------------------------------------------------------------- reveal */
  var revealItems = Array.prototype.slice.call(doc.querySelectorAll("[data-reveal]"));
  var reduceMotion =
    window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  function revealAll() {
    revealItems.forEach(function (el) {
      el.classList.add("is-visible");
    });
  }

  if (reduceMotion || !("IntersectionObserver" in window)) {
    revealAll();
  } else {
    var observer = new IntersectionObserver(
      function (entries) {
        entries.forEach(function (entry) {
          if (entry.isIntersecting) {
            entry.target.classList.add("is-visible");
            observer.unobserve(entry.target);
          }
        });
      },
      { rootMargin: "0px 0px -6% 0px", threshold: 0.04 }
    );

    revealItems.forEach(function (el) {
      observer.observe(el);
    });

    // Safety net: never leave content invisible if the observer misbehaves.
    window.setTimeout(function () {
      revealItems.forEach(function (el) {
        var rect = el.getBoundingClientRect();
        if (rect.top < window.innerHeight && rect.bottom > 0) {
          el.classList.add("is-visible");
        }
      });
    }, 1200);
  }

  /* ---------------------------------------------------------------- copy */
  var copyButton = doc.querySelector("[data-copy]");
  var copyStatus = doc.querySelector("[data-copy-status]");

  if (copyButton) {
    var say = function (message) {
      if (!copyStatus) return;
      copyStatus.textContent = message;
      window.setTimeout(function () {
        copyStatus.textContent = "";
      }, 2600);
    };

    copyButton.addEventListener("click", function () {
      var value = copyButton.getAttribute("data-copy") || "";

      var fallback = function () {
        var field = doc.createElement("textarea");
        field.value = value;
        field.setAttribute("readonly", "");
        field.style.position = "fixed";
        field.style.top = "-1000px";
        doc.body.appendChild(field);
        field.select();
        var ok = false;
        try {
          ok = doc.execCommand("copy");
        } catch (err) {
          ok = false;
        }
        doc.body.removeChild(field);
        say(ok ? "已复制到剪贴板" : "复制失败，请手动选择");
      };

      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(value).then(
          function () {
            say("已复制到剪贴板");
          },
          fallback
        );
      } else {
        fallback();
      }
    });
  }

  /* ---------------------------------------------------------------- year */
  doc.querySelectorAll("[data-year]").forEach(function (el) {
    el.textContent = String(new Date().getFullYear());
  });

  /* ---------------------------------------------------------------- reading progress */
  var progress = doc.querySelector("[data-progress] span");

  if (progress) {
    var updateProgress = function () {
      var height = doc.documentElement.scrollHeight - window.innerHeight;
      var ratio = height > 0 ? Math.min(1, Math.max(0, window.scrollY / height)) : 0;
      progress.style.width = (ratio * 100).toFixed(2) + "%";
    };
    updateProgress();
    window.addEventListener("scroll", updateProgress, { passive: true });
    window.addEventListener("resize", updateProgress);
  }

  /* ---------------------------------------------------------------- print */
  var printButton = doc.querySelector("[data-print]");

  if (printButton) {
    printButton.addEventListener("click", function () {
      window.print();
    });
  }

  /* ---------------------------------------------------------------- nav state */
  var sectionLinks = Array.prototype.slice.call(
    doc.querySelectorAll('.nav a[href^="#"]')
  );

  if (sectionLinks.length && "IntersectionObserver" in window && !reduceMotion) {
    var sections = sectionLinks
      .map(function (link) {
        var id = link.getAttribute("href").slice(1);
        return id ? doc.getElementById(id) : null;
      })
      .filter(Boolean);

    var navObserver = new IntersectionObserver(
      function (entries) {
        entries.forEach(function (entry) {
          if (!entry.isIntersecting) return;
          sectionLinks.forEach(function (link) {
            var active = link.getAttribute("href") === "#" + entry.target.id;
            if (active) {
              link.setAttribute("aria-current", "page");
            } else {
              link.removeAttribute("aria-current");
            }
          });
        });
      },
      { rootMargin: "-35% 0px -55% 0px", threshold: 0 }
    );

    sections.forEach(function (section) {
      navObserver.observe(section);
    });
  }
})();
