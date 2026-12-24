import type { Params, UIMatch } from "react-router";

type RouteHandle = { title?: string | ((params: Params) => string) };

let navigated = false;

export function markNavigation() {
  navigated = true;
}

export function pageTitle(brand: string, title?: string) {
  return title ? `${title} · ${brand}` : brand;
}

export function routeTitle(brand: string, matches: UIMatch[]) {
  const match = matches.at(-1);
  const title = (match?.handle as RouteHandle | undefined)?.title;
  return pageTitle(brand, typeof title === "function" ? title(match?.params ?? {}) : title);
}

export function focusHeading() {
  if (!navigated) return;
  const target = location.hash && document.getElementById(location.hash.slice(1));
  if (target) {
    target.scrollIntoView({ block: "center" });
    target.focus({ preventScroll: true });
    return;
  }
  const heading = document.querySelector<HTMLElement>("main h1");
  if (!heading) return;
  heading.tabIndex = -1;
  heading.focus();
}
