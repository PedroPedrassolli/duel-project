import { useState, type ReactNode } from "react";
import { BusyButton } from "../BusyButton.tsx";
import type { MatchState } from "./api.ts";
import { clock } from "./time.ts";
import type { TableTask } from "./tableTask.ts";
import { TaskButton } from "./TaskButton.tsx";
import type { BarMain, TurnBarState } from "./turnBar.ts";
import { UndoIcon } from "./UndoIcon.tsx";
import { useDeadline } from "./useDeadline.ts";

type Props = {
  state: MatchState;
  names: string[];
  bar: TurnBarState;
  title?: string;
  pending: boolean;
  error?: string;
  chain: ReactNode;
  task?: TableTask;
  onAnswer: (response: Record<string, unknown>) => void;
  onAllCommands: () => void;
  onRespond: () => void;
  onResult: () => void;
  onSkip?: () => void;
  onMore: () => void;
  onTimeUp: () => void;
};

export function TurnBar(props: Props) {
  const { bar } = props;
  const live = props.state.status === "dueling";
  return (
    <div className="turn-bar">
      {props.error && (
        <p role="alert" className="form-error turn-bar-error">
          {props.error}
        </p>
      )}
      {props.task?.back ? (
        <button
          type="button"
          className="secondary turn-bar-more"
          aria-label={props.task.back.label}
          disabled={props.pending || props.task.back.disabled}
          onClick={props.task.back.run}
        >
          <UndoIcon />
        </button>
      ) : (
        <button type="button" className="secondary turn-bar-more" onClick={props.onMore}>
          <span aria-hidden="true">···</span>
          <span className="visually-hidden">Mais</span>
        </button>
      )}
      <div className="turn-bar-text">
        <p className="turn-bar-title">
          <span role="status">
            {bar.yours && bar.heading !== "Sua vez" && (
              <span className="visually-hidden">Sua vez: </span>
            )}
            {bar.heading}
          </span>
          {live && <BarClock state={props.state} onTimeUp={props.onTimeUp} />}
        </p>
        <p
          key={bar.alert ? "alerta" : "linha"}
          className="turn-bar-line"
          role={bar.alert ? "alert" : undefined}
        >
          {bar.line}
          {bar.note && <span className="turn-bar-note"> {bar.note}</span>}
        </p>
      </div>
      <div className="turn-bar-main">
        <MainButton {...props} main={bar.main} />
      </div>
    </div>
  );
}

function BarClock(props: { state: MatchState; onTimeUp: () => void }) {
  const { left } = useDeadline(props.state, props.onTimeUp);
  if (left === null) return null;
  return (
    <span role="timer" className={left < 15_000 ? "turn-bar-clock urgent" : "turn-bar-clock"}>
      <span className="visually-hidden">Resposta: </span>
      {clock(left)}
    </span>
  );
}

function MainButton(props: Props & { main: BarMain }) {
  const [tapped, setTapped] = useState<string>();
  const { main, state } = props;
  switch (main.kind) {
    case "result":
      return (
        <button type="button" className="cta" onClick={props.onResult}>
          Ver o resultado
        </button>
      );
    case "skip": {
      const waiting = state.view.waiting_for ?? state.view.turn_team;
      return (
        <button
          type="button"
          className="secondary"
          aria-label={`Pular a jogada de ${props.names[waiting]}`}
          onClick={props.onSkip}
        >
          Pular
        </button>
      );
    }
    case "phase":
      return (
        <BusyButton
          type="button"
          className="cta"
          aria-label={main.command.label}
          busy={props.pending && tapped === main.command.command}
          disabled={props.pending}
          onClick={() => {
            setTapped(main.command.command);
            props.onAnswer({ command: main.command.command });
          }}
        >
          {main.command.short}
        </BusyButton>
      );
    case "all":
      return (
        <button type="button" className="cta" onClick={props.onAllCommands}>
          Todas as ações
        </button>
      );
    case "respond":
      return (
        <button
          type="button"
          className="cta"
          aria-label={props.title ? `Responder: ${props.title}` : undefined}
          onClick={props.onRespond}
        >
          Responder
        </button>
      );
    case "chain":
      return props.chain;
    case "task":
      return props.task && <TaskButton task={props.task} pending={props.pending} />;
  }
}
