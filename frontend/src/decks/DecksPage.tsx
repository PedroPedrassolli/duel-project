import { useState, type ChangeEvent, type FormEvent } from "react";
import { useMutation, useQueryClient } from "@tanstack/react-query";
import { Link, useNavigate } from "react-router";
import { ApiError } from "../api.ts";
import { useSession } from "../account/api.ts";
import { DECK_LIMIT, useDecks, createDeck, importDeckList, type CreatedDeck } from "./api.ts";
import { RecipeDialog } from "../characters/RecipeDialog.tsx";
import { SignInFirst } from "../SignInFirst.tsx";
import { queryKeys } from "../queryKeys.ts";
import { BusyButton } from "../BusyButton.tsx";
import "./decks.css";

export function DecksPage() {
  const session = useSession();
  const user = session.data?.user;
  const decks = useDecks(Boolean(user));
  const navigate = useNavigate();
  const client = useQueryClient();
  const [kind, setKind] = useState("text");
  const [content, setContent] = useState("");
  const [copying, setCopying] = useState(false);

  const open = ({ data, meta }: CreatedDeck) => {
    client.invalidateQueries({ queryKey: queryKeys.decks });
    navigate(`/decks/${data.id}`, { state: { warnings: meta?.warnings ?? [] } });
  };
  const create = useMutation({
    mutationFn: createDeck,
    onSuccess: open,
  });
  const importDeck = useMutation({
    mutationFn: () => importDeckList(kind, content),
    onSuccess: open,
  });
  const failure = create.error ?? importDeck.error;

  async function readFile(event: ChangeEvent<HTMLInputElement>) {
    const file = event.target.files?.[0];
    if (!file) return;
    setKind(file.name.toLowerCase().endsWith(".ydk") ? "ydk" : "text");
    setContent(await file.text());
  }

  function submit(event: FormEvent) {
    event.preventDefault();
    importDeck.mutate();
  }

  if (session.isSuccess && !user) {
    return <SignInFirst title="Decks" reason="para montar seus decks" />;
  }
  const atLimit = (decks.data?.length ?? 0) >= DECK_LIMIT;

  if (user && decks.isPending) {
    return (
      <main className="page decks-page">
        <h1>Decks</h1>
        <p role="status">Carregando os decks…</p>
      </main>
    );
  }

  return (
    <main className="page decks-page">
      <h1>Decks</h1>
      {failure && (
        <p role="alert" className="form-error">
          {failure instanceof ApiError ? failure.message : "Sem conexão. Tente de novo."}
        </p>
      )}
      <p className="deck-actions">
        <BusyButton
          type="button"
          className="cta"
          busy={create.isPending}
          disabled={atLimit}
          aria-describedby={atLimit ? "deck-limit" : undefined}
          onClick={() => create.mutate()}
        >
          Criar deck novo
        </BusyButton>
        <button
          type="button"
          className="secondary"
          disabled={atLimit}
          aria-describedby={atLimit ? "deck-limit" : undefined}
          onClick={() => setCopying(true)}
        >
          Copiar deck de personagem
        </button>
      </p>
      {atLimit && (
        <p id="deck-limit" className="hint">
          Você chegou ao limite de {DECK_LIMIT} decks: apague um para criar ou importar outro.
        </p>
      )}
      {decks.data && (
        <ul className="deck-list">
          {decks.data.map((deck) => (
            <li key={deck.id}>
              <Link to={`/decks/${deck.id}`}>{deck.name}</Link>
              <span className="deck-counts">
                <span>Main {deck.counts.main}</span> <span>Extra {deck.counts.extra}</span>
              </span>
            </li>
          ))}
        </ul>
      )}

      {copying && <RecipeDialog onClose={() => setCopying(false)} />}

      <h2>Importar deck</h2>
      <form className="form" onSubmit={submit}>
        <div className="form-field">
          <label htmlFor="deck-file">Arquivo .ydk ou de texto</label>
          <input id="deck-file" type="file" accept=".ydk,.txt,text/plain" onChange={readFile} />
        </div>
        <div className="form-field">
          <label htmlFor="deck-kind">Formato</label>
          <select id="deck-kind" value={kind} onChange={(event) => setKind(event.target.value)}>
            <option value="text">Texto (3 Dark Magician)</option>
            <option value="ydk">.ydk (YGOPro e EDOPro)</option>
          </select>
        </div>
        <div className="form-field">
          <label htmlFor="deck-content">Lista do deck</label>
          <textarea
            id="deck-content"
            rows={8}
            value={content}
            onChange={(event) => setContent(event.target.value)}
          />
        </div>
        <BusyButton
          type="submit"
          className="cta"
          busy={importDeck.isPending}
          disabled={content.trim() === "" || atLimit}
          aria-describedby={atLimit ? "deck-limit" : undefined}
        >
          Importar
        </BusyButton>
      </form>
    </main>
  );
}
