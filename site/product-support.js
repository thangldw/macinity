(function () {
  "use strict";

  var KOFI_URL = "https://ko-fi.com/thangldw";
  var PROMPT_DAY_KEY = "thangldw-support:last-prompt-day";
  var PROMPT_MUTED_KEY = "thangldw-support:prompt-muted";
  var UMAMI_SRC = "https://cloud.umami.is/script.js";
  var UMAMI_WEBSITE_ID = "5edb5825-85d4-4685-8b8c-2b8c32361d6c";
  var ownScript = document.currentScript || document.querySelector('script[src*="support-dialog.js"]');

  function storageGet(key) { try { return window.localStorage.getItem(key); } catch (error) { return null; } }
  function storageSet(key, value) { try { window.localStorage.setItem(key, value); } catch (error) { /* private mode */ } }
  function today() {
    var now = new Date();
    return now.getFullYear() + "-" + String(now.getMonth() + 1).padStart(2, "0") + "-" + String(now.getDate()).padStart(2, "0");
  }
  function project() {
    var segment = window.location.pathname.split("/")[1] || "";
    return window.location.hostname === "thangldw.github.io" ? (segment || "home") : window.location.hostname.split(".")[0];
  }

  // Events go to Umami only where the page already runs it, or where the embedding page opts in with
  // data-analytics="umami" (custom events only, no page views). Do Not Track, Global Privacy Control and the
  // page's own opt-out key (data-analytics-optout-key) switch it off.
  var pendingEvents = [];
  function analyticsAllowed() {
    if (navigator.doNotTrack === "1" || navigator.globalPrivacyControl) return false;
    var optOutKey = ownScript && ownScript.getAttribute("data-analytics-optout-key");
    return !(optOutKey && storageGet(optOutKey) === "off");
  }
  function loadUmami() {
    if (document.querySelector('script[src="' + UMAMI_SRC + '"]')) return;
    var tracker = document.createElement("script");
    tracker.defer = true;
    tracker.src = UMAMI_SRC;
    tracker.dataset.websiteId = UMAMI_WEBSITE_ID;
    tracker.dataset.autoTrack = "false";
    tracker.addEventListener("load", function () {
      var events = pendingEvents.splice(0);
      if (window.umami && typeof window.umami.track === "function") events.forEach(function (event) { window.umami.track(event[0], event[1]); });
    });
    document.head.appendChild(tracker);
  }
  function track(name, data) {
    if (!analyticsAllowed()) return;
    var payload = Object.assign({ project: project() }, data || {});
    if (window.umami && typeof window.umami.track === "function") { window.umami.track(name, payload); return; }
    if (!ownScript || ownScript.getAttribute("data-analytics") !== "umami") return;
    pendingEvents.push([name, payload]);
    loadUmami();
  }

  function dialogMarkup() {
    return '<dialog class="support-dialog" id="supportDialog" aria-labelledby="supportDialogTitle" aria-describedby="supportDialogIntro">' +
      '<div class="support-dialog-shell">' +
        '<button class="support-dialog-close" id="supportClose" type="button" aria-label="Close support options">&times;</button>' +
        '<header class="support-dialog-heading"><p class="support-dialog-kicker" id="supportKicker" hidden>Nice work!</p><h2 id="supportDialogTitle">Found this useful? Fuel my next build.</h2>' +
          '<p id="supportDialogIntro">Help cover AI credits and hosting so I can keep improving these free apps.</p></header>' +
        '<div class="support-options">' +
          '<section class="support-international" aria-label="International support options">' +
            '<article class="support-kofi">' +
              '<h3>Global</h3><figure><span class="support-qr-crop"><img src="/assets/support-kofi.png" width="820" height="820" alt="QR code to support Thang Luu on Ko-fi"></span></figure>' +
              '<a class="support-link support-kofi-link" href="' + KOFI_URL + '" target="_blank" rel="noopener noreferrer" data-support-channel="kofi">Support on Ko-fi</a>' +
            '</article>' +
          '</section>' +
          '<article class="support-option support-bank">' +
            '<h3>Vietnam</h3>' +
            '<figure><img src="/assets/support-shopeepay.jpg" width="1096" height="1096" alt="ShopeePay QR for voluntary support"></figure>' +
            '<a class="support-save-qr" href="/assets/support-shopeepay.jpg" download="thangldw-support-shopeepay.jpg" data-support-channel="vn_qr_save">Save QR image</a>' +
          '</article>' +
        '</div>' +
        '<button class="support-mute" id="supportMute" type="button" hidden>Don’t remind me</button>' +
      '</div></dialog>';
  }

  function initializeSupport() {
    var customTriggers = document.body.hasAttribute("data-support-shared") ? Array.from(document.querySelectorAll("[data-support-open]")) : [];
    if (document.getElementById("supportDialog") || document.querySelector(".support-work") || (document.querySelector("[data-support-open]") && !customTriggers.length)) return;

    var trigger = document.createElement("button");
    trigger.type = "button";
    trigger.className = "support-floating-trigger";
    trigger.setAttribute("aria-haspopup", "dialog");
    trigger.setAttribute("aria-controls", "supportDialog");
    trigger.innerHTML = '<span>Fuel my next build</span>';

    var supportCopy = {
      en: {
        trigger: 'Fuel my next build', title: 'Found this useful? Fuel my next build.',
        intro: 'Help cover AI credits and hosting so I can keep improving these free apps.',
        close: 'Close support options', global: 'Global', vietnam: 'Vietnam',
        international: 'International support options', kofi: 'QR code to support Thang Luu on Ko-fi',
        shopee: 'ShopeePay QR for voluntary support', kofiLink: 'Support on Ko-fi', saveQr: 'Save QR image',
        kicker: 'Nice work!', mute: 'Don’t remind me'
      },
      vi: {
        trigger: 'Tiếp sức cho dự án mới', title: 'Bạn thấy hữu ích? Tiếp sức cho dự án mới.',
        intro: 'Góp phần trang trải chi phí AI và hosting để tôi tiếp tục cải thiện các ứng dụng miễn phí này.',
        close: 'Đóng hộp hỗ trợ', global: 'Quốc tế', vietnam: 'Việt Nam',
        international: 'Các cách hỗ trợ quốc tế', kofi: 'Mã QR ủng hộ Thang Luu qua Ko-fi',
        shopee: 'Mã QR ShopeePay để ủng hộ tự nguyện', kofiLink: 'Ủng hộ qua Ko-fi', saveQr: 'Lưu ảnh QR',
        kicker: 'Làm tốt lắm!', mute: 'Không nhắc lại'
      },
      ja: {
        trigger: '次の開発を応援する', title: '役に立ちましたか？次の開発を応援する。',
        intro: '無料アプリの改善を続けるため、AIの利用料やサーバー費用へのご支援をお願いします。',
        close: '支援方法を閉じる', global: '海外から', vietnam: 'ベトナム国内',
        international: '海外からの支援方法', kofi: 'Ko-fiでThang Luuを支援するQRコード',
        shopee: '任意の支援用ShopeePay QRコード', kofiLink: 'Ko-fiで応援する', saveQr: 'QR画像を保存',
        kicker: 'お疲れさまでした！', mute: '今後表示しない'
      },
      zh: {
        trigger: '支持我的下一个项目', title: '觉得有用？支持我的下一个项目。',
        intro: '帮助分担 AI 和服务器费用，让我能继续改进这些免费应用。',
        close: '关闭支持选项', global: '国际', vietnam: '越南',
        international: '国际支持方式', kofi: '通过 Ko-fi 支持 Thang Luu 的二维码',
        shopee: '用于自愿支持的 ShopeePay 二维码', kofiLink: '在 Ko-fi 上支持', saveQr: '保存二维码图片',
        kicker: '做得好！', mute: '不再提醒'
      }
    };
    function syncSupportLanguage() {
      var language = document.documentElement.lang.toLowerCase().split('-')[0];
      var copy = supportCopy[language] || supportCopy.en;
      var buttons = customTriggers.length ? customTriggers : [trigger];
      buttons.forEach(function (button) {
        var text = button.querySelector('span');
        if (text) text.textContent = copy.trigger;
        else button.textContent = copy.trigger;
        button.setAttribute('aria-label', copy.trigger);
      });
      if (!dialog) return;
      dialog.lang = supportCopy[language] ? document.documentElement.lang : 'en';
      dialog.querySelector('#supportDialogTitle').textContent = copy.title;
      dialog.querySelector('#supportDialogIntro').textContent = copy.intro;
      dialog.querySelector('#supportKicker').textContent = copy.kicker;
      dialog.querySelector('#supportMute').textContent = copy.mute;
      closeButton.setAttribute('aria-label', copy.close);
      dialog.querySelector('.support-international').setAttribute('aria-label', copy.international);
      dialog.querySelector('.support-kofi h3').textContent = copy.global;
      dialog.querySelector('.support-bank h3').textContent = copy.vietnam;
      dialog.querySelector('.support-kofi img').alt = copy.kofi;
      dialog.querySelector('.support-bank img').alt = copy.shopee;
      dialog.querySelector('.support-kofi-link').textContent = copy.kofiLink;
      dialog.querySelector('.support-save-qr').textContent = copy.saveQr;
    }
    new MutationObserver(syncSupportLanguage).observe(document.documentElement, { attributes: true, attributeFilter: ['lang'] });

    var slot = document.getElementById('supportSlot');
    document.body.insertAdjacentHTML("beforeend", dialogMarkup());
    if (customTriggers.length) {
      customTriggers.forEach(function (button) { button.setAttribute("aria-haspopup", "dialog"); button.setAttribute("aria-controls", "supportDialog"); });
    } else if (slot) {
      trigger.classList.add('support-inline-trigger');
      slot.appendChild(trigger);
      var hostSelector = slot.getAttribute('data-support-host');
      if (hostSelector) {
        function placeSupport() {
          var host = document.querySelector(hostSelector);
          slot.hidden = !host;
          if (host && slot.parentElement !== host) {
            if (slot.getAttribute('data-support-position') === 'start') host.insertBefore(slot, host.firstChild);
            else host.appendChild(slot);
          }
        }
        placeSupport();
        new MutationObserver(placeSupport).observe(document.body, { childList: true, subtree: true });
      }

    } else {
      document.body.appendChild(trigger);
    }

    // One trigger everywhere. With a #supportSlot it sits in the header (or sidebar) at full
    // size; on phones it becomes a compact icon button fixed to the corner. Pages without a
    // slot keep the legacy floating button.
    if (!customTriggers.length && slot && typeof window.matchMedia === "function") {
      var narrow = window.matchMedia("(max-width: 720px)");
      var heart = '<svg class="support-icon" viewBox="0 0 24 24" width="20" height="20" fill="currentColor" aria-hidden="true" focusable="false"><path d="M12 21s-7.5-4.6-9.6-9.2C.9 8.3 2.8 4.5 6.4 4.5c2 0 3.5 1 4.3 2.4.2.3.6.3.8 0 .8-1.4 2.3-2.4 4.3-2.4 3.6 0 5.5 3.8 4 7.3C19.5 16.4 12 21 12 21z"/></svg>';
      var placeTrigger = function () {
        var compact = narrow.matches;
        trigger.classList.toggle("support-inline-trigger", !compact);
        trigger.classList.toggle("support-compact-trigger", compact);
        var icon = trigger.querySelector(".support-icon");
        if (compact && !icon) trigger.insertAdjacentHTML("afterbegin", heart);
        else if (!compact && icon) icon.remove();
        var home = compact ? document.body : slot;
        if (trigger.parentElement !== home) home.appendChild(trigger);
      };
      placeTrigger();
      narrow.addEventListener("change", placeTrigger);
    }

    var dialog = document.getElementById("supportDialog");
    var closeButton = document.getElementById("supportClose");
    var muteButton = document.getElementById("supportMute");
    var kicker = document.getElementById("supportKicker");
    var openSource = "button";
    var openContext = "";
    syncSupportLanguage();
    if (!dialog || typeof dialog.showModal !== "function") return;

    function openSupport(source, context) {
      if (dialog.open) return;
      openSource = source || "button";
      openContext = context || "";
      var fromPrompt = openSource === "prompt";
      kicker.hidden = !fromPrompt;
      muteButton.hidden = !fromPrompt;
      syncSupportLanguage();
      dialog.showModal();
      document.body.classList.add('support-dialog-open');
      track("support_open", { source: openSource, context: openContext });
    }

    // Apps call this after a moment of value (a finished exam, a won game, an exported report).
    // It opens the dialog at most once per calendar day and never after "Don't remind me".
    function promptSupport(context, options) {
      var delay = options && typeof options.delay === "number" ? options.delay : 1200;
      if (storageGet(PROMPT_MUTED_KEY) === "1" || storageGet(PROMPT_DAY_KEY) === today()) return false;
      window.setTimeout(function () {
        if (dialog.open || document.visibilityState !== "visible" || document.querySelector("dialog[open]")) return;
        if (storageGet(PROMPT_MUTED_KEY) === "1" || storageGet(PROMPT_DAY_KEY) === today()) return;
        storageSet(PROMPT_DAY_KEY, today());
        openSupport("prompt", String(context || ""));
      }, delay);
      return true;
    }

    (customTriggers.length ? customTriggers : [trigger]).forEach(function (button) {
      button.addEventListener("click", function () {
        openSupport("button");
      });
    });
    dialog.addEventListener("click", function (event) {
      var channel = event.target instanceof Element && event.target.closest("[data-support-channel]");
      if (channel) track("support_click", { channel: channel.getAttribute("data-support-channel"), source: openSource, context: openContext });
    });
    muteButton.addEventListener("click", function () {
      storageSet(PROMPT_MUTED_KEY, "1");
      track("support_prompt_mute", { context: openContext });
      dialog.close();
    });
    if (window.location.hash === "#support") {
      openSupport("link");
    }
    closeButton.addEventListener("click", function () {
      dialog.close();
    });
    dialog.addEventListener("click", function (event) {
      if (event.target === dialog) dialog.close();
    });
    dialog.addEventListener("close", function () {
      document.body.classList.remove("support-dialog-open");
    });

    window.thangSupport = { open: function () { openSupport("api"); }, prompt: promptSupport };
  }

  if (document.body) initializeSupport();
  else document.addEventListener("DOMContentLoaded", initializeSupport);
})();
