import {
  onCLS,
  onFCP,
  onINP,
  onLCP,
  onTTFB,
  type MetricWithAttribution,
} from "web-vitals/attribution";

type RouteMatch = { route: { path?: string } };
type Details = Record<string, string | number>;

const MAX_TARGET = 120;
const NAVIGATIONS = [
  "navigate",
  "reload",
  "back-forward",
  "back-forward-cache",
  "prerender",
  "restore",
];

export function routePattern(matches: RouteMatch[]) {
  const parts = matches
    .map((match) => match.route.path ?? "")
    .filter((path) => path && path !== "/");
  return `/${parts.join("/")}`;
}

const shortened = (selector: string | undefined) => selector?.slice(0, MAX_TARGET);

export function detailsOf(metric: MetricWithAttribution): Details {
  const details: Details = {};
  if (metric.name === "TTFB") {
    const parts = metric.attribution;
    if (NAVIGATIONS.includes(metric.navigationType)) details.navigation = metric.navigationType;
    details.ttfb_wait = Math.round(parts.waitingDuration + parts.cacheDuration);
    details.ttfb_dns = Math.round(parts.dnsDuration);
    details.ttfb_connection = Math.round(parts.connectionDuration);
    details.ttfb_request = Math.round(parts.requestDuration);
  } else if (metric.name === "LCP") {
    details.lcp_load_delay = Math.round(metric.attribution.resourceLoadDelay);
    details.lcp_load_time = Math.round(metric.attribution.resourceLoadDuration);
    details.lcp_render = Math.round(metric.attribution.elementRenderDelay);
    const element = shortened(metric.attribution.target);
    if (element) details.lcp_target = element;
  } else if (metric.name === "CLS") {
    const element = shortened(metric.attribution.largestShiftTarget);
    if (element) details.cls_target = element;
  }
  return details;
}

function deviceKind() {
  return matchMedia("(pointer: coarse)").matches ? "mobile" : "desktop";
}

export function watchVitals(matches: RouteMatch[]) {
  if (navigator.webdriver) return;
  const route = routePattern(matches);
  const device = deviceKind();
  const metrics: Record<string, number> = {};
  const details: Details = {};
  let sent = false;
  document.addEventListener("visibilitychange", () => {
    if (sent || document.visibilityState !== "hidden" || Object.keys(metrics).length === 0) return;
    sent = true;
    const body = new Blob([JSON.stringify({ route, device, metrics, details })], {
      type: "application/json",
    });
    navigator.sendBeacon("/api/vitals", body);
  });
  const keep = (metric: MetricWithAttribution) => {
    metrics[metric.name] = metric.value;
    Object.assign(details, detailsOf(metric));
  };
  for (const watch of [onCLS, onFCP, onINP, onLCP, onTTFB]) watch(keep);
}
