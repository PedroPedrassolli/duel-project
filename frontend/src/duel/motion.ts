import { useState } from "react";
import type { DuelEvent, Place } from "./api.ts";
import type { Motion } from "./motionSetting.ts";
import { arrowShape } from "./attackArrow.ts";

export const DURATION: Record<Motion, number> = { normal: 300, fast: 150, off: 0 };

export function useFreshEvents(events: DuelEvent[] | undefined): DuelEvent[] {
  const [openedAt, setOpenedAt] = useState<number | null>(null);
  if (openedAt === null && events) setOpenedAt(lastId(events));
  if (openedAt === null || !events) return [];
  return events.filter((event) => event.id > openedAt);
}

export function lastId(events: DuelEvent[]) {
  return events.reduce((last, event) => Math.max(last, event.id), 0);
}

export function lpChanges(events: DuelEvent[]) {
  return lastByTeam(events, "lp");
}

export function lastCoin(events: DuelEvent[]) {
  return events.findLast((event) => event.type === "coin");
}

function lastByTeam(events: DuelEvent[], type: string) {
  const last = new Map<number, DuelEvent>();
  for (const event of events) if (event.type === type) last.set(Number(event.team), event);
  return last;
}

const MONSTERS = 0x04;
const GRAVE = 0x10;

export function play(root: HTMLElement, events: DuelEvent[], you: number, duration: number) {
  for (const event of events) {
    if (event.type === "attack") {
      const attacker = event.attacker as Place;
      const card = root.querySelector(
        `[data-place="${attacker.controller}-${MONSTERS}-${attacker.sequence}"] .card`,
      );
      const step = attacker.controller === you ? "-0.75rem" : "0.75rem";
      card?.animate([{ translate: "0 0" }, { translate: `0 ${step}` }, { translate: "0 0" }], {
        duration,
        easing: "ease-in-out",
      });
      const target = event.target as Place | null;
      const aim = target
        ? root.querySelector(`[data-place="${target.controller}-${MONSTERS}-${target.sequence}"]`)
        : root.querySelector(`[data-lp="${1 - attacker.controller}"]`);
      drawArrow(card, aim, duration * 3);
    }
    const to = event.to as Place | undefined;
    if (event.type === "move" && to?.location === GRAVE) {
      root
        .querySelector(`[data-place="${to.controller}-${GRAVE}"]`)
        ?.animate([{ scale: 1 }, { scale: 1.12 }, { scale: 1 }], { duration, easing: "ease-out" });
    }
  }
}

const SVG = "http://www.w3.org/2000/svg";

function center(element: Element) {
  const box = element.getBoundingClientRect();
  return { x: box.left + box.width / 2, y: box.top + box.height / 2 };
}

function drawArrow(from: Element | null, to: Element | null, lifetime: number) {
  if (!from || !to) return;
  const shape = arrowShape(center(from), center(to));
  const svg = document.createElementNS(SVG, "svg");
  svg.setAttribute("class", "attack-arrow");
  svg.setAttribute("aria-hidden", "true");
  svg.setAttribute("viewBox", `0 0 ${innerWidth} ${innerHeight}`);
  svg.style.setProperty("--arrow-time", `${lifetime}ms`);
  for (const [className, d] of [
    ["arrow-glow", shape.line],
    ["arrow-line", shape.line],
    ["arrow-head", shape.head],
  ] as const) {
    const path = document.createElementNS(SVG, "path");
    path.setAttribute("class", className);
    path.setAttribute("d", d);
    svg.append(path);
  }
  document.body.append(svg);
  setTimeout(() => svg.remove(), lifetime);
}
