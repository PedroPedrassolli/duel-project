import { useRef, useEffect } from "react";
import { useQueryClient, useMutation } from "@tanstack/react-query";
import { Link, useNavigate } from "react-router";
import { ApiError } from "../api.ts";
import { displayName } from "../catalog/cards.ts";
import { useCardLanguage } from "../catalog/language.ts";
import { Thumb } from "../catalog/Thumb.tsx";
import { roomAction } from "../rooms/api.ts";
import type { MatchState, Rewards, RewardLine } from "./api.ts";
import { formatNumber, listNames } from "../format.ts";
import { queryKeys } from "../queryKeys.ts";
import { type StatusProps, resultTitle } from "./status.ts";
import { BusyButton } from "../BusyButton.tsx";

const REASONS: Record<string, (loser: string) => string> = {
  surrender: (loser) => `${loser} desistiu.`,
  timeout: (loser) => `${loser} deixou o tempo acabar.`,
  time_limit: () => "Acabou o tempo do duelo: ganha quem tem mais PV.",
  admin: () => "A moderação encerrou o duelo, sem prêmio.",
};

export function ResultDialog(props: {
  state: MatchState;
  names: string[];
  open: boolean;
  onClose: () => void;
}) {
  const dialog = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const element = dialog.current;
    if (props.open && element && !element.open) element.showModal();
    if (!props.open && element?.open) element.close();
  }, [props.open]);
  return (
    <dialog
      ref={dialog}
      className="duel-dialog duel-result"
      closedby="any"
      aria-labelledby="result-title"
      onClose={props.onClose}
    >
      {props.open && (
        <>
          <Result {...props} />
          {props.state.character ? (
            <BackToCharacters state={props.state} />
          ) : (
            <BackToRoom code={props.state.room_code} matchId={props.state.id} />
          )}
          <form method="dialog">
            <button type="submit" className="secondary">
              Ver a mesa
            </button>
          </form>
        </>
      )}
    </dialog>
  );
}

function Result({ state, names }: Pick<StatusProps, "state" | "names">) {
  const winner = state.winner_team;
  const loser = winner === null ? "" : winner === state.you ? (names[1 - winner] ?? "") : "Você";
  const reason = REASONS[state.finish_reason ?? ""]?.(loser);
  const outcome = winner === null ? "draw" : winner === state.you ? "win" : "lose";
  return (
    <>
      <h2 id="result-title" className={`result-title ${outcome}`}>
        {resultTitle({ state, names })}
      </h2>
      {reason && <p>{reason}</p>}
      {state.rewards && <RewardsTable rewards={state.rewards} />}
    </>
  );
}

const signed = (value: number) => `${value < 0 ? "−" : "+"}${formatNumber(Math.abs(value))} DP`;

function RewardsTable({ rewards }: { rewards: Rewards }) {
  const rows = (lines: RewardLine[], className?: string) =>
    lines.map((line, index) => (
      <tr key={`${line.key}-${index}`} className={className}>
        <th scope="row">{line.label}</th>
        <td>{signed(line.dp)}</td>
      </tr>
    ));
  const challenges = rewards.challenges ?? [];
  const levelPacks = rewards.level_ups.flatMap((line) => line.packs ?? []);
  return (
    <>
      {rewards.card && <NewCard card={rewards.card} />}
      {rewards.unlocked && (
        <p className="new-challenges">Personagem liberado: {rewards.unlocked.name}.</p>
      )}
      {rewards.missions?.map((mission) => (
        <div key={mission.name} className="new-challenges">
          <p>
            <Link to="/desafios">Missão concluída: {mission.name}</Link>
          </p>
          <p>
            {mission.card
              ? `Você ganhou a carta ${mission.card}.`
              : `Pacotes liberados na loja: ${listNames(mission.packs)}.`}
          </p>
        </div>
      ))}
      {levelPacks.length > 0 && (
        <p className="new-challenges">
          O nível {rewards.level} abriu na <Link to="/loja">loja</Link>: {listNames(levelPacks)}.
        </p>
      )}
      {challenges.length > 0 && (
        <div className="new-challenges">
          <p>
            <Link to="/desafios">
              {challenges.length === 1 ? "Desafio concluído" : "Desafios concluídos"}
            </Link>
          </p>
          <ul>
            {challenges.map((challenge) => (
              <li key={challenge.number}>{challenge.label}</li>
            ))}
          </ul>
        </div>
      )}
      <table className="rewards">
        <caption>DP do duelo</caption>
        <tbody>
          {rows(rewards.lines)}
          {rows(rewards.cuts, "cut")}
          {rows(rewards.daily ?? [], "daily")}
          {rows(rewards.challenge_prizes ?? [], "daily")}
          {rows(rewards.level_ups, "level-up")}
        </tbody>
        <tfoot>
          <tr>
            <th scope="row">Total</th>
            <td>{signed(rewards.total)}</td>
          </tr>
        </tfoot>
      </table>
      <p className="balance">
        Saldo: {formatNumber(rewards.balance)} DP. Nível {rewards.level}.
      </p>
    </>
  );
}

function NewCard({ card }: { card: NonNullable<Rewards["card"]> }) {
  const [language] = useCardLanguage();
  return (
    <div className="new-challenges new-card">
      <Thumb card={card} />
      <p>
        Você ganhou a carta {displayName(card, language)}! Ela já está na{" "}
        <Link to="/colecao">sua coleção</Link>.
      </p>
    </div>
  );
}

function BackToCharacters({ state }: { state: MatchState }) {
  const unlocked = state.rewards?.unlocked;
  return (
    <p className="duel-actions">
      {unlocked && (
        <Link className="cta" to={`/personagens?duelar=${unlocked.id}`}>
          Duelar contra {unlocked.name}
        </Link>
      )}
      <Link
        className={unlocked ? "cta secondary" : "cta"}
        to={`/personagens?duelar=${state.character}`}
      >
        Duelar de novo
      </Link>
      <Link className="cta secondary" to="/personagens">
        Ver os personagens
      </Link>
      <Link className="cta secondary" to={`/duelo/${state.id}/replay`}>
        Ver o replay
      </Link>
      <Link className="cta secondary" to="/">
        Deixar a mesa
      </Link>
      <ReplayKept />
    </p>
  );
}

function ReplayKept() {
  return (
    <span className="hint replay-kept">
      O replay fica 7 dias na lista de <Link to="/replays">replays</Link>.
    </span>
  );
}

function BackToRoom({ code, matchId }: { code?: string | null; matchId: number }) {
  const navigate = useNavigate();
  const client = useQueryClient();
  const rematch = useMutation({
    mutationFn: () => roomAction(code ?? "", "ready", { ready: true }),
    onSuccess: (room) => {
      if (room) client.setQueryData(queryKeys.room(room.code), room);
      navigate(`/salas/${code}`);
    },
  });
  const leave = useMutation({
    mutationFn: () => roomAction(code ?? "", "leave"),
    onSettled: () => {
      void client.invalidateQueries({ queryKey: queryKeys.session });
      navigate("/");
    },
  });
  const closed = rematch.error instanceof ApiError && rematch.error.status === 404;
  return (
    <>
      <p className="duel-actions">
        {code && (
          <BusyButton
            type="button"
            className="cta"
            busy={rematch.isPending}
            onClick={() => rematch.mutate()}
          >
            Revanche
          </BusyButton>
        )}
        <Link className={code ? "cta secondary" : "cta"} to={code ? `/salas/${code}` : "/salas"}>
          {code ? "Voltar para a sala" : "Ver as salas"}
        </Link>
        <Link className="cta secondary" to={`/duelo/${matchId}/replay`}>
          Ver o replay
        </Link>
        {code ? (
          <BusyButton
            type="button"
            className="cta secondary"
            busy={leave.isPending}
            onClick={() => leave.mutate()}
          >
            Deixar a mesa
          </BusyButton>
        ) : (
          <Link className="cta secondary" to="/">
            Deixar a mesa
          </Link>
        )}
        <ReplayKept />
      </p>
      {rematch.error && (
        <p role="alert" className="form-error duel-actions-error">
          {closed ? "O dono fechou a sala." : rematch.error.message}
        </p>
      )}
    </>
  );
}
