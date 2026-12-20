import type { Page } from "@playwright/test";

export function pageProblems(page: Page) {
  return page.evaluate(() => {
    const found: string[] = [];
    const root = document.documentElement;
    if (root.scrollWidth > root.clientWidth) found.push("página mais larga que a tela");
    for (const element of document.querySelectorAll<HTMLElement>("*")) {
      const style = getComputedStyle(element);
      const tall =
        style.position === "sticky" && element.getBoundingClientRect().height > innerHeight;
      if (tall && !["auto", "scroll"].includes(style.overflowY))
        found.push(`painel parado mais alto que a tela: ${element.className}`);
    }
    for (const dialog of document.querySelectorAll("dialog:not([open])")) {
      if (getComputedStyle(dialog).display !== "none")
        found.push(`diálogo fechado aparecendo: ${dialog.className}`);
    }
    const rows = new Set(
      [...document.querySelectorAll(".mainnav a")].map((link) =>
        Math.round(link.getBoundingClientRect().top),
      ),
    );
    if (rows.size > 1) found.push("menu do topo em mais de uma linha");
    const brand = document.querySelector(".topbar .brand")?.getBoundingClientRect();
    const account = document.querySelector(".topbar .account")?.getBoundingClientRect();
    if (brand && account && Math.abs(brand.top - account.top) < 8 && brand.right > account.left)
      found.push("marca e conta se sobrepõem");
    return found;
  });
}

export function reportButtonProblems(page: Page) {
  return page.evaluate(() => {
    const found: string[] = [];
    const report = document.querySelector(".report-button")?.getBoundingClientRect();
    if (!report) return found;
    scrollTo(0, document.documentElement.scrollHeight);
    const targets = "a[href], button, input, select, textarea, summary, img, [tabindex='0']";
    for (const element of document.querySelectorAll(targets)) {
      if (
        element.closest(".report-button") ||
        element.closest("dialog")?.matches(":modal") ||
        element.closest("[aria-hidden='true']")
      )
        continue;
      const box = element.getBoundingClientRect();
      const covered =
        box.width > 0 &&
        box.left < report.right &&
        box.right > report.left &&
        box.top < report.bottom &&
        box.bottom > report.top;
      if (covered) found.push(`botão de report em cima de: ${element.outerHTML.slice(0, 60)}`);
    }
    const footer = document.querySelector(".site-footer")?.getBoundingClientRect();
    if (footer && footer.bottom > report.top) found.push("rodapé embaixo do botão de report");
    scrollTo(0, 0);
    return found;
  });
}

export function boxProblems(page: Page) {
  return page.evaluate(() => {
    const found = new Set<string>();
    const width = document.documentElement.clientWidth;
    const modals = [...document.querySelectorAll("dialog")].filter((dialog) =>
      dialog.matches(":modal"),
    );
    const scope: Element = modals.at(-1) ?? document.body;
    const controls = "a[href], button, input, select, textarea, summary";

    const name = (element: Element) => {
      const text = (element.textContent ?? "").trim().replace(/\s+/g, " ").slice(0, 30);
      const classes = typeof element.className === "string" ? element.className.trim() : "";
      const kind = classes ? `${element.tagName.toLowerCase()}.${classes.split(/\s+/)[0]}` : "";
      return `${kind || element.tagName.toLowerCase()} "${text}"`;
    };
    const shown = (element: Element) =>
      element.checkVisibility({ opacityProperty: true, visibilityProperty: true });
    const scrollsSideways = (element: Element) =>
      ["auto", "scroll"].includes(getComputedStyle(element).overflowX) &&
      element.scrollWidth > element.clientWidth;
    const clipsContent = (element: Element) => {
      const style = getComputedStyle(element);
      return style.overflowX !== "visible" || style.overflowY !== "visible";
    };
    const floats = (element: Element, until: Element | null) => {
      for (let node: Element | null = element; node && node !== until; node = node.parentElement) {
        if (["absolute", "fixed", "sticky"].includes(getComputedStyle(node).position)) return true;
      }
      return false;
    };
    const textBox = (element: Element) => {
      const range = document.createRange();
      let box: DOMRect | null = null;
      for (const node of element.childNodes) {
        if (node.nodeType !== Node.TEXT_NODE || !node.textContent?.trim()) continue;
        range.selectNodeContents(node);
        const part = range.getBoundingClientRect();
        if (part.width < 1 || part.height < 1) continue;
        box = box
          ? new DOMRect(
              Math.min(box.left, part.left),
              Math.min(box.top, part.top),
              Math.max(box.right, part.right) - Math.min(box.left, part.left),
              Math.max(box.bottom, part.bottom) - Math.min(box.top, part.top),
            )
          : part;
      }
      return box;
    };
    const visiblePart = (element: Element, box: DOMRect) => {
      let { left, top, right, bottom } = box;
      for (
        let node = element.parentElement;
        node && node !== document.body;
        node = node.parentElement
      ) {
        if (!clipsContent(node)) continue;
        const clip = node.getBoundingClientRect();
        left = Math.max(left, clip.left);
        right = Math.min(right, clip.right);
        top = Math.max(top, clip.top);
        bottom = Math.min(bottom, clip.bottom);
      }
      return new DOMRect(left, top, Math.max(0, right - left), Math.max(0, bottom - top));
    };
    const overlaps = (a: DOMRect, b: DOMRect) =>
      Math.min(a.right, b.right) - Math.max(a.left, b.left) > 2 &&
      Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top) > 2;

    if (scope !== document.body) {
      const box = scope.getBoundingClientRect();
      if (box.left < -1 || box.right > width + 1)
        found.add(`janela mais larga que a tela: ${name(scope)}`);
      if (box.top < -1 || box.bottom > innerHeight + 1)
        found.add(`janela mais alta que a tela: ${name(scope)}`);
    }

    const items: { element: Element; box: DOMRect }[] = [];
    for (const element of scope.querySelectorAll("*")) {
      if (!shown(element) || element.closest(".visually-hidden, .skip-link")) continue;
      const text = textBox(element);
      const isControl = element.matches(controls);
      if (!text && !isControl) continue;
      const box = text ?? element.getBoundingClientRect();
      if (box.width < 2 || box.height < 2) continue;

      let sideways = false;
      for (let node = element.parentElement; node; node = node.parentElement) {
        if (scrollsSideways(node)) sideways = true;
      }
      if (!sideways && (box.left < -1 || box.right > width + 1))
        found.add(`fora da tela: ${name(element)}`);

      if (text) {
        const style = getComputedStyle(element);
        const ellipsis = style.textOverflow === "ellipsis";
        const cut = element.scrollWidth > element.clientWidth + 1 && clipsContent(element);
        if (cut && !ellipsis) found.add(`texto cortado: ${name(element)}`);
        const visible = visiblePart(element, text);
        const lost = visible.height < 1 ? 0 : text.width - visible.width;
        if (!ellipsis && !sideways && lost > 2 && !element.closest("[aria-hidden='true']"))
          found.add(`texto cortado pela caixa de fora: ${name(element)}`);
        const control = element.closest(controls);
        if (control && control !== element && !floats(element, control)) {
          const outer = control.getBoundingClientRect();
          if (visible.left < outer.left - 1 || visible.right > outer.right + 1)
            found.add(`texto sai do botão: ${name(control)}`);
        }
      }
      if (element.closest("[aria-hidden='true']")) continue;
      if (text) items.push({ element, box: visiblePart(element, text) });
      if (isControl)
        items.push({ element, box: visiblePart(element, element.getBoundingClientRect()) });
    }

    for (const [index, a] of items.entries()) {
      for (const b of items.slice(index + 1)) {
        if (a.element.contains(b.element) || b.element.contains(a.element)) continue;
        if (!overlaps(a.box, b.box)) continue;
        let common: Element | null = a.element.parentElement;
        while (common && !common.contains(b.element)) common = common.parentElement;
        if (floats(a.element, common) || floats(b.element, common)) continue;
        found.add(`um em cima do outro: ${name(a.element)} e ${name(b.element)}`);
      }
    }
    return [...found];
  });
}

export async function layoutProblems(page: Page) {
  return [
    ...(await pageProblems(page)),
    ...(await boxProblems(page)),
    ...(await reportButtonProblems(page)),
  ];
}
