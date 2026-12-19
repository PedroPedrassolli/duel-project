const IMG = (code, size = "m") => `https://gx-project-imagens.pages.dev/cards/${size}/${code}.webp`;
function shell(active) {
  const pages = ["Início", "Jogar", "Decks", "Coleção", "Loja"];
  const top = `<header class="top"><a class="brand"><i></i>GX Project</a><nav class="nav">${pages
    .map((p) => `<a class="${p === active ? "on" : ""}">${p}</a>`)
    .join("")}</nav><div class="me"><span class="dp">1.234 DP</span><span class="av"><img src="${IMG(57116033)}"></span></div></header>`;
  const tabs = `<nav class="tabs">${pages
    .map((p) => `<a class="${p === active ? "on" : ""}"><b></b>${p}</a>`)
    .join("")}</nav>`;
  document.body.insertAdjacentHTML("afterbegin", top);
  document.body.insertAdjacentHTML("beforeend", tabs);
  for (const img of document.querySelectorAll("img[data-card]"))
    img.src = IMG(img.dataset.card, img.dataset.size || "m");
}
