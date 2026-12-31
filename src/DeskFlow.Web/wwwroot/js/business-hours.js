// Business hours admin page: keeps each weekday row's time inputs in step with
// its working-day switch and recalculates the live per-day and weekly totals.
(function () {
  "use strict";

  var week = document.querySelector("[data-bh-week]");
  if (!week) return;

  var rows = Array.prototype.slice.call(week.querySelectorAll("[data-bh-row]"));
  var weekly = document.querySelector("[data-bh-weekly]");

  function parseTime(value) {
    if (!value) return null;
    var match = /^(\d{1,2}):(\d{2})/.exec(value);
    if (!match) return null;
    var hours = parseInt(match[1], 10);
    var minutes = parseInt(match[2], 10);
    if (hours > 23 || minutes > 59) return null;
    return hours * 60 + minutes;
  }

  function formatDuration(minutes) {
    if (minutes <= 0) return "0h";
    var hours = Math.floor(minutes / 60);
    var rest = minutes % 60;
    if (hours === 0) return rest + "m";
    return rest === 0 ? hours + "h" : hours + "h " + rest + "m";
  }

  function parts(row) {
    return {
      toggle: row.querySelector("[data-bh-toggle]"),
      start: row.querySelector("[data-bh-start]"),
      end: row.querySelector("[data-bh-end]"),
      label: row.querySelector("[data-bh-hours]")
    };
  }

  function refreshRow(row) {
    var p = parts(row);
    if (!p.toggle || !p.start || !p.end) return;

    var on = p.toggle.checked;
    row.classList.toggle("is-off", !on);
    p.start.disabled = !on;
    p.end.disabled = !on;

    if (!p.label) return;
    if (!on) {
      p.label.textContent = "Closed";
      return;
    }

    var start = parseTime(p.start.value);
    var end = parseTime(p.end.value);
    p.label.textContent = start !== null && end !== null && end > start
      ? formatDuration(end - start)
      : "\u2014";
  }

  function refreshWeekly() {
    if (!weekly) return;

    var working = 0;
    var total = 0;

    rows.forEach(function (row) {
      var p = parts(row);
      if (!p.toggle || !p.toggle.checked) return;
      working += 1;

      var start = parseTime(p.start ? p.start.value : "");
      var end = parseTime(p.end ? p.end.value : "");
      if (start !== null && end !== null && end > start) total += end - start;
    });

    if (working === 0) {
      weekly.textContent = "No working days selected";
      return;
    }

    weekly.textContent = formatDuration(total) + " per week across " + working
      + (working === 1 ? " working day" : " working days");
  }

  rows.forEach(function (row) {
    var p = parts(row);
    if (!p.toggle || !p.start || !p.end) return;

    p.toggle.addEventListener("change", function () {
      if (p.toggle.checked) {
        if (!p.start.value) p.start.value = "09:00";
        if (!p.end.value) p.end.value = "17:00";
      }
      refreshRow(row);
      refreshWeekly();
    });

    [p.start, p.end].forEach(function (input) {
      input.addEventListener("input", function () {
        refreshRow(row);
        refreshWeekly();
      });
      input.addEventListener("change", function () {
        refreshRow(row);
        refreshWeekly();
      });
    });

    refreshRow(row);
  });

  refreshWeekly();
})();
