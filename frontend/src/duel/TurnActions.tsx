import { useState } from "react";
import { type MatchState } from "./api.ts";
import { isCommandPrompt, noAttackers, phaseCommands } from "./commands.ts";
import { BusyButton } from "../BusyButton.tsx";
import { normalSummonNote } from "./normalSummon.ts";
import type { TableTask } from "./tableTask.ts";
import { TaskButton } from "./TaskButton.tsx";

export function TurnActions(props: {
  state: MatchState;
  names: string[];
  pending: boolean;
  error?: string;
  title?: string;
  task?: TableTask;
  onAnswer: (response: Record<string, unknown>) => void;
  onAllCommands: () => void;
  onRespond: () => void;
  onResult: () => void;
  onSkip?: () => void;
}) {
  const { state } = props;
  const [tapped, setTapped] = useState<string>();
  const prompt = state.status === "dueling" ? state.view.prompt : undefined;
  let content;
  if (state.status === "finished") {
    content = (
      <button type="button" className="cta" onClick={props.onResult}>
        Ver o resultado
      </button>
    );
  } else if (prompt && isCommandPrompt(prompt)) {
    content = (
      <>
        {noAttackers(prompt) && <p className="turn-note">Nenhum monstro seu pode atacar agora.</p>}
        <NormalSummonNote text={normalSummonNote(prompt, state.view.events, state.you)} />
        {phaseCommands(prompt).map((item) => (
          <BusyButton
            key={item.command}
            type="button"
            className={item.command === "end" ? "secondary" : "cta"}
            busy={props.pending && tapped === item.command}
            disabled={props.pending}
            onClick={() => {
              setTapped(item.command);
              props.onAnswer({ command: item.command });
            }}
          >
            {item.label}
          </BusyButton>
        ))}
        <button type="button" className="secondary" onClick={props.onAllCommands}>
          Todas as ações
        </button>
      </>
    );
  } else if (prompt && props.task) {
    const { heading, line, back } = props.task;
    content = (
      <>
        <p className="turn-task" role="status">
          <strong>{heading}</strong> {line}
        </p>
        <TaskButton task={props.task} pending={props.pending} />
        {back && (
          <button
            type="button"
            className="secondary"
            disabled={props.pending || back.disabled}
            onClick={back.run}
          >
            {back.label}
          </button>
        )}
      </>
    );
  } else if (prompt && props.title) {
    content = (
      <button type="button" className="cta" onClick={props.onRespond}>
        Responder: {props.title}
      </button>
    );
  } else {
    const waiting = state.view.waiting_for ?? state.view.turn_team;
    content = (
      <>
        <span className="turn-waiting">Esperando {props.names[waiting]}…</span>
        {props.onSkip && (
          <button
            type="button"
            className="secondary"
            aria-label={`Pular a jogada de ${props.names[waiting]}`}
            onClick={props.onSkip}
          >
            Pular
          </button>
        )}
      </>
    );
  }
  return (
    <div className="turn-actions">
      {content}
      {props.error && (
        <p role="alert" className="form-error duel-error">
          {props.error}
        </p>
      )}
    </div>
  );
}

function NormalSummonNote({ text }: { text?: string }) {
  return text ? <p className="turn-note">{text}</p> : null;
}
