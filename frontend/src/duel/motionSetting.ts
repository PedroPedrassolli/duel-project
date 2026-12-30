import { PERSONAL } from "../browserData.ts";
import { readPreference, usePreference } from "../preferences.ts";

export type Motion = "normal" | "fast" | "off";

export const MOTIONS: [Motion, string][] = [
  ["normal", "Normais"],
  ["fast", "Rápidas"],
  ["off", "Desligadas"],
];

export const LESS_MOTION = "(prefers-reduced-motion: reduce)";

function motionFrom(stored: string | null): Motion {
  return stored === "fast" || stored === "off" ? stored : "normal";
}

export function savedMotion(): Motion {
  return motionFrom(readPreference(PERSONAL.motion));
}

export function useMotion(): [Motion, (value: Motion) => void] {
  return usePreference(PERSONAL.motion, motionFrom);
}

export function useShortcuts(): [boolean, (on: boolean) => void] {
  const [stored, store] = usePreference(PERSONAL.shortcuts, (value) =>
    value === "off" ? "off" : "on",
  );
  return [stored === "on", (on) => store(on ? "on" : "off")];
}
