import { useState } from "react";
import { DuelTable } from "../duel/DuelTable.tsx";
import type { Lesson, LessonSummary } from "./api.ts";
import { glowingPlaces, sameAnswer } from "./answers.ts";
import { LessonEnd } from "./LessonEnd.tsx";
import { LessonGuide } from "./LessonGuide.tsx";

const NO_CHAIN_SETTINGS = {
  chainMode: "auto" as const,
  setChainMode: () => undefined,
  selfChain: false,
  setSelfChain: () => undefined,
  chooseOrder: false,
  setChooseOrder: () => undefined,
  holding: false,
  setHolding: () => undefined,
};
const NO_EMOTES = { pending: false, send: () => undefined };

export function LessonTable({
  lesson,
  you,
  visitor,
  next,
}: {
  lesson: Lesson;
  you: string;
  visitor: boolean;
  next?: LessonSummary;
}) {
  const [attempt, setAttempt] = useState(() => Date.now());
  const [index, setIndex] = useState(0);
  const [help, setHelp] = useState(false);
  const [wrong, setWrong] = useState(false);
  const step = lesson.steps[index];
  const state = step?.state ?? lesson.end;
  const alone = Boolean(step?.alone) && !help;
  const goTo = (value: number) => {
    setIndex(value);
    setHelp(false);
    setWrong(false);
  };
  return (
    <DuelTable
      match={{
        ...state,
        id: attempt,
        players: [
          { team: 0, nickname: you, sleeve: "original" },
          { team: 1, nickname: "Oponente", sleeve: "original" },
        ],
        view: { ...state.view, cards: lesson.cards },
      }}
      ownCards
      pending={false}
      offline={false}
      error={
        wrong && step && !("command" in step.answer)
          ? "Não é essa. Leia o passo de novo."
          : undefined
      }
      onAnswer={(answer) => {
        if (step && sameAnswer(answer, step.answer)) return goTo(index + 1);
        setWrong(true);
        setHelp(true);
      }}
      onRefresh={() => undefined}
      chainSettings={NO_CHAIN_SETTINGS}
      say={NO_EMOTES}
      surrendering={false}
      onSurrender={() => undefined}
      tip={step && !alone ? step.text : undefined}
      glow={step && !alone ? glowingPlaces(step.state.view.prompt, step.answer) : undefined}
      phase={step && !alone && !("index" in step.answer) ? String(step.answer.command) : undefined}
      guide={
        <LessonGuide
          name={lesson.name}
          step={Math.min(index + 1, lesson.steps.length)}
          steps={lesson.steps.length}
          text={step?.text ?? lesson.ending}
          alone={alone}
          wrong={wrong}
          onHint={() => setHelp(true)}
        />
      }
      ending={
        <LessonEnd
          name={lesson.name}
          ending={lesson.ending}
          prize={visitor ? undefined : 100}
          next={next}
          visitor={visitor}
          onRepeat={() => {
            setAttempt(Date.now());
            goTo(0);
          }}
        />
      }
    />
  );
}
