// 한 페이지에 든 영어·한국어 중 하나만 보인다. 주소의 #en·#ko 가 있으면 그것, 없으면 브라우저 언어가 한국어면 ko, 아니면 en.
// 앱 정보 시트와 스토어가 언어와 무관하게 같은 주소를 가리키므로(docs/PRODUCT.md §2 "처리방침·지원 페이지") 언어는 여기서 고른다.
// 스크립트가 꺼져 있으면 두 언어가 모두 보인다. 외부로 아무것도 보내지 않는다.
(function () {
  var root = document.documentElement;
  root.classList.add("js");

  function pick() {
    var hash = location.hash.replace("#", "");
    if (hash === "en" || hash === "ko") return hash;
    var language = (navigator.language || "en").toLowerCase();
    return language.indexOf("ko") === 0 ? "ko" : "en";
  }

  function show() {
    var language = pick();
    root.lang = language;
    var articles = document.querySelectorAll("article[lang]");
    for (var i = 0; i < articles.length; i++) {
      articles[i].classList.toggle("shown", articles[i].lang === language);
    }
    // 꼬리말 링크(다른 페이지)가 지금 고른 언어를 이어받게 한다.
    var links = document.querySelectorAll("footer a");
    for (var j = 0; j < links.length; j++) {
      links[j].hash = language;
    }
    var title = document.querySelector("article.shown h1");
    if (title) document.title = title.textContent + " · D-Day";
  }

  window.addEventListener("hashchange", show);
  document.addEventListener("DOMContentLoaded", show);
})();
