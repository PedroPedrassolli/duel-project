import { useRef, useState, type ReactNode } from "react";
import "./duel.css";
import { useCharacters } from "../characters/api.ts";
import { useMediaQuery } from "../catalog/useMediaQuery.ts";
import { NO_CARDS, NO_PACKS, useCatalog } from "../catalog/api.ts";
import { useCardLanguage } from "../catalog/language.ts";
import { actionablePlaces } from "./actionable.ts";
import { Board } from "./Board.tsx";
import { CoinToss } from "./CoinToss.tsx";
import { PhaseTrack } from "./PhaseTrack.tsx";
import { commandsByPlace, isCommandPrompt } from "./commands.ts";
import { DuelDetail } from "./DuelDetail.tsx";
import { CardActionsDialog } from "./CardActionsDialog.tsx";
import { CommandsDialog } from "./CommandsDialog.tsx";
import { PromptDialog } from "./PromptDialog.tsx";
import { PlainDialog } from "../PlainDialog.tsx";
import { ChainStack } from "./ChainStack.tsx";
import { DuelLog } from "./DuelLog.tsx";
import { ChainModeButton } from "./ChainModeButton.tsx";
import { withEngineCards } from "./engineCards.ts";
import { shownState, usePlayback } from "./frames.ts";
import { ReportLink } from "../report/ReportLink.tsx";
import { chainReason, describe } from "./log.ts";
import { lastCombat } from "./combatSummary.ts";
import { fieldCards } from "./overlay.ts";
import { lastPlay, opponentMoveThisTurn } from "./lastPlay.ts";
import { combatPreview, saveAttacker, savedAttacker, type Spot } from "./combat.ts";
import { DuelBar } from "./DuelBar.tsx";
import { effectReason } from "./effectReason.ts";
import { cardLabel, type PromptCard } from "./promptParts.ts";
import { opponentShownCodes } from "./announce.ts";
import { ResultDialog } from "./ResultDialog.tsx";
import { EmotePicker } from "./Emotes.tsx";
import { useEmoteBubbles } from "./useEmoteBubbles.ts";
import { lastCoin, lpChanges, useFreshEvents } from "./motion.ts";
import { useMotion, useShortcuts } from "./motionSetting.ts";
import { DuelShortcuts } from "./DuelShortcuts.tsx";
import { promptTitle } from "./PromptPanel.tsx";
import { DuelSettings } from "./DuelSettings.tsx";
import { TurnActions } from "./TurnActions.tsx";
import { TurnBar } from "./TurnBar.tsx";
import { DuelMenu } from "./DuelMenu.tsx";
import { turnBar } from "./turnBar.ts";
import { pickIndexAt } from "./fieldPick.ts";
import { zonePick } from "./zonePick.ts";
import { useTableAnimations, type useChainSettings } from "./useDuel.ts";
import type { MatchState } from "./api.ts";

const SIDE_COLUMN_LAYOUT = "(width >= 72rem), (orientation: landscape) and (height < 30rem)";

type Props = {
  match: MatchState;
  pending: boolean;
  error?: string;
  offline: boolean;
  onAnswer: (response: Record<string, unknown>) => void;
  onRefresh: () => void;
  chainSettings: ReturnType<typeof useChainSettings>;
  say: { pending: boolean; error?: string; send: (emote: string) => void };
  surrendering: boolean;
  onSurrender: () => void;
  guide?: ReactNode;
  tip?: string;
  glow?: Set<string>;
  ending?: ReactNode;
  ownCards?: boolean;
  phase?: string;
};

export function DuelTable(props: Props) {
  const { match, chainSettings, say } = props;
  const id = String(match.id);
  const characters = useCharacters(Boolean(match.character));
  const [motion, setMotion] = useMotion();
  const [shortcuts, setShortcuts] = useShortcuts();
  const playback = usePlayback(match, motion);
  const shown = playback.frame ? shownState(match, playback.frame) : match;
  const fresh = useFreshEvents(shown.view.events);
  const page = useRef<HTMLElement>(null);
  useTableAnimations(page, motion, true, fresh, match.you);
  const catalog = useCatalog({ enabled: !props.ownCards });
  const [language] = useCardLanguage();
  const [selected, setSelected] = useState<number | null>(null);
  const [acting, setActing] = useState<{ place: string; code: number; seq: number } | null>(null);
  const [allCommandsSeq, setAllCommandsSeq] = useState<number | null>(null);
  const [minimizedSeq, setMinimizedSeq] = useState<number | null>(null);
  const [picked, setPicked] = useState<{ place: string; seq: number } | null>(null);
  const [more, setMore] = useState(false);
  const [settingsOpen, setSettingsOpen] = useState(false);
  const [resultClosed, setResultClosed] = useState(false);
  const sideColumn = useMediaQuery(SIDE_COLUMN_LAYOUT);
  const cards = withEngineCards(catalog.data?.byCode ?? NO_CARDS, [
    match.view.cards,
    playback.frame?.view.cards,
  ]);
  const packs = catalog.data?.packNames ?? NO_PACKS;
  const emotes = useEmoteBubbles(match.players);
  const [attacker, setAttacker] = useState(() => savedAttacker(id));

  const state = shown;
  const live = state.status === "dueling";
  const names = [0, 1].map(
    (team) => state.players.find((player) => player.team === team)?.nickname ?? "Duelista",
  );
  const prompt = live ? state.view.prompt : undefined;
  const play = lastPlay(state.view.events ?? [], state.you);
  const theirTurn = live && state.view.turn_team !== state.you;
  const move = theirTurn ? opponentMoveThisTurn(state.view.events ?? [], state.you) : null;
  const byPlace = commandsByPlace(prompt);
  const actingNow = acting?.seq === state.seq ? acting : null;
  const chain = state.view.chain ?? [];
  const signature = characters.data?.characters.find(
    (character) => character.id === state.character,
  )?.signature?.image;
  const portraits = signature === undefined ? undefined : new Map([[1 - state.you, signature]]);
  const commandPrompt = Boolean(prompt && isCommandPrompt(prompt));
  const common = {
    you: state.you,
    portraits,
    shown: opponentShownCodes(state.view.sides, state.you, state.view.events),
    extra: state.view.sides
      .find((side) => side.team === state.you)
      ?.extra_cards?.flatMap((card) => (card.code ? [card.code] : [])),
    cards,
    language,
    reason:
      prompt?.type === "select_chain"
        ? chainReason(Number(prompt.hint_timing ?? 0), state.view.events ?? [], chain, {
            you: state.you,
            names,
            cards,
            language,
          })
        : prompt?.type === "select_effectyn"
          ? effectReason(
              cardLabel(prompt as unknown as PromptCard, { you: state.you, cards, language }),
              state.view.phase,
            )
          : undefined,
    chained: chain.length > 0,
    pending: props.pending,
    error: props.error,
    tip: props.tip,
    onAnswer: (response: Record<string, unknown>) => {
      if (response.command === "attack") {
        const attackable = (prompt?.attackable as Spot[] | undefined) ?? [];
        const spot = attackable[Number(response.index)] ?? null;
        setAttacker(spot);
        saveAttacker(id, spot);
      }
      props.onAnswer(response);
    },
    combat: (target: Spot) => {
      const at = (place: Spot | null) =>
        place &&
        state.view.sides.find((side) => side.team === place.controller)?.monsters[place.sequence];
      return combatPreview(at(attacker), at(target));
    },
    onCard: setSelected,
  };
  const settings = (
    <DuelSettings
      motion={motion}
      onMotion={setMotion}
      chainMode={chainSettings.chainMode}
      onChainMode={chainSettings.setChainMode}
      selfChain={chainSettings.selfChain}
      onSelfChain={chainSettings.setSelfChain}
      chooseOrder={chainSettings.chooseOrder}
      onChooseOrder={chainSettings.setChooseOrder}
      shortcuts={sideColumn ? { on: shortcuts, onChange: setShortcuts } : undefined}
    />
  );
  const history = (
    <>
      <ChainStack chain={chain} you={state.you} names={names} cards={cards} language={language} />
      <DuelLog
        events={state.view.events ?? []}
        you={state.you}
        names={names}
        cards={cards}
        language={language}
      />
    </>
  );
  const question = prompt && !commandPrompt ? promptTitle(prompt, common) : undefined;
  const bar = turnBar(
    state,
    names,
    {
      title: question,
      offline: props.offline,
      playback: Boolean(playback.frame),
    },
    props.phase,
  );
  const runMain = () => {
    const main = bar.main;
    if (main.kind === "result") setResultClosed(false);
    else if (main.kind === "skip") playback.skip();
    else if (main.kind === "all") setAllCommandsSeq(state.seq);
    else if (main.kind === "respond") setMinimizedSeq(null);
    else if (main.kind === "phase" && !props.pending)
      common.onAnswer({ command: main.command.command });
  };
  const chainButton = (short: boolean) =>
    live &&
    !props.guide && (
      <ChainModeButton
        mode={chainSettings.chainMode}
        holding={chainSettings.holding}
        onMode={chainSettings.setChainMode}
        onHold={chainSettings.setHolding}
        short={short}
      />
    );
  const zones = zonePick(prompt);
  const boardProps = {
    view: state.view,
    names,
    sleeves: [0, 1].map((team) => state.players.find((player) => player.team === team)),
    cards,
    language,
    onCard: setSelected,
    onCardAt: (place: string, code: number) => {
      if (byPlace.has(place)) setActing({ place, code, seq: state.seq });
      else if (pickIndexAt(prompt, place) >= 0) {
        setPicked({ place, seq: state.seq });
        setMinimizedSeq(null);
      } else if (code) setSelected(code);
    },
    zones,
    onZone: (place: string) => {
      const zone = zones?.free.get(place);
      if (zone && !props.pending)
        common.onAnswer({ places: [zone.player, zone.location, zone.sequence] });
    },
    finished: !live,
    combat: live ? lastCombat(state.view.events) : undefined,
    playNote: move
      ? (describe(move.event, { you: state.you, names, cards, language }) ?? undefined)
      : undefined,
    freshPlace: move?.place,
    offline: props.offline,
    lpChanges: motion === "off" ? undefined : lpChanges(fresh),
    actionable: props.glow ?? actionablePlaces(state.view.prompt),
    emotes,
    portraits,
    chain,
    center: (
      <TurnActions
        state={state}
        names={names}
        pending={props.pending}
        error={commandPrompt ? props.error : undefined}
        onAnswer={common.onAnswer}
        onAllCommands={() => setAllCommandsSeq(state.seq)}
        onRespond={() => setMinimizedSeq(null)}
        onResult={() => setResultClosed(false)}
        onSkip={playback.frame ? playback.skip : undefined}
        title={question}
        phase={props.phase}
      />
    ),
  };
  return (
    <main className="page duel-page" ref={page}>
      <h1 className="visually-hidden">Duelo de {names.join(" contra ")}</h1>
      {sideColumn && shortcuts && (
        <DuelShortcuts onMain={runMain} onClose={() => setSelected(null)} />
      )}
      {sideColumn && props.guide}
      {sideColumn && !props.guide && (
        <DuelBar
          state={state}
          names={names}
          surrendering={props.surrendering}
          onSurrender={props.onSurrender}
          onTimeUp={props.onRefresh}
          offline={props.offline}
          chain={chainButton(false)}
        >
          {!state.character && (
            <EmotePicker
              pending={say.pending}
              error={say.error}
              onSend={(emote) => say.send(emote)}
            />
          )}
        </DuelBar>
      )}
      <Board {...boardProps} track={false} phases={sideColumn} />
      {!sideColumn && props.guide}
      {!sideColumn && (
        <TurnBar
          state={state}
          names={names}
          bar={bar}
          title={question}
          pending={props.pending}
          error={(commandPrompt ? props.error : undefined) ?? say.error}
          chain={chainButton(true)}
          onAnswer={common.onAnswer}
          onAllCommands={() => setAllCommandsSeq(state.seq)}
          onRespond={() => setMinimizedSeq(null)}
          onResult={() => setResultClosed(false)}
          onSkip={playback.frame ? playback.skip : undefined}
          onMore={() => setMore(true)}
          onTimeUp={props.onRefresh}
        />
      )}
      <CoinToss event={motion === "off" ? undefined : lastCoin(fresh)} names={names} />
      <DuelDetail
        code={selected}
        cards={cards}
        packs={packs}
        field={fieldCards(selected, state.view.sides)}
        language={language}
        lastPlay={
          play && {
            code: play.code,
            who: names[1 - state.you] ?? "Duelista",
            text: describe(play.event, { you: state.you, names, cards, language }) ?? "",
          }
        }
        onCard={setSelected}
        onClose={() => setSelected(null)}
      />
      {sideColumn && (
        <div className="duel-side">
          <PhaseTrack {...boardProps} slot={false} />
          {history}
          <button
            type="button"
            className="secondary duel-settings-open"
            onClick={() => setSettingsOpen(true)}
          >
            Ajustes
          </button>
          <ReportLink label="Reportar problema" />
        </div>
      )}
      {sideColumn && (
        <PlainDialog
          id="settings-title"
          title="Ajustes da mesa"
          open={settingsOpen}
          onClose={() => setSettingsOpen(false)}
        >
          {settings}
        </PlainDialog>
      )}
      {!sideColumn && (
        <DuelMenu
          open={more}
          onClose={() => setMore(false)}
          state={state}
          more={bar.more}
          commands={commandPrompt}
          pending={props.pending}
          onAnswer={common.onAnswer}
          onAllCommands={() => setAllCommandsSeq(state.seq)}
          emotes={
            state.character || props.guide
              ? undefined
              : { pending: say.pending, onSend: (emote) => say.send(emote) }
          }
          surrender={
            live && !props.guide
              ? { surrendering: props.surrendering, onSurrender: props.onSurrender }
              : undefined
          }
        >
          {history}
          {settings}
        </DuelMenu>
      )}
      {prompt && !isCommandPrompt(prompt) && (
        <PromptDialog
          key={state.seq}
          {...common}
          prompt={prompt}
          chain={chain}
          names={names}
          minimized={minimizedSeq === state.seq}
          onMinimize={() => setMinimizedSeq(state.seq)}
          picked={picked?.seq === state.seq ? picked : undefined}
        />
      )}
      {prompt && isCommandPrompt(prompt) && (
        <>
          <CardActionsDialog
            key={`acoes-${state.seq}`}
            {...common}
            code={actingNow?.code ?? null}
            actions={actingNow ? (byPlace.get(actingNow.place) ?? []) : []}
            onClose={() => setActing(null)}
          />
          <CommandsDialog
            key={`todas-${state.seq}`}
            {...common}
            prompt={prompt}
            open={allCommandsSeq === state.seq}
            onClose={() => setAllCommandsSeq(null)}
          />
        </>
      )}
      {!live && props.ending}
      {!live && !props.ending && (
        <ResultDialog
          state={state}
          names={names}
          open={!resultClosed}
          onClose={() => setResultClosed(true)}
        />
      )}
    </main>
  );
}
