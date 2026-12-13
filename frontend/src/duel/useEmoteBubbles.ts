import { useState, useEffect } from "react";
import { type EmotePlayer, EMOTE_MS, visibleEmotes } from "./emotes.ts";

export function useEmoteBubbles(players: EmotePlayer[]) {
  const [now, setNow] = useState(() => Date.now());
  const latest = Math.max(0, ...players.map((player) => Date.parse(player.emote_at ?? "") || 0));
  useEffect(() => {
    const wait = latest + EMOTE_MS - Date.now();
    if (wait <= 0) return;
    const timer = setTimeout(() => setNow(Date.now()), wait + 50);
    return () => clearTimeout(timer);
  }, [latest]);
  return visibleEmotes(players, Math.max(now, latest));
}
