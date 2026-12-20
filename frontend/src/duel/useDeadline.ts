import { useEffect, useRef, useState } from "react";
import type { MatchState } from "./api.ts";

export function useNow() {
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => {
    const timer = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(timer);
  }, []);
  return now;
}

export function useDeadline(state: MatchState, onTimeUp: () => void) {
  const now = useNow();
  const deadline = state.deadline_at ?? null;
  const left = deadline ? Date.parse(deadline) - now : null;
  const asked = useRef<string | null>(null);
  useEffect(() => {
    if (left === null || left > 0 || asked.current === deadline) return;
    asked.current = deadline;
    onTimeUp();
  }, [left, deadline, onTimeUp]);
  return { left, duel: state.ends_at ? Date.parse(state.ends_at) - now : null };
}
