import { useEffect, useRef, useState } from "react";
import { useMutation, useQueryClient, type UseQueryResult } from "@tanstack/react-query";
import { Link } from "react-router";
import { ApiError } from "../api.ts";
import { displayName } from "../catalog/cards.ts";
import { useCatalog } from "../catalog/api.ts";
import { useCardLanguage } from "../catalog/language.ts";
import { DECK_LIMIT, useDecks } from "../decks/api.ts";
import {
  byGroup,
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

export function RecipeDialog(props: { character?: Character; onClose: () => void }) {
  const dialog = useRef<HTMLDialogElement>(null);
  const client = useQueryClient();
  const characters = useCharacters(!props.character);
  const decks = useDecks(true);
  const beaten = (characters.data?.characters ?? []).filter((each) => each.status === "beaten");
  const [picked, setPicked] = useState("");
  const character = props.character ?? beaten.find((each) => each.id === picked);
  const preview = useRecipePreview(character?.id ?? "");
  const create = useMutation({
    mutationFn: createRecipe,
    onSuccess: () => client.invalidateQueries({ queryKey: queryKeys.decks }),
  });
  useEffect(() => {
    if (!dialog.current?.open) dialog.current?.showModal();
  }, []);

  const created = create.data;
  const missing = created?.missing ?? preview.data?.missing;
  const atLimit = (decks.data?.length ?? 0) >= DECK_LIMIT;
  const failure = create.error ?? preview.error;
  return (
    <dialog
      ref={dialog}
      className="duel-dialog deck-dialog"
      closedby="any"
      aria-labelledby="recipe-title"
      onClose={props.onClose}
    >
      <h2 id="recipe-title">
        {props.character ? `Receita: ${props.character.deck}` : "Copiar deck de personagem"}
      </h2>
      <p className="hint">
        O deck novo leva as cartas desse deck que você tem. As que faltam aparecem antes de criar,
        com o pacote onde saem.
      </p>
      {!props.character && (
        <CharacterChoice
          beaten={beaten}
          loading={characters.isPending}
          picked={picked}
          locked={Boolean(created)}
          onPick={setPicked}
        />
      )}
      {character && <p role="status">{statusText(created, preview)}</p>}
      {missing && <MissingCards missing={missing} />}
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

function CharacterChoice(props: {
  beaten: Character[];
  loading: boolean;
  picked: string;
  locked: boolean;
  onPick: (id: string) => void;
}) {
  if (props.loading) return <p role="status">Carregando os personagens…</p>;
  if (props.beaten.length === 0) {
    return (
      <p>
        Você ainda não venceu nenhum personagem. Vença um em{" "}
        <Link to="/personagens">Personagens</Link> para copiar o deck dele.
      </p>
    );
  }
  return (
    <div className="form-field">
      <label htmlFor="recipe-character">Personagem vencido</label>
      <select
        id="recipe-character"
        value={props.picked}
        disabled={props.locked}
        onChange={(event) => props.onPick(event.target.value)}
      >
        <option value="">Escolha um deck</option>
        {byGroup(props.beaten).map((group) => (
          <optgroup key={group.id} label={group.name}>
            {group.characters.map((each) => (
              <option key={each.id} value={each.id}>
                {each.name}: {each.deck}
              </option>
            ))}
          </optgroup>
        ))}
      </select>
    </div>
  );
}

function MissingCards({ missing }: { missing: RecipeMissing[] }) {
  const catalog = useCatalog();
  const [language] = useCardLanguage();
  const total = missing.reduce((sum, item) => sum + item.quantity, 0);
  const cardName = (id: number) => {
    const card = catalog.data?.byId.get(id);
    return card ? displayName(card, language) : `Carta ${id}`;
  };
  if (total === 0) return <p>Você tem todas as cartas do deck.</p>;
  return (
    <>
      <h3 id="recipe-missing">Faltam {total === 1 ? "1 carta" : `${total} cartas`}</h3>
      <ul className="recipe-missing" aria-labelledby="recipe-missing">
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
    </>
  );
}
