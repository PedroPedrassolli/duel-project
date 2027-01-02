import { useEffect, useRef, useState } from "react";
import "./duel.css";
import { Link, useParams, useSearchParams } from "react-router";
import { ApiError } from "../api.ts";
import { useSession } from "../account/api.ts";
import { useMediaQuery } from "../catalog/useMediaQuery.ts";
import { NO_CARDS, NO_PACKS, useCatalog } from "../catalog/api.ts";
import { useCardLanguage } from "../catalog/language.ts";
import { displayName } from "../catalog/cards.ts";
import { arrowNotes } from "./linkArrows.ts";
import { LoadError } from "../LoadError.tsx";
import { PageNotice } from "../PageNotice.tsx";
import { SignInFirst } from "../SignInFirst.tsx";
import { useReplayTurn, type DuelEvent } from "./api.ts";
import { namesOf, portraitsOf } from "./duelists.ts";
import { Board } from "./Board.tsx";
import { PhaseTrack } from "./PhaseTrack.tsx";
import { DuelDetail } from "./DuelDetail.tsx";
import { fieldCards } from "./overlay.ts";
import { withEngineCards } from "./engineCards.ts";
import { ChainStack } from "./ChainStack.tsx";
import { CoinToss } from "./CoinToss.tsx";
import { DuelLog } from "./DuelLog.tsx";
import { lastCoin, lpChanges } from "./motion.ts";
import { useMotion } from "./motionSetting.ts";
import { useTableAnimations } from "./useDuel.ts";

const NO_EVENTS: DuelEvent[] = [];
const NORMAL_STEP_MS = 1500;
const SPEEDS: [string, number][] = [
  ["Normal", NORMAL_STEP_MS],
  ["Rápida", NORMAL_STEP_MS / 2],
  ["Muito rápida", NORMAL_STEP_MS / 5],
];

export function ReplayPage() {
  const id = useParams().id ?? "";
  const side = useSearchParams()[0].get("lado");
  const session = useSession();
  const user = session.data?.user;
  const wide = useMediaQuery("(width >= 72rem)");
  const [turn, setTurn] = useState(1);
  const [frame, setFrame] = useState(0);
  const [forward, setForward] = useState(false);
  const [playing, setPlaying] = useState(false);
  const [stepMs, setStepMs] = useState(NORMAL_STEP_MS);
  const replay = useReplayTurn(id, turn, side, Boolean(user));
  const catalog = useCatalog();
  const [language] = useCardLanguage();
  const [selected, setSelected] = useState<number | null>(null);
  const packs = catalog.data?.packNames ?? NO_PACKS;

  const data = replay.data;
  const frames = data?.frames ?? [];
  const cards = withEngineCards(
    catalog.data?.byCode ?? NO_CARDS,
    (data?.frames ?? []).map((item) => item.view.cards),
  );
  const last = frames.length - 1;
  const loading = replay.isPlaceholderData;
  const wanted = frame < 0 ? last : Math.min(frame, last);
  const index = loading ? (frame < 0 ? 0 : last) : wanted;
  const turns = data?.turns ?? 1;
  const atStart = turn === 1 && index <= 0;
  const atEnd = turn >= turns && index >= last;
  const [saved] = useMotion();
  const motion = saved === "normal" && stepMs < NORMAL_STEP_MS ? "fast" : saved;
  const events = frames[index]?.view.events ?? NO_EVENTS;
  const fresh = forward && !loading ? events : NO_EVENTS;
  const page = useRef<HTMLElement>(null);
  useTableAnimations(page, motion, Boolean(data), fresh, data?.you ?? 0);

  function next() {
    setForward(true);
    if (index < last) return setFrame(index + 1);
    if (turn < turns) {
      setTurn(turn + 1);
      return setFrame(0);
    }
    setPlaying(false);
  }

  function previous() {
    setForward(false);
    if (index > 0) return setFrame(index - 1);
    if (turn > 1) {
      setTurn(turn - 1);
      setFrame(-1);
    }
  }

  useEffect(() => {
    if (!playing || loading) return;
    const timer = setTimeout(next, stepMs);
    return () => clearTimeout(timer);
  });

  if (session.isSuccess && !user) {
    return <SignInFirst title="Replay" reason="para ver o replay" />;
  }
  if (replay.error) {
    const status = replay.error instanceof ApiError ? replay.error.status : 0;
    const gone = status === 404;
    return (
      <PageNotice title="Replay">
        {gone && (
          <p role="alert">Este replay não existe mais: os replays ficam 7 dias e depois somem.</p>
        )}
        {status === 409 && <p role="alert">{replay.error.message}</p>}
        {!gone && status !== 409 && <LoadError what="o replay" query={replay} />}
        <p>
          {gone ? (
            <Link to="/replays">Ver os seus replays</Link>
          ) : (
            <Link to={`/duelo/${id}`}>Voltar para o duelo</Link>
          )}
        </p>
      </PageNotice>
    );
  }
  const current = frames[index];
  if (!data || !current) {
    return (
      <PageNotice title="Replay">
        <p role="status">Carregando o replay…</p>
      </PageNotice>
    );
  }

  const names = namesOf(data.players);
  const boardProps = {
    view: current.view,
    names,
    portraits: portraitsOf(data.players),
    cards,
    language,
    onCard: setSelected,
    lpChanges: motion === "off" ? undefined : lpChanges(fresh),
  };
  return (
    <main className="page duel-page replay-page" ref={page}>
      <h1 className="visually-hidden">Replay do duelo de {names.join(" contra ")}</h1>
      <Board {...boardProps} track={!wide} />
      {!wide && current.view.links && <PhaseTrack {...boardProps} track={false} slot={false} />}
      <CoinToss event={motion === "off" ? undefined : lastCoin(fresh)} names={names} />
      <div className="duel-status-area replay-controls">
        <p className="duel-status">
          Turno {turn} de {turns}
        </p>
        <p>
          Lance {index + 1} de {frames.length}
        </p>
        <p className="replay-buttons">
          <button type="button" className="secondary" disabled={atStart} onClick={previous}>
            Anterior
          </button>
          <button type="button" disabled={atEnd} onClick={() => setPlaying(!playing)}>
            {playing ? "Pausar" : "Reproduzir"}
          </button>
          <button type="button" className="secondary" disabled={atEnd} onClick={next}>
            Próximo
          </button>
        </p>
        <p className="replay-jump">
          <label htmlFor="replay-turn">Ir para o turno</label>
          <select
            id="replay-turn"
            value={turn}
            onChange={(event) => {
              setForward(false);
              setTurn(Number(event.target.value));
              setFrame(0);
            }}
          >
            {Array.from({ length: turns }, (_, item) => (
              <option key={item + 1} value={item + 1}>
                {item + 1}
              </option>
            ))}
          </select>
          <label htmlFor="replay-speed">Velocidade</label>
          <select
            id="replay-speed"
            value={stepMs}
            onChange={(event) => setStepMs(Number(event.target.value))}
          >
            {SPEEDS.map(([label, ms]) => (
              <option key={ms} value={ms}>
                {label}
              </option>
            ))}
          </select>
        </p>
        <p>
          <Link to={`/duelo/${id}`}>Voltar para o resultado</Link>
        </p>
      </div>
      <DuelDetail
        code={selected}
        cards={cards}
        packs={packs}
        field={fieldCards(selected, current.view.sides)}
        arrows={arrowNotes({
          code: selected,
          sides: current.view.sides,
          cards,
          nameOf: (code) => {
            const card = cards.get(code);
            return card ? displayName(card, language) : `Carta ${code}`;
          },
        })}
        language={language}
        onClose={() => setSelected(null)}
      />
      <div className="duel-side">
        {wide && <PhaseTrack {...boardProps} track={false} slot={false} />}
        <ChainStack
          chain={current.view.chain ?? []}
          you={data.you}
          names={names}
          cards={cards}
          language={language}
        />
        <DuelLog
          events={frames.slice(0, index + 1).flatMap((item) => item.view.events ?? [])}
          you={data.you}
          names={names}
          cards={cards}
          language={language}
        />
      </div>
    </main>
  );
}
