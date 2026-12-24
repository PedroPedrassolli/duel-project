import type { ReactNode } from "react";
import { Link } from "react-router";
import type { Progress } from "./api.ts";
import { progressText } from "./progressText.ts";

type Props = {
  view: "cards" | "packs";
  total?: Progress;
  children?: ReactNode;
};

export function CollectionHead({ view, total, children }: Props) {
  return (
    <>
      <header className="catalog-header collection-header">
        <h1>Coleção</h1>
        {total && (
          <section aria-labelledby="progress-title" className="progress">
            <h2 id="progress-title">Você tem {progressText(total)} cartas do jogo</h2>
            <progress value={total.owned} max={total.cards} aria-labelledby="progress-title" />
            {children}
          </section>
        )}
      </header>
      <nav className="group-tabs collection-tabs" aria-label="Ver a coleção">
        <Link to="/colecao" aria-current={view === "cards" ? "true" : undefined}>
          Cartas
        </Link>
        <Link to="/colecao/pacotes" aria-current={view === "packs" ? "true" : undefined}>
          Por pacote
        </Link>
      </nav>
    </>
  );
}
