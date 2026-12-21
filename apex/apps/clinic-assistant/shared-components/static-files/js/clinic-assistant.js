/* Clinic assistant page. Talks to three page processes (ASK, CONFIRM, CANCEL) that return JSON:
 *   { type: "text" | "table" | "confirm" | "error", text, rows, sql, sources, actionId, details }
 * Everything is added with textContent, never as HTML, so an answer cannot inject markup. */
var app = app || {};

app.clinicAssistant = (function ($) {
  "use strict";

  var log, input, send;

  function el(tag, className, text) {
    var node = document.createElement(tag);
    if (className) {
      node.className = className;
    }
    if (text !== undefined && text !== null) {
      node.textContent = String(text);
    }
    return node;
  }

  function addMessage(who, content) {
    var message = el("div", "ca-message ca-message--" + who);
    message.appendChild(content);
    log.appendChild(message);
    message.scrollIntoView({ block: "end", behavior: "smooth" });
    return message;
  }

  function label(name) {
    var text = name.replace(/_/g, " ").toLowerCase();
    return text.charAt(0).toUpperCase() + text.slice(1);
  }

  function cell(value) {
    if (value === null || value === undefined) {
      return "–";
    }
    if (typeof value === "number") {
      return value.toLocaleString(undefined, { maximumFractionDigits: 2 });
    }
    // Oracle dates arrive as 2026-01-31T10:00:00. Hide a midnight time.
    var date = /^(\d{4}-\d{2}-\d{2})T(\d{2}:\d{2}):\d{2}/.exec(value);
    if (date) {
      return date[2] === "00:00" ? date[1] : date[1] + " " + date[2];
    }
    return value;
  }

  function table(rows) {
    var columns = Object.keys(rows[0]);
    var wrap = el("div", "ca-table-wrap");
    var node = el("table", "ca-table");
    var head = node.createTHead().insertRow();
    var body = node.createTBody();

    columns.forEach(function (name) {
      var th = el("th", null, label(name));
      th.scope = "col";
      head.appendChild(th);
    });
    rows.forEach(function (row) {
      var tr = body.insertRow();
      columns.forEach(function (name) {
        var td = tr.insertCell();
        td.textContent = cell(row[name]);
        if (typeof row[name] === "number") {
          td.className = "ca-number";
        }
      });
    });
    wrap.appendChild(node);
    return wrap;
  }

  function details(title, text) {
    var node = el("details", "ca-details");
    node.appendChild(el("summary", null, title));
    node.appendChild(el("pre", null, text));
    return node;
  }

  function confirmCard(answer) {
    var card = el("div", "ca-confirm");
    var list = el("dl");
    var buttons = el("div", "ca-confirm-buttons");
    var yes = el("button", "t-Button t-Button--hot", "Confirm");
    var no = el("button", "t-Button", "Do not do this");

    Object.keys(answer.details).forEach(function (name) {
      list.appendChild(el("dt", null, name));
      list.appendChild(el("dd", null, answer.details[name]));
    });

    function decide(processName) {
      yes.disabled = no.disabled = true;
      call(processName, answer.actionId);
    }
    yes.type = no.type = "button";
    yes.addEventListener("click", function () { decide("CONFIRM"); });
    no.addEventListener("click", function () { decide("CANCEL"); });

    buttons.appendChild(yes);
    buttons.appendChild(no);
    card.appendChild(list);
    card.appendChild(buttons);
    return card;
  }

  function render(answer) {
    var content = el("div");
    content.appendChild(el("p", answer.type === "error" ? "ca-error" : null, answer.text));
    if (answer.rows) {
      content.appendChild(table(answer.rows));
    }
    if (answer.type === "confirm") {
      content.appendChild(confirmCard(answer));
    }
    if (answer.sources && answer.sources.length) {
      content.appendChild(el("p", "ca-sources", "Based on: " + answer.sources.join(" · ")));
    }
    if (answer.sql) {
      content.appendChild(details("Show the SQL the AI wrote", answer.sql));
    }
    addMessage("assistant", content);
  }

  function call(processName, value) {
    var waiting = addMessage("assistant", el("p", "ca-waiting", "Working on it…"));
    send.disabled = true;

    apex.server.process(processName, { x01: value }, {
      dataType: "json",
      // Replaces APEX's own error banner. The error is shown in the chat, by fail() below.
      error: function () {}
    })
      .done(render)
      .fail(function (jqXHR, status, message) {
        // Status "APEX" means the database raised an error: "ORA-20110: text".
        render({
          type: "error",
          text: status === "APEX"
            ? String(message).split("\n")[0].replace(/^ORA-\d+:\s*/, "")
            : "The assistant could not be reached. Reload the page and try again."
        });
      })
      .always(function () {
        waiting.remove();
        send.disabled = false;
        input.focus();
      });
  }

  function ask(question) {
    question = question.trim();
    if (!question || send.disabled) {
      return;
    }
    addMessage("user", el("p", null, question));
    input.value = "";
    call("ASK", question);
  }

  return {
    init: function () {
      log = document.getElementById("ca-log");
      input = document.getElementById("ca-question");
      send = document.getElementById("ca-send");

      send.addEventListener("click", function () { ask(input.value); });
      input.addEventListener("keydown", function (event) {
        if (event.key === "Enter" && !event.shiftKey && !event.isComposing) {
          event.preventDefault();
          ask(input.value);
        }
      });
      $(".ca-suggestion").on("click", function () { ask(this.textContent); });
      input.focus();
    }
  };
})(apex.jQuery);
