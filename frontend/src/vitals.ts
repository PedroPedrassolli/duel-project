import { onFCP, onLCP, onTTFB, type MetricWithAttribution } from "web-vitals/attribution";

type RouteMatch = { route: { path?: string } };
type Router = {
  state: { matches: RouteMatch[] };
  subscribe: (listener: (state: { matches: RouteMatch[] }) => void) => unknown;
};
type Details = Record<string, string | number>;
type Visit = { route: string; metrics: Record<string, number>; details: Details };
type Shift = { value: number; startTime: number; hadRecentInput: boolean; target?: string };
type Shifts = { window: number; first: number; last: number; largest: number; target?: string };
type ElementLike = {
  nodeType: number;
  nodeName: string;
  id?: string;
  classList?: Iterable<string>;
  parentNode?: ElementLike | null;
};
type LayoutShiftEntry = PerformanceEntry & {
  value: number;
  hadRecentInput: boolean;
  sources?: { node?: ElementLike | null }[];
};

const MAX_TARGET = 120;
const SHIFT_GAP = 1000;
const SHIFT_WINDOW = 5000;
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
  }
  return details;
}

export function selectorOf(node: ElementLike | null | undefined) {
  let selector = "";
  while (node && node.nodeType === 1) {
    const name = node.nodeName.toLowerCase();
    const part = node.id ? `#${node.id}` : [name, ...(node.classList ?? [])].join(".");
    if (selector.length + part.length >= MAX_TARGET) return selector || shortened(part);
    selector = selector ? `${part}>${selector}` : part;
    if (node.id || name === "body") break;
    node = node.parentNode;
  }
  return selector || undefined;
}

export const newShifts = (): Shifts => ({ window: 0, first: 0, last: 0, largest: 0 });

export function addShift(visit: Visit, shifts: Shifts, shift: Shift) {
  if (shift.hadRecentInput) return;
  const apart = shift.startTime - shifts.last > SHIFT_GAP;
  const long = shift.startTime - shifts.first > SHIFT_WINDOW;
  if (shifts.window === 0 || apart || long) {
    Object.assign(shifts, newShifts(), { first: shift.startTime });
  }
  shifts.window += shift.value;
  shifts.last = shift.startTime;
  if (shift.value > shifts.largest) {
    shifts.largest = shift.value;
    shifts.target = shortened(shift.target);
  }
  if (shifts.window < (visit.metrics.CLS ?? 0)) return;
  visit.metrics.CLS = shifts.window;
  if (shifts.target) visit.details.cls_target = shifts.target;
  else delete visit.details.cls_target;
}

export function addInteraction(visit: Visit, duration: number) {
  visit.metrics.INP = Math.max(visit.metrics.INP ?? 0, duration);
}

function deviceKind() {
  return matchMedia("(pointer: coarse)").matches ? "mobile" : "desktop";
}

function observe(
  type: string,
  read: (entry: PerformanceEntry) => void,
  options: PerformanceObserverInit = {},
) {
  try {
    const observer = new PerformanceObserver((list) => list.getEntries().forEach(read));
    observer.observe({ type, buffered: true, ...options });
    return () => observer.takeRecords().forEach(read);
  } catch {
    return () => undefined;
  }
}

export function watchVitals(landing: RouteMatch[], router: Router) {
  if (navigator.webdriver) return;
  const device = deviceKind();
  const fresh = (route: string): Visit => ({ route, metrics: {}, details: {} });
  const first = fresh(routePattern(landing));
  let current = first;
  let shifts = newShifts();
  let waiting = [first];

  const readShift = (entry: PerformanceEntry) => {
    const shift = entry as LayoutShiftEntry;
    const source = shift.sources?.find((item) => item.node?.nodeType === 1);
    addShift(current, shifts, {
      value: shift.value,
      startTime: shift.startTime,
      hadRecentInput: shift.hadRecentInput,
      target: selectorOf(source?.node),
    });
  };
  const readInteraction = (entry: PerformanceEntry) => {
    const event = entry as PerformanceEventTiming;
    if (event.entryType === "first-input" || event.interactionId > 0) {
      addInteraction(current, event.duration);
    }
  };
  const pending = [
    observe("layout-shift", readShift),
    observe("event", readInteraction, { durationThreshold: 40 }),
    observe("first-input", readInteraction),
  ];
  const catchUp = () => pending.forEach((read) => read());

  const show = (state: { matches: RouteMatch[] }) => {
    const route = routePattern(state.matches);
    if (route === current.route) return;
    catchUp();
    current = waiting.find((visit) => visit.route === route) ?? fresh(route);
    shifts = newShifts();
    if (!waiting.includes(current)) waiting.push(current);
  };
  show(router.state);
  router.subscribe(show);

  document.addEventListener("visibilitychange", () => {
    if (document.visibilityState !== "hidden") return;
    catchUp();
    const measured = waiting.filter((visit) => Object.keys(visit.metrics).length > 0);
    for (const visit of measured) {
      const body = new Blob([JSON.stringify({ ...visit, device })], { type: "application/json" });
      navigator.sendBeacon("/api/vitals", body);
    }
    waiting = waiting.filter((visit) => !measured.includes(visit));
    if (measured.includes(current)) {
      current = fresh(current.route);
      shifts = newShifts();
      waiting.push(current);
    }
  });

  const keep = (metric: MetricWithAttribution) => {
    first.metrics[metric.name] = metric.value;
    Object.assign(first.details, detailsOf(metric));
  };
  for (const watch of [onFCP, onLCP, onTTFB]) watch(keep);
}
