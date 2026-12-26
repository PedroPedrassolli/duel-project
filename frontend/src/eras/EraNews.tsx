import { Link } from "react-router";
import { useDmEra, useNewEras } from "../brand.ts";
import { PERSONAL } from "../browserData.ts";
import { usePreference } from "../preferences.ts";

const NEW_ERAS = {
  id: "vista",
  title: "Chegaram o 5D's, o ZEXAL e o Arc-V",
  text: "Quase 5 mil cartas, 32 rivais e 77 pacotes novos. Tudo se mistura com as suas cartas de sempre.",
  first: "5ds",
};

const DM_ERA = {
  id: "dm",
  title: "Chegou a era DM",
  text: "O começo de tudo agora tem a própria seção: rivais novos, da Téa ao Marik, e os pacotes do DM separados na loja.",
  first: "dm",
};

export function EraNews() {
  const open = useNewEras();
  const news = useDmEra() ? DM_ERA : NEW_ERAS;
  const [seen, setSeen] = usePreference(PERSONAL.eraNews, (stored) => stored ?? "");
  if (!open || seen === news.id || seen === DM_ERA.id) return null;
  return (
    <section className="era-news" aria-labelledby="era-news-title">
      <div>
        <h2 id="era-news-title">{news.title}</h2>
        <p>{news.text}</p>
      </div>
      <p className="actions">
        <Link className="cta" to={`/personagens?epoca=${news.first}`}>
          Ver os rivais novos
        </Link>
        <button type="button" className="cta secondary" onClick={() => setSeen(news.id)}>
          Fechar
        </button>
      </p>
    </section>
  );
}
