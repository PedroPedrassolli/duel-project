import { type ReactNode } from "react";
import { clock } from "./time.ts";
import { type StatusProps, resultTitle } from "./status.ts";
import { SurrenderButton } from "./SurrenderButton.tsx";
import { useDeadline } from "./useDeadline.ts";

export function DuelBar(
  props: StatusProps & {
    children?: ReactNode;
    chain?: ReactNode;
    offline?: boolean;
    error?: string;
  },
) {
  const { state } = props;
  const finished = state.status === "finished";
  return (
    <div className="duel-bar">
      <p className="duel-status" role="status">
        {finished ? resultTitle(props) : turnText(props)}
      </p>
      {finished ? (
        <p className="duel-timers">Fim do duelo no turno {state.view.turn}.</p>
      ) : (
        <Timers {...props} />
      )}
      {props.chain && <span className="duel-bar-chain">{props.chain}</span>}
      <span className="duel-bar-actions">
        {props.children}
        {!finished && <SurrenderButton {...props} />}
      </span>
      {props.error && (
        <p role="alert" className="form-error duel-bar-error">
          {props.error}
        </p>
      )}
      {props.offline && (
        <p role="alert" className="form-error duel-bar-error">
          Sem conexão com a mesa. Ela se atualiza sozinha quando a conexão voltar.
        </p>
      )}
    </div>
  );
}

function turnText({ state, names }: Pick<StatusProps, "state" | "names">) {
  const waiting = state.view.waiting_for ?? state.view.turn_team;
  return waiting === state.you ? "Sua vez." : `Vez de ${names[waiting]}…`;
}

function Timers(props: StatusProps) {
  const { left, duel } = useDeadline(props.state, props.onTimeUp);
  if (left === null && duel === null) return <p className="duel-timers">Sem limite de tempo</p>;
  return (
    <p className="duel-timers">
      {left !== null && (
        <span role="timer" className={left < 15_000 ? "urgent" : undefined}>
          Resposta: {clock(left)}
        </span>
      )}
      {duel !== null && <span role="timer">Duelo: {clock(duel)}</span>}
    </p>
  );
}
