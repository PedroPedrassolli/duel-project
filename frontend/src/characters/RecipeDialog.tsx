import { useEffect, useRef, useState } from "react";
import { useMutation, useQueryClient, type UseQueryResult } from "@tanstack/react-query";
import { Link } from "react-router";
import { ApiError } from "../api.ts";
import { displayName } from "../catalog/cards.ts";
import { useCatalog } from "../catalog/api.ts";
import { useCardLanguage } from "../catalog/language.ts";
import { DECK_LIMIT, useDecks } from "../decks/api.ts";
import { isEra, type EraId } from "../eras/eras.ts";
import {
  createRecipe,
  useCharacters,
  useRecipePreview,
  type Character,
  type Recipe,
  type RecipeMissing,
  type RecipePreview,
} from "./api.ts";
import { queryKeys } from "../queryKeys.ts";
import { BusyButton } from "../BusyButton.tsx";
import { LoadError } from "../LoadError.tsx";
import { CharacterHead } from "./CharacterHead.tsx";
import { RecipePicker } from "./RecipePicker.tsx";

export function RecipeDialog(props: { character?: Character; onClose: () => void }) {
  const dialog = useRef<HTMLDialogElement>(null);
  const client = useQueryClient();
  const characters = useCharacters(!props.character);
  const decks = useDecks(true);
  const [chosenEra, setChosenEra] = useState<EraId>();
  const [picked, setPicked] = useState("");
  const all = characters.data?.characters ?? [];
  const beaten = all.filter((each) => each.status === "beaten");
  const firstEra = (beaten[0] ?? all[0])?.era;
  const era = chosenEra ?? (isEra(firstEra) ? firstEra : undefined);
  const listed = era ? beaten.filter((each) => each.era === era) : beaten;
  const character = props.character ?? listed.find((each) => each.id === picked) ?? listed[0];
  const preview = useRecipePreview(character?.id ?? "");
  const create = useMutation({
    mutationFn: createRecipe,
    onSuccess: () => client.invalidateQueries({ queryKey: queryKeys.decks }),
  });
  useEffect(() => {
    if (!dialog.current?.open) dialog.current?.showModal();
  }, []);

  const created = create.data;
  const choosing = !props.character && !created;
  const missing = created?.missing ?? preview.data?.missing;
  const atLimit = (decks.data?.length ?? 0) >= DECK_LIMIT;
  const failure = create.error ?? preview.error;
  return (
    <dialog
      ref={dialog}
      className="duel-dialog deck-dialog recipe-dialog"
      closedby="any"
      aria-labelledby="recipe-title"
      onClose={props.onClose}
    >
      <CharacterHead
        id="recipe-title"
        kicker="Copiar o deck de"
        character={character}
        onClose={() => dialog.current?.close()}
      />
      {!created && (
        <p className="hint">
          {!choosing && character && `${character.deck}. `}O deck novo leva as cartas desse deck que
          você tem.
        </p>
      )}
      {choosing &&
        (characters.isPending ? (
          <p role="status">Carregando os personagens…</p>
        ) : characters.data ? (
          <div inert={create.isPending}>
            <RecipePicker
              characters={all}
              listed={listed}
              era={era}
              picked={character}
              onEra={setChosenEra}
              onPick={setPicked}
            />
          </div>
        ) : (
          <LoadError what="os personagens" query={characters} />
        ))}
      {!choosing && character && <p role="status">{statusText(created, preview)}</p>}
      {character && missing && (
        <MissingCards key={character.id} missing={missing} open={!choosing} />
      )}
      {failure && (
        <p role="alert" className="form-error">
          {failure instanceof ApiError ? failure.message : "Sem conexão. Tente de novo."}
        </p>
      )}
      {atLimit && !created && (
        <p id="recipe-limit" className="hint">
          Você chegou ao limite de {DECK_LIMIT} decks: apague um para criar outro.
        </p>
      )}
      <p className="actions">
        {created ? (
          <Link className="cta" to={`/decks/${created.deck_id}`}>
            Abrir no Deck Edit
          </Link>
        ) : (
          character && (
            <BusyButton
              type="button"
              className="cta"
              busy={create.isPending}
              disabled={!preview.data || atLimit}
              aria-describedby={atLimit ? "recipe-limit" : undefined}
              onClick={() => create.mutate(character.id)}
            >
              {create.isPending ? "Criando…" : "Criar o deck"}
            </BusyButton>
          )
        )}
        <button type="button" className="secondary" onClick={() => dialog.current?.close()}>
          {created ? "Fechar" : "Cancelar"}
        </button>
      </p>
    </dialog>
  );
}

function statusText(created: Recipe | undefined, preview: UseQueryResult<RecipePreview>) {
  if (created) return `Deck criado: ${created.name}.`;
  if (preview.data) {
    return `Você tem ${preview.data.owned} de ${preview.data.cards} cartas desse deck.`;
  }
  return preview.isPending ? "Conferindo a sua coleção…" : "";
}

function MissingCards({ missing, open }: { missing: RecipeMissing[]; open: boolean }) {
  const catalog = useCatalog();
  const [language] = useCardLanguage();
  const total = missing.reduce((sum, item) => sum + item.quantity, 0);
  const cardName = (id: number) => {
    const card = catalog.data?.byId.get(id);
    return card ? displayName(card, language) : `Carta ${id}`;
  };
  if (total === 0) return open ? <p>Você tem todas as cartas do deck.</p> : null;
  return (
    <details className="recipe-missing" open={open}>
      <summary id="recipe-missing">
        {total === 1 ? "Falta 1 carta" : `Faltam ${total} cartas`}
      </summary>
      <ul aria-labelledby="recipe-missing">
        {missing.map((item) => (
          <li key={item.card_id}>
            {cardName(item.card_id)}{" "}
            <span className="hint">
              ({item.quantity === 1 ? "1 cópia" : `${item.quantity} cópias`},{" "}
              {item.packs.length > 0
                ? `sai em ${item.packs.map((pack) => pack.name).join(", ")}`
                : "não sai em pacote"}
              )
            </span>
          </li>
        ))}
      </ul>
    </details>
  );
}
