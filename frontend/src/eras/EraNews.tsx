import { Link } from "react-router";
import { PERSONAL } from "../browserData.ts";
import { usePreference } from "../preferences.ts";

const NEWS = "vrains";

export function EraNews() {
  const [seen, setSeen] = usePreference(PERSONAL.eraNews, (stored) => stored ?? "");
  if (seen === NEWS) return null;
  return (
    <section className="era-news" aria-labelledby="era-news-title">
      <div>
        <h2 id="era-news-title">Chegou a era VRAINS</h2>
        <p>
          Agora dá para fazer a Invocação-Link. São 12 rivais novos, do Cavaleiro de Hanoi ao
          Playmaker, e os pacotes do VRAINS na loja.
        </p>
      </div>
      <p className="actions">
        <Link className="cta" to="/personagens?epoca=vrains">
          Ver os rivais novos
        </Link>
        <button type="button" className="cta secondary" onClick={() => setSeen(NEWS)}>
          Fechar
        </button>
      </p>
    </section>
  );
}
