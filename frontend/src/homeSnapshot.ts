import { PERSONAL } from "./browserData.ts";
import type { Character } from "./characters/api.ts";
import { forgetPreference, readPreference, savePreference } from "./preferences.ts";

export type HomeSnapshot = {
  user: number;
  nickname: string;
  savedAt: number;
  characters: Character[];
  collection?: { owned: number; cards: number };
  challenges?: { done: number; total: number };
  shop?: { balance: number; newPacks: number };
};

export const SNAPSHOT_MAX_AGE_MS = 14 * 24 * 60 * 60 * 1000;

const valid = (snapshot: HomeSnapshot | null): snapshot is HomeSnapshot =>
  typeof snapshot?.user === "number" &&
  typeof snapshot.nickname === "string" &&
  Array.isArray(snapshot.characters);

export function parseHomeSnapshot(stored: string | null, now: number) {
  try {
    const snapshot = JSON.parse(stored ?? "null") as HomeSnapshot | null;
    return valid(snapshot) && now - snapshot.savedAt < SNAPSHOT_MAX_AGE_MS ? snapshot : null;
  } catch {
    return null;
  }
}

export const readHomeSnapshot = () => parseHomeSnapshot(readPreference(PERSONAL.home), Date.now());

export const saveHomeSnapshot = (snapshot: Omit<HomeSnapshot, "savedAt">) =>
  savePreference(PERSONAL.home, JSON.stringify({ ...snapshot, savedAt: Date.now() }));

export const forgetHomeSnapshot = () => forgetPreference(PERSONAL.home);
