import { useEffect, useEffectEvent, useState } from "react";
import type { Frame, MatchState } from "./api.ts";
import type { Motion } from "./motionSetting.ts";
import { animationTime, DURATION } from "./motion.ts";
import { SEEN_STEP } from "../browserData.ts";

const STEP_MS: Record<Motion, number> = { normal: 1000, fast: 500, off: 0 };
const UNHURRIED_STEPS = 6;
const SHORTEST_STEP = 0.4;

const NO_FRAMES: Frame[] = [];

export function stepTimes(frames: Frame[], motion: Motion) {
  const step = STEP_MS[motion];
  const pace = step * Math.max(SHORTEST_STEP, UNHURRIED_STEPS / frames.length);
  return frames.map((frame) => {
    const animation = animationTime(frame.view.events ?? [], DURATION[motion]);
    return Math.min(step, Math.max(pace, animation));
  });
}

export function playFrames(frames: Frame[], times: number[], show: (frame: Frame | null) => void) {
  let start = 0;
  const timers = [...frames, null].map((frame, index) => {
    const timer = setTimeout(() => show(frame), start);
    start += times[index] ?? 0;
    return timer;
  });
  return () => timers.forEach((timer) => clearTimeout(timer));
}

export function shownState(state: MatchState, frame: Frame): MatchState {
  const step = frame.view.events ?? [];
  const before = step[0]?.id ?? 0;
  return {
    ...state,
    status: "dueling",
    view: {
      ...frame.view,
      waiting_for: 1 - state.you,
      events: [...(state.view.events ?? []).filter((event) => event.id < before), ...step],
    },
  };
}

function seenStep(id: number) {
  try {
    return Number(sessionStorage.getItem(`${SEEN_STEP}-${id}`) ?? 0);
  } catch {
    return 0;
  }
}

function saveSeen(id: number, step: number) {
  try {
    sessionStorage.setItem(`${SEEN_STEP}-${id}`, String(step));
    return true;
  } catch {
    return false;
  }
}

export function usePlayback(state: MatchState | undefined, motion: Motion) {
  const frames = state?.frames ?? NO_FRAMES;
  const latest = frames.at(-1)?.step ?? 0;
  const [seen, setSeen] = useState<number | null>(null);
  const [shown, setShown] = useState<number | null>(null);
  if (state && seen === null) setSeen(seenStep(state.id));
  if (seen !== null && motion === "off" && seen < latest) setSeen(latest);
  const queue = seen === null ? NO_FRAMES : frames.filter((frame) => frame.step > seen);
  const playing = queue.length > 0;
  const frame = playing ? (queue.find((item) => item.step === shown) ?? queue[0]) : null;

  const play = useEffectEvent(() => {
    if (state) saveSeen(state.id, latest);
    return playFrames(queue, stepTimes(queue, motion), (next) => {
      if (next) {
        setShown(next.step);
      } else {
        setShown(null);
        setSeen(latest);
      }
    });
  });
  useEffect(() => {
    if (playing) return play();
  }, [playing, latest]);

  return {
    frame,
    skip: () => {
      setShown(null);
      setSeen(latest);
    },
  };
}
