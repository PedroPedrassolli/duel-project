import { useState } from "react";
import { type MatchState } from "./api.ts";
import { isCommandPrompt, noAttackers, phaseCommands } from "./commands.ts";
import { BusyButton } from "../BusyButton.tsx";
import { normalSummonNote } from "./normalSummon.ts";

export function TurnActions(props: {
  state: MatchState;
  names: string[];
  pending: boolean;
  error?: string;
  title?: string;
  phase?: string;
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
            className={phaseClass(item.command, props.phase)}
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

function phaseClass(command: string, wanted?: string): string {
  const main = wanted ? command === wanted : command !== "end";
  return main ? "cta" : "secondary";
}
