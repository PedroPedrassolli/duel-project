import { useRef, useState } from "react";
import { useMutation, useQueryClient } from "@tanstack/react-query";
import {
  Link,
  useBeforeUnload,
  useBlocker,
  useLocation,
  useNavigate,
  useParams,
} from "react-router";
import { ApiError } from "../api.ts";
import { useSession } from "../account/api.ts";
import { displayName, type Language } from "../catalog/cards.ts";
import { type CardSummary, type Pack, useCatalog } from "../catalog/api.ts";
import { CardPanel } from "../catalog/CardPanel.tsx";
import { useCardLanguage } from "../catalog/language.ts";
import { useCollection } from "../collection/api.ts";
import { useDeck, type Deck, saveDeck, deleteDeck } from "./api.ts";
import { Chest } from "./Chest.tsx";
import { SleevePicker } from "./SleevePicker.tsx";
import { sleeveLook, type Sleeve } from "../sleeve.ts";
import { CardActions } from "./CardActions.tsx";
import { DeckSection } from "./DeckSection.tsx";
import { allowDrop, droppedCard } from "./drag.ts";
import {
  deckErrors,
  editDeck,
  goesToExtra,
  sectionCount,
  type DeckEdit,
  type DeckRow,
} from "./deck.ts";
import { PlainDialog } from "../PlainDialog.tsx";
import { queryKeys } from "../queryKeys.ts";
import { BusyButton } from "../BusyButton.tsx";

export function DeckEditPage() {
  const id = Number(useParams().id);
  const user = useSession().data?.user;
  const deck = useDeck(id);
  const catalog = useCatalog();
  const collection = useCollection(Boolean(user));
  const [language, setLanguage] = useCardLanguage();

  if (deck.isError) {
    return (
      <main className="page narrow">
        <h1>Deck não encontrado</h1>
        <p>
          <Link to="/decks">Voltar para os decks</Link>
        </p>
      </main>
    );
  }
  if (!deck.data || !catalog.data || !collection.data) {
    return (
      <main className="page">
        <p role="status">Carregando o deck…</p>
      </main>
    );
  }

  const cards = catalog.data.byId;
  const owned = new Map(collection.data.data.map((row) => [row.card_id, row.quantity]));
  return (
    <Editor
      key={deck.data.id}
      deck={deck.data}
      cards={cards}
      packs={catalog.data.packs}
      owned={owned}
      language={language}
      onLanguage={setLanguage}
    />
  );
}

type EditorProps = {
  deck: Deck;
  cards: Map<number, CardSummary>;
  packs: Pack[];
  owned: Map<number, number>;
  language: Language;
  onLanguage: (language: Language) => void;
};

function Editor({ deck, cards, packs, owned, language, onLanguage }: EditorProps) {
  const [rows, setRows] = useState<DeckRow[]>(deck.cards);
  const [selected, setSelected] = useState(0);
  const [tab, setTab] = useState<"deck" | "chest">("deck");
  const packNames = new Map(packs.map((item) => [item.id, item.name]));
  const cardList = [...cards.values()];
  const [name, setName] = useState(deck.name);
  const [sleeve, setSleeve] = useState<Sleeve>({
    sleeve: deck.sleeve,
    sleeve_image: deck.sleeve_image,
  });
  const [picking, setPicking] = useState(false);
  const [confirmDelete, setConfirmDelete] = useState(false);
  const warnings: string[] =
    (useLocation().state as { warnings?: string[] } | null)?.warnings ?? [];
  const client = useQueryClient();
  const navigate = useNavigate();
  const errors = deckErrors(rows, cards, owned, language);
  const unsaved =
    name !== deck.name ||
    (sleeve.sleeve ?? "original") !== (deck.sleeve ?? "original") ||
    JSON.stringify(rows) !== JSON.stringify(deck.cards);
  const [undo, setUndo] = useState<{ rows: DeckRow[]; cardId: number } | null>(null);
  const leaving = useRef(false);
  const blocker = useBlocker(
    ({ currentLocation, nextLocation }) =>
      unsaved && !leaving.current && currentLocation.pathname !== nextLocation.pathname,
  );
  useBeforeUnload((event) => {
    if (unsaved && !leaving.current) event.preventDefault();
  });

  const save = useMutation({
    mutationFn: () => saveDeck(deck.id, name, rows, sleeve.sleeve ?? "original"),
    onSuccess: ({ data }) => {
      setUndo(null);
      client.setQueryData(queryKeys.deck(deck.id), data);
      client.invalidateQueries({ queryKey: queryKeys.decks });
    },
  });
  const remove = useMutation({
    mutationFn: () => deleteDeck(deck.id),
    onSuccess: () => {
      client.invalidateQueries({ queryKey: queryKeys.decks });
      leaving.current = true;
      navigate("/decks");
    },
  });
  const edit = (change: DeckEdit) => {
    setUndo(change.type === "remove" ? { rows, cardId: change.cardId } : null);
    setRows((old) => editDeck(old, change));
  };
  const undoneCard = undo ? cards.get(undo.cardId) : undefined;
  const undoneName = undoneCard ? displayName(undoneCard, language) : "";
  const drop = (cardId: number) => {
    const card = cards.get(cardId);
    if (card) edit({ type: "add", cardId, section: goesToExtra(card) ? "extra" : "main" });
  };
  const selectedCard = cards.get(selected);

  return (
    <main className="page deck-page">
      <h1>{deck.name}</h1>
      <div className="deck-bar">
        <div className="segmented deck-tabs" role="group" aria-label="Deck ou baú">
          <button type="button" aria-pressed={tab === "deck"} onClick={() => setTab("deck")}>
            Deck <span className="count">{sectionCount(rows, "main")}</span>
          </button>
          <button type="button" aria-pressed={tab === "chest"} onClick={() => setTab("chest")}>
            Baú
          </button>
        </div>
        <button type="button" className="secondary sleeve-button" onClick={() => setPicking(true)}>
          <span
            className={`sleeve-preview ${sleeveLook(sleeve).className}`}
            style={sleeveLook(sleeve).style}
          />
          Verso
        </button>
        <BusyButton
          type="button"
          className="cta"
          busy={save.isPending}
          disabled={!unsaved}
          onClick={() => save.mutate()}
        >
          {save.isPending ? "Salvando…" : unsaved ? "Salvar" : "Salvo"}
        </BusyButton>
        {undo && (
          <button
            type="button"
            className="secondary"
            aria-label={`Desfazer: voltar ${undoneName} para o deck`}
            onClick={() => {
              setRows(undo.rows);
              setUndo(null);
            }}
          >
            Desfazer
          </button>
        )}
        <span role="status" className="visually-hidden">
          {undo
            ? `Saiu uma cópia de ${undoneName}.`
            : save.isSuccess && !unsaved
              ? "Deck salvo."
              : ""}
        </span>
      </div>
      {save.error && (
        <p role="alert" className="form-error deck-error">
          {save.error instanceof ApiError ? save.error.message : "Sem conexão. Tente de novo."}
        </p>
      )}
      {warnings.length > 0 && (
        <section aria-labelledby="warnings-title" className="warnings">
          <h2 id="warnings-title">Ficou de fora da importação</h2>
          <ul>
            {warnings.map((warning) => (
              <li key={warning}>{warning}</li>
            ))}
          </ul>
        </section>
      )}

      <PlainDialog
        id="sleeve-title"
        title="Verso do deck"
        open={picking}
        onClose={() => setPicking(false)}
      >
        <SleevePicker value={sleeve} onChange={setSleeve} />
      </PlainDialog>

      <PlainDialog
        id="leave-deck-title"
        title="Sair sem salvar?"
        open={blocker.state === "blocked"}
        onClose={() => blocker.reset?.()}
      >
        <p>As mudanças deste deck ainda não foram salvas. Se sair agora, elas se perdem.</p>
        <p className="actions">
          <button type="button" className="cta" onClick={() => blocker.reset?.()}>
            Continuar editando
          </button>
          <button type="button" className="danger" onClick={() => blocker.proceed?.()}>
            Sair sem salvar
          </button>
        </p>
      </PlainDialog>

      <div className="deck-layout" data-tab={tab}>
        <section
          aria-labelledby="deck-title"
          className="deck-panel"
          onDragOver={(event) => allowDrop(event, "deck")}
          onDrop={(event) => {
            const cardId = droppedCard(event);
            if (cardId) drop(cardId);
          }}
        >
          <h2 id="deck-title" className="panel-title">
            Deck
          </h2>
          <div className="form-field">
            <label htmlFor="deck-name">Nome do deck</label>
            <input
              id="deck-name"
              type="text"
              maxLength={40}
              value={name}
              onChange={(event) => setName(event.target.value)}
            />
          </div>

          <div aria-live="polite">
            {errors.length === 0 ? (
              <p className="ok">Deck válido.</p>
            ) : (
              <ul className="deck-errors" aria-label="Problemas do deck">
                {errors.map((error) => (
                  <li key={error}>{error}</li>
                ))}
              </ul>
            )}
          </div>

          {(["main", "extra"] as const).map((section) => (
            <DeckSection
              key={section}
              section={section}
              rows={rows}
              cards={cards}
              language={language}
              selected={selected}
              onSelect={setSelected}
              onEdit={edit}
            />
          ))}

          <p className="deck-actions">
            {unsaved ? (
              <span className="muted">Salve para exportar.</span>
            ) : (
              <>
                <a href={`/api/decks/${deck.id}/export.ydk`} download>
                  Exportar .ydk
                </a>
                <a href={`/api/decks/${deck.id}/export.txt`} download>
                  Exportar texto
                </a>
              </>
            )}
            <BusyButton
              type="button"
              className="danger"
              busy={remove.isPending}
              onClick={() => (confirmDelete ? remove.mutate() : setConfirmDelete(true))}
            >
              {confirmDelete ? "Confirmar: apagar o deck" : "Apagar deck"}
            </BusyButton>
          </p>
        </section>

        <Chest
          cards={cardList}
          packs={packs}
          owned={owned}
          rows={rows}
          language={language}
          selected={selected}
          onSelect={setSelected}
          onAdd={(cardId, to) => edit({ type: "add", cardId, section: to })}
          onRemove={(cardId, from) => edit({ type: "remove", cardId, section: from })}
        />
      </div>

      {selected > 0 && (
        <CardPanel
          cardId={selected}
          language={language}
          onLanguage={onLanguage}
          packs={packNames}
          wide={false}
          onClose={() => setSelected(0)}
        >
          {selectedCard && (
            <CardActions
              card={selectedCard}
              rows={rows}
              owned={owned.get(selected) ?? 0}
              onEdit={edit}
            />
          )}
        </CardPanel>
      )}
    </main>
  );
}
