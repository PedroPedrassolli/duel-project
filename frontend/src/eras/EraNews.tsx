import { Link } from "react-router";
import { useNewEras } from "../brand.ts";
import { PERSONAL } from "../browserData.ts";
import { usePreference } from "../preferences.ts";

export function EraNews() {
  const open = useNewEras();
  const [seen, setSeen] = usePreference(PERSONAL.eraNews, (stored) => stored ?? "");
  if (!open || seen) return null;
  return (
    <section className="era-news" aria-labelledby="era-news-title">
      <div>
        <h2 id="era-news-title">Chegaram o 5D's, o ZEXAL e o Arc-V</h2>
        <p>
          Quase 5 mil cartas, 32 rivais e 77 pacotes novos. Tudo se mistura com as suas cartas de
          sempre.
        </p>
      </div>
      <p className="actions">
        <Link className="cta" to="/personagens?epoca=5ds">
          Ver os rivais novos
        </Link>
        <button type="button" className="cta secondary" onClick={() => setSeen("vista")}>
          Fechar
        </button>
      </p>
    </section>
  );
}
