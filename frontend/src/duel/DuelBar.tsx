import { useState, useEffect, type ReactNode, useRef } from "react";
import { clock } from "./time.ts";
import { type StatusProps, resultTitle } from "./status.ts";
import { BusyButton } from "../BusyButton.tsx";

function useNow() {
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => {
    const timer = setInterval(() => setNow(Date.now()), 1000);
    return () => clearInterval(timer);
  }, []);
  return now;
}

export function DuelBar(
  props: StatusProps & { children?: ReactNode; chain?: ReactNode; offline?: boolean },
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
        <Timers key={state.deadline_at ?? "sem-prazo"} {...props} />
      )}
      {props.chain && <span className="duel-bar-chain">{props.chain}</span>}
      <span className="duel-bar-actions">
        {props.children}
        {!finished && <SurrenderButton {...props} />}
      </span>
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
  const now = useNow();
  const { deadline_at: deadline, ends_at: ends } = props.state;
  const left = deadline ? Date.parse(deadline) - now : null;
  const asked = useRef(false);
  const { onTimeUp } = props;
  useEffect(() => {
    if (left === null || left > 0 || asked.current) return;
    asked.current = true;
    onTimeUp();
  }, [left, onTimeUp]);
  if (left === null && !ends) return <p className="duel-timers">Sem limite de tempo</p>;
  return (
    <p className="duel-timers">
      {left !== null && (
        <span role="timer" className={left < 15_000 ? "urgent" : undefined}>
          Resposta: {clock(left)}
        </span>
      )}
      {ends && <span role="timer">Duelo: {clock(Date.parse(ends) - now)}</span>}
    </p>
  );
}

function SurrenderButton(props: StatusProps) {
  const dialog = useRef<HTMLDialogElement>(null);
  return (
    <>
      <BusyButton
        type="button"
        className="secondary"
        busy={props.surrendering}
        onClick={() => dialog.current?.showModal()}
      >
        Desistir
      </BusyButton>
      <dialog
        ref={dialog}
        className="pile-dialog"
        closedby="any"
        aria-labelledby="surrender-title"
        onClose={() => {
          if (dialog.current?.returnValue === "surrender") props.onSurrender();
          if (dialog.current) dialog.current.returnValue = "";
        }}
      >
        <h2 id="surrender-title">Desistir do duelo?</h2>
        <p>Você perde, e a sala volta a esperar os dois ficarem prontos.</p>
        <form method="dialog" className="dialog-actions">
          <button type="submit" value="" className="secondary">
            Continuar jogando
          </button>
          <BusyButton type="submit" value="surrender" className="danger" busy={props.surrendering}>
            Desistir
          </BusyButton>
        </form>
      </dialog>
    </>
  );
}
