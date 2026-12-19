const IMG = (code, size = "m") => `https://gx-project-imagens.pages.dev/cards/${size}/${code}.webp`;
function shell(active, visitor = false) {
  const pages = visitor ? ["Início", "Jogar", "Cartas", "Entrar"] : ["Início", "Jogar", "Decks", "Coleção", "Loja"];
  const me = visitor
    ? `<div class="me"><a class="btn" style="min-height:36px">Entrar</a><a class="btn main" style="min-height:36px">Criar conta</a></div>`
    : `<div class="me"><span class="dp">1.234 DP</span><span class="av"><img src="${IMG(57116033)}"></span></div>`;
  const top = `<header class="top"><a class="brand"><i></i>GX Project</a><nav class="nav">${pages
    .map((p) => `<a class="${p === active ? "on" : ""}">${p}</a>`)
    .join("")}</nav>${me}</header>`;
  const tabs = `<nav class="tabs" style="grid-template-columns:repeat(${pages.length},1fr)">${pages
    .map((p) => `<a class="${p === active ? "on" : ""}"><b></b>${p}</a>`)
    .join("")}</nav>`;
  document.body.insertAdjacentHTML("afterbegin", top);
  document.body.insertAdjacentHTML("beforeend", tabs);
  for (const img of document.querySelectorAll("img[data-card]"))
    img.src = IMG(img.dataset.card, img.dataset.size || "m");
}
