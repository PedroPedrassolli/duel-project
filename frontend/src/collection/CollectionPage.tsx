import { Fragment, startTransition, useDeferredValue, useEffect, useMemo, useState } from "react";
import { useSession } from "../account/api.ts";
import {
  EMPTY_FILTERS,
  FIRST_TILES,
  filtersChanged,
  visibleCards,
  type Filters,
} from "../catalog/cards.ts";
import { CardPanel, WIDE } from "../catalog/CardPanel.tsx";
import { useMediaQuery } from "../catalog/useMediaQuery.ts";
import { NO_PACKS, useCatalog, usePackRarities } from "../catalog/api.ts";
import { CatalogFilters } from "../catalog/Filters.tsx";
import { currentQuery, filtersFromQuery, filtersQuery, replaceQuery } from "../catalog/query.ts";
import { useCardLanguage } from "../catalog/language.ts";
import { CardTile } from "../catalog/CardTile.tsx";
import { OwnedCopies } from "../catalog/OwnedCopies.tsx";
import { useCollection, useMarkSeen, type Progress } from "./api.ts";
import { SignInFirst } from "../SignInFirst.tsx";
import { eraName, groupByEra } from "../eras/eras.ts";

const PAGE = 60;
const percent = new Intl.NumberFormat("pt-BR", { maximumFractionDigits: 1 });

function progressText({ owned, cards, percent: value }: Progress) {
  return `${owned.toLocaleString("pt-BR")} de ${cards.toLocaleString("pt-BR")} (${percent.format(value)}%)`;
}

export function CollectionPage() {
  const session = useSession();
  const user = session.data?.user;
  const catalog = useCatalog();
  const collection = useCollection(Boolean(user));
  const [filters, setFilters] = useState<Filters>(() => filtersFromQuery(currentQuery()));
  const [pack, setPack] = useState(() => currentQuery().get("pacote") ?? "");
  const [language, setLanguage] = useCardLanguage();
  const [shown, setShown] = useState(PAGE);
  const [selected, setSelected] = useState(() => Number(currentQuery().get("carta")) || 0);
  const [all, setAll] = useState(() => currentQuery().get("ver") === "todas");
  const wide = useMediaQuery(WIDE);
  const rarities = usePackRarities(pack).data ?? null;
  const markSeen = useMarkSeen();

  const owned = useMemo(
    () => new Map(collection.data?.data.map((row) => [row.card_id, row.quantity])),
    [collection.data],
  );
  const fresh = useMemo(
    () => new Set(collection.data?.data.filter((row) => row.new).map((row) => row.card_id)),
    [collection.data],
  );
  const deferred = useDeferredValue(filters);
  const results = useMemo(
    () =>
      catalog.data
        ? visibleCards(catalog.data.cards, deferred, {
            pack,
            rarities,
            language,
            keep: (card) => all || owned.has(card.id),
          })
        : [],
    [catalog.data, owned, all, deferred, pack, rarities, language],
  );
  const packNames = catalog.data?.packNames ?? NO_PACKS;
  const packEras = new Map(catalog.data?.packs.map((item) => [item.id, item.era]));
  useEffect(
    () => replaceQuery({ ...filtersQuery(deferred), pacote: pack, ver: all ? "todas" : "" }),
    [deferred, pack, all],
  );

  if (session.isSuccess && !user) {
    return <SignInFirst title="Coleção" reason="para ver a sua coleção" />;
  }

  if (user && collection.isPending) {
    return (
      <main className="page catalog-page">
        <header className="catalog-header">
          <h1>Coleção</h1>
        </header>
        <p role="status">Carregando a coleção…</p>
      </main>
    );
  }

  const meta = collection.data?.meta;
  return (
    <main className="page catalog-page">
      <header className="catalog-header collection-header">
        <h1>Coleção</h1>
        {meta && (
          <section aria-labelledby="progress-title" className="progress">
            <h2 id="progress-title">Você tem {progressText(meta.total)} cartas do jogo</h2>
            <progress
              value={meta.total.owned}
              max={meta.total.cards}
              aria-labelledby="progress-title"
            />
            {meta.eras && (
              <ul className="era-progress">
                {meta.eras.map((era) => (
                  <li key={era.id}>
                    <span>{eraName(era.id)}</span>
                    <strong>{percent.format(era.percent)}%</strong>
                    <progress value={era.owned} max={era.cards} aria-hidden="true" />
                  </li>
                ))}
              </ul>
            )}
          </section>
        )}
      </header>

      {meta && meta.packs.length > 0 && (
        <details className="pack-progress-box">
          <summary>Por pacote</summary>
          {groupByEra(meta.packs, (item) => packEras.get(item.id)).map(({ id, name, items }) => (
            <Fragment key={id}>
              {name && <h3>{name}</h3>}
              <ul className="pack-progress">
                {items.map((item) => (
                  <li key={item.id}>
                    <button
                      type="button"
                      aria-pressed={pack === String(item.id)}
                      onClick={() => {
                        setPack(pack === String(item.id) ? "" : String(item.id));
                        setAll(true);
                        setShown(PAGE);
                      }}
                    >
                      <span>{packNames.get(item.id)}</span> <span>{progressText(item)}</span>
                      <progress value={item.owned} max={item.cards} aria-hidden="true" />
                    </button>
                  </li>
                ))}
              </ul>
            </Fragment>
          ))}
        </details>
      )}

      <div className="segmented" role="group" aria-label="Quais cartas mostrar">
        <button
          type="button"
          aria-pressed={!all}
          onClick={() => {
            setAll(false);
            setShown(PAGE);
          }}
        >
          Tenho
        </button>
        <button
          type="button"
          aria-pressed={all}
          onClick={() => {
            setAll(true);
            setShown(PAGE);
          }}
        >
          Todas
        </button>
      </div>

      <CatalogFilters
        title="Filtros da coleção"
        eras={catalog.data?.eras}
        filters={filters}
        onChange={(change) => {
          setFilters((old) => ({ ...old, ...change }));
          setShown(PAGE);
        }}
        pack={pack}
        onPack={(value) => {
          setPack(value);
          setShown(PAGE);
        }}
        packs={catalog.data?.packs ?? []}
        results={collection.data && catalog.data ? results.length : undefined}
        onReset={() => {
          setFilters(EMPTY_FILTERS);
          setPack("");
          setShown(PAGE);
        }}
        canReset={filtersChanged(filters, pack)}
      />

      <div className="catalog-body">
        {selected > 0 && (
          <CardPanel
            cardId={selected}
            language={language}
            onLanguage={setLanguage}
            packs={packNames}
            wide={wide}
            onClose={() => {
              setSelected(0);
              replaceQuery({ carta: "" });
            }}
          >
            <OwnedCopies copies={collection.data ? (owned.get(selected) ?? 0) : undefined} />
          </CardPanel>
        )}
        <section className="results" aria-label="Cartas da coleção">
          <p role="status">
            {collection.data && catalog.data
              ? `${results.length} ${results.length === 1 ? "carta" : "cartas"}`
              : "Carregando a coleção…"}
          </p>
          <ul className="card-grid">
            {results.slice(0, shown).map((card, index) => {
              const copies = owned.get(card.id) ?? 0;
              return (
                <li key={card.id}>
                  <CardTile
                    card={card}
                    language={language}
                    priority={index < FIRST_TILES}
                    selected={selected === card.id}
                    missing={copies === 0}
                    onSelect={() => {
                      setSelected(card.id);
                      replaceQuery({ carta: String(card.id) });
                      if (fresh.has(card.id)) markSeen([card.id]);
                    }}
                  >
                    {fresh.has(card.id) && <span className="badge new-card">Nova</span>}
                    {copies > 0 && (
                      <span className="badge">
                        {copies} {copies === 1 ? "cópia" : "cópias"}
                      </span>
                    )}
                  </CardTile>
                </li>
              );
            })}
          </ul>
          {results.length > shown && (
            <button
              type="button"
              onClick={() => startTransition(() => setShown((value) => value + PAGE))}
            >
              Mostrar mais
            </button>
          )}
        </section>
      </div>
    </main>
  );
}
