import { Link } from "react-router";
import { PERSONAL } from "../browserData.ts";
import { usePreference } from "../preferences.ts";
import { showsVrains } from "./eras.ts";
import { useEras } from "./useEras.ts";

const DM = {
  era: "dm",
  title: "Chegou a era DM",
  text: "O começo de tudo agora tem a própria seção: rivais novos, da Téa ao Marik, e os pacotes do DM separados na loja.",
};
const VRAINS = {
  era: "vrains",
  title: "Chegou a era VRAINS",
  text: "Agora dá para fazer a Invocação-Link. São 12 rivais novos, do Cavaleiro de Hanoi ao Playmaker, e os pacotes do VRAINS na loja.",
};

export function EraNews() {
  const news = showsVrains(useEras()) ? VRAINS : DM;
  const [seen, setSeen] = usePreference(PERSONAL.eraNews, (stored) => stored ?? "");
  if (seen === news.era) return null;
  return (
    <section className="era-news" aria-labelledby="era-news-title">
      <div>
        <h2 id="era-news-title">{news.title}</h2>
        <p>{news.text}</p>
      </div>
      <p className="actions">
        <Link className="cta" to={`/personagens?epoca=${news.era}`}>
          Ver os rivais novos
        </Link>
        <button type="button" className="cta secondary" onClick={() => setSeen(news.era)}>
          Fechar
        </button>
      </p>
    </section>
  );
}
