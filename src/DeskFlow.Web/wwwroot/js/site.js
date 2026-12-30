// DeskFlow color-theme switching.
// The initial theme is applied inline in _Layout <head> (before first paint) so there
// is no flash; this file wires up the toggle button and system-preference fallback.
(function () {
  'use strict';

  var root = document.documentElement;
  var storageKey = 'deskflow-theme';
  var media = window.matchMedia('(prefers-color-scheme: dark)');

  function readStored() {
    try {
      var value = localStorage.getItem(storageKey);
      return value === 'light' || value === 'dark' ? value : null;
    } catch (e) {
      return null;
    }
  }

  function store(theme) {
    try {
      localStorage.setItem(storageKey, theme);
    } catch (e) {
      /* storage may be unavailable (private mode); theme still applies for this page */
    }
  }

  function preferred() {
    return readStored() || (media.matches ? 'dark' : 'light');
  }

  function apply(theme) {
    root.setAttribute('data-bs-theme', theme);
    var isDark = theme === 'dark';
    document.querySelectorAll('[data-theme-toggle]').forEach(function (button) {
      button.setAttribute('aria-pressed', isDark ? 'true' : 'false');
      button.setAttribute('aria-label', isDark ? 'Switch to light mode' : 'Switch to dark mode');
      button.setAttribute('title', isDark ? 'Switch to light mode' : 'Switch to dark mode');
    });
  }

  function init() {
    apply(preferred());

    document.querySelectorAll('[data-theme-toggle]').forEach(function (button) {
      button.addEventListener('click', function () {
        var next = root.getAttribute('data-bs-theme') === 'dark' ? 'light' : 'dark';
        store(next);
        apply(next);
      });
    });

    var onSystemChange = function (event) {
      if (!readStored()) {
        apply(event.matches ? 'dark' : 'light');
      }
    };

    if (media.addEventListener) {
      media.addEventListener('change', onSystemChange);
    } else if (media.addListener) {
      media.addListener(onSystemChange);
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
