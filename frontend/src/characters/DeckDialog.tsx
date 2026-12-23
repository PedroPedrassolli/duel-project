import { useEffect, useRef, useState } from "react";
import { useMutation, useQueryClient } from "@tanstack/react-query";
import { Link, useNavigate } from "react-router";
import { isConflict } from "../api.ts";
import { useSession } from "../account/api.ts";
import { type DeckSummary } from "../decks/api.ts";
import { deckSizeProblem, deckStatus } from "../decks/deck.ts";
import { startDuel, type Character } from "./api.ts";
import { PERSONAL } from "../browserData.ts";
import { readPreference, savePreference } from "../preferences.ts";
import { queryKeys } from "../queryKeys.ts";
import { BusyButton } from "../BusyButton.tsx";
import { OptionCard } from "../OptionCard.tsx";
import { CharacterHead } from "./CharacterHead.tsx";
import { DeckPrize } from "./DeckPrize.tsx";

export function DeckDialog(props: {
  character: Character;
  decks: DeckSummary[] | undefined;
  replace: boolean;
  onClose: () => void;
}) {
  const dialog = useRef<HTMLDialogElement>(null);
  const navigate = useNavigate();
  const client = useQueryClient();
  const [deckId, setDeckId] = useState(() => readPreference(PERSONAL.charactersDeck) ?? "");
  const decks = props.decks ?? [];
  const chosen = decks.some((deck) => String(deck.id) === deckId)
    ? deckId
    : String(decks[0]?.id ?? "");
  const duel = useSession().data?.duel;
  const chosenDeck = decks.find((deck) => String(deck.id) === chosen);
  const problem = chosenDeck && deckSizeProblem(chosenDeck.counts);
  const start = useMutation({
    mutationFn: () => startDuel(props.character.id, chosen, props.replace),
    onSuccess: (matchId) => {
      savePreference(PERSONAL.charactersDeck, chosen);
      client.invalidateQueries({ queryKey: queryKeys.characters });
      client.invalidateQueries({ queryKey: queryKeys.session });
      navigate(`/duelo/${matchId}`);
    },
    onError: (error) => {
      if (isConflict(error)) void client.invalidateQueries({ queryKey: queryKeys.session });
    },
  });

  useEffect(() => {
    if (!dialog.current?.open) dialog.current?.showModal();
  }, []);

  return (
    <dialog
      ref={dialog}
      className="duel-dialog deck-dialog"
      closedby="any"
      aria-labelledby="deck-dialog-title"
      onClose={props.onClose}
    >
      <CharacterHead
        id="deck-dialog-title"
        kicker="Duelar contra"
        character={props.character}
        onClose={() => dialog.current?.close()}
      />
      <p className="hint">
        Deck dele: {props.character.deck}. Sem relógio e sem banlist, dos dois lados.
        {decks.length > 0 && " Escolha o seu:"}
      </p>
      {props.decks && decks.length === 0 ? (
        <p>
          Você ainda não tem deck. <Link to="/decks">Monte um deck</Link> para duelar.
        </p>
      ) : (
        <form
          id="deck-form"
          className="form"
          onSubmit={(event) => {
            event.preventDefault();
            start.mutate();
          }}
        >
          <fieldset className="deck-options">
            <legend className="visually-hidden">Seu deck</legend>
            {decks.map((deck) => {
              const status = deckStatus(deck);
              return (
                <OptionCard
                  key={deck.id}
                  group="character-deck"
                  value={deck.id}
                  checked={chosen === String(deck.id)}
                  onChoose={() => setDeckId(String(deck.id))}
                  title={deck.name}
                  status={status}
                >
                  <span>{status.sizes}</span>
                  {props.character.era && <DeckPrize deck={deck} character={props.character} />}
                </OptionCard>
              );
            })}
          </fieldset>
          {duel ? (
            <p id="deck-reason" className="hint">
              Termine o duelo em andamento antes de começar outro.{" "}
              <Link to={`/duelo/${duel.match_id}`}>Voltar para a mesa</Link>
            </p>
          ) : (
            problem &&
            chosenDeck && (
              <p id="deck-reason" className="hint">
                {problem} <Link to={`/decks/${chosenDeck.id}`}>Abrir no Deck Edit</Link>
              </p>
            )
          )}
          {start.error && (
            <p role="alert" className="form-error">
              {start.error.message}
            </p>
          )}
        </form>
      )}
      <p className="actions">
        {decks.length > 0 && (
          <BusyButton
            type="submit"
            form="deck-form"
            className="cta"
            busy={start.isPending}
            disabled={Boolean(duel || problem)}
            aria-describedby={duel || problem ? "deck-reason" : undefined}
          >
            {start.isPending ? "Começando…" : "Começar o duelo"}
          </BusyButton>
        )}
        <button type="button" className="secondary" onClick={() => dialog.current?.close()}>
          Cancelar
        </button>
      </p>
    </dialog>
  );
}
