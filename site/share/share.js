// 공유 링크의 '#' 뒤(형식 v1, docs/PRODUCT.md §2 "디데이 공유 링크")를 읽어 받은 디데이를 보인다.
// '#' 뒤는 브라우저가 서버로 보내지 않는다. 이 스크립트도 아무것도 보내거나 저장하지 않는다.
// 앱(Core 의 링크 규칙)이 기준이다. 여기서는 보여 주기 위한 형식 검사만 한다
// (음력 날짜가 음력 표에 있는지·제목 1~200자는 앱이 본다. 웹은 빈 제목만 막는다).
(function () {
  var KNOWN_VERSION = "1";
  var REPEAT = { none: true, yearly: true };
  var COUNTING = { dday: true, dplus: true, dayone: true };
  // [디데이 앱에서 열기]가 쓰는 앱 전용 주소. 인앱 브라우저(카카오톡 등)에서는 유니버설 링크가 앱을 열지 않는다.
  var APP_URL_PREFIX = "zopandagom-dday://share";

  function has(object, key) {
    return Object.prototype.hasOwnProperty.call(object, key);
  }

  function decode(value) {
    try {
      return decodeURIComponent(value.replace(/\+/g, " "));
    } catch (error) {
      return null;
    }
  }

  // 결과: { state: "ok", dDay } · { state: "newer" } · { state: "invalid" } · { state: "empty" }
  function parse(hash) {
    var text = hash.replace(/^#/, "");
    if (text === "" || text === "en" || text === "ko") return { state: "empty" };

    var fields = {};
    var pairs = text.split("&");
    for (var i = 0; i < pairs.length; i++) {
      var at = pairs[i].indexOf("=");
      if (at < 0) return { state: "invalid" };
      var key = decode(pairs[i].slice(0, at));
      var value = decode(pairs[i].slice(at + 1));
      if (key === null || value === null) return { state: "invalid" };
      if (has(fields, key)) return { state: "invalid" };
      fields[key] = value;
    }

    if (!/^[1-9][0-9]*$/.test(fields.v || "")) return { state: "invalid" };
    if (fields.v !== KNOWN_VERSION) return { state: "newer" };

    var title = (fields.t || "").trim();
    // 길이는 보지 않는다. 앱은 제목을 글자(Character) 200자까지 받는데 글자 하나의 코드포인트 수에는 상한이 없어서
    // (이모지 조합·결합 문자) 웹이 어떤 길이로 세어 막아도 앱이 만든 링크를 거절할 수 있다. 긴 제목은 CSS 가 줄바꿈한다.
    if (title === "") return { state: "invalid" };

    var match = /^([0-9]{4})-([0-9]{2})-([0-9]{2})$/.exec(fields.d || "");
    if (!match) return { state: "invalid" };
    var year = Number(match[1]);
    var month = Number(match[2]);
    var day = Number(match[3]);

    var lunar;
    if (fields.cal === "solar") {
      lunar = false;
      var date = new Date(Date.UTC(year, month - 1, day));
      if (date.getUTCFullYear() !== year || date.getUTCMonth() !== month - 1 || date.getUTCDate() !== day) {
        return { state: "invalid" };
      }
    } else if (fields.cal === "lunar") {
      lunar = true;
      if (month < 1 || month > 12 || day < 1 || day > 30) return { state: "invalid" };
    } else {
      return { state: "invalid" };
    }

    var leap = false;
    if (has(fields, "leap")) {
      if (!lunar || fields.leap !== "1") return { state: "invalid" };
      leap = true;
    }

    // 객체 프로토타입의 이름(constructor·toString 등)이 통과하지 않게 자기 키만 본다.
    if (!has(REPEAT, fields.r) || !has(COUNTING, fields.c)) return { state: "invalid" };
    // D-day 당일을 1일로 세기(incl=1)는 D-day 방식일 때만 있다. 앱과 같이 다른 값·다른 세는 방식이면 거절한다
    // (웹은 이 옵션을 보여 주지 않는다).
    if (has(fields, "incl") && (fields.incl !== "1" || fields.c !== "dday")) return { state: "invalid" };

    // 매년 반복은 앱 상세·달력처럼 세는 방식이 D-day 일 때만 보인다 (D+·1일째는 처음 날짜부터 세어 반복이 쓰이지 않는다, Core DDayStatus).
    var yearly = fields.r === "yearly" && fields.c === "dday";
    return {
      state: "ok",
      dDay: { title: title, year: year, month: month, day: day, lunar: lunar, leap: leap, yearly: yearly }
    };
  }

  var WEEKDAYS = {
    en: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"],
    ko: ["일", "월", "화", "수", "목", "금", "토"]
  };
  var MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
    "November", "December"];

  // 앱 화면 표기와 맞춘다 (Home 카드 날짜: "2026년 12월 2일(수)" / "December 2, 2026 (Wed)",
  // 음력: "음력 2026년 윤3월 14일" / "Lunar leap 3/14/2026").
  function dateText(dDay, language) {
    if (dDay.lunar) {
      if (language === "ko") {
        return "음력 " + dDay.year + "년 " + (dDay.leap ? "윤" : "") + dDay.month + "월 " + dDay.day + "일";
      }
      return (dDay.leap ? "Lunar leap " : "Lunar ") + dDay.month + "/" + dDay.day + "/" + dDay.year;
    }
    var weekday = WEEKDAYS[language][new Date(Date.UTC(dDay.year, dDay.month - 1, dDay.day)).getUTCDay()];
    if (language === "ko") return dDay.year + "년 " + dDay.month + "월 " + dDay.day + "일(" + weekday + ")";
    return MONTHS[dDay.month - 1] + " " + dDay.day + ", " + dDay.year + " (" + weekday + ")";
  }

  // 처음 연 주소의 '#' 뒤만 쓴다. 나중에 '#' 가 바뀌어도(lang.js 는 hashchange 로 언어만 다시 고른다) 받은 디데이는 그대로 둔다.
  var sharedHash = location.hash;
  var result = parse(sharedHash);

  function render() {
    var articles = document.querySelectorAll("article[lang]");
    for (var i = 0; i < articles.length; i++) {
      var article = articles[i];
      var language = article.lang === "ko" ? "ko" : "en";
      var shared = article.querySelector(".shared");
      shared.hidden = result.state !== "ok";
      if (result.state === "ok") {
        // 받은 값은 textContent 로만 넣는다 (HTML 로 해석하지 않는다).
        article.querySelector('[data-field="title"]').textContent = result.dDay.title;
        article.querySelector('[data-field="date"]').textContent = dateText(result.dDay, language);
        article.querySelector('[data-field="repeat"]').hidden = !result.dDay.yearly;
      }
      // 읽은 링크와 웹보다 새 버전 링크(버전 판단은 앱이 한다)일 때만 앱 전용 주소로 같은 '#' 뒤를 그대로 넘긴다.
      var openApp = article.querySelector("[data-open-app]");
      var canOpen = result.state === "ok" || result.state === "newer";
      openApp.hidden = !canOpen;
      if (canOpen) openApp.href = APP_URL_PREFIX + sharedHash;
      else openApp.removeAttribute("href");
      article.querySelector('[data-state="empty"]').hidden = result.state !== "empty";
      article.querySelector('[data-state="invalid"]').hidden = result.state !== "invalid";
      article.querySelector('[data-state="newer"]').hidden = result.state !== "newer";
    }
  }

  document.addEventListener("DOMContentLoaded", render);
})();
