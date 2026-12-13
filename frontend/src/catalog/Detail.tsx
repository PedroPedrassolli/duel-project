import { CardImage } from "./CardImage.tsx";
import type { CardDetail } from "./api.ts";
import { type Language, cardText, frame, displayName, IMAGE_WIDTHS, typeLine } from "./cards.ts";
import { label, BANLIST, RARITIES } from "./labels.ts";
import { ExternalLink } from "../ExternalLink.tsx";
import { Stats } from "./Stats.tsx";
import { Choices } from "./Choices.tsx";

export function Detail({
  card,
  pending,
  language,
  packs,
  onLanguage,
}: {
  card: CardDetail;
  pending?: "loading" | "failed";
  language: Language;
  packs: Map<number, string>;
  onLanguage?: (language: Language) => void;
}) {
  const other = language === "pt" ? card.name : card.name_pt;
  const { text, note } = pending
    ? { text: pending === "failed" ? "Não deu para carregar o texto." : "Carregando o texto…" }
    : cardText(card, language);
  return (
    <article className={`detail frame-${frame(card)}`}>
      <h2 id="detail-title">{displayName(card, language)}</h2>
      {other && other !== displayName(card, language) && <p className="other-name">{other}</p>}
      <div key={card.id} className="detail-image-box">
        <CardImage
          card={card}
          size="m"
          width={IMAGE_WIDTHS.m}
          height={391}
          className="detail-image-thumb"
          alt={card.image === undefined ? `Carta ${displayName(card, language)}, sem imagem` : ""}
        />
        <CardImage
          card={card}
          size="m"
          width={IMAGE_WIDTHS.m}
          height={391}
          className="detail-image"
          alt={`Imagem da carta ${displayName(card, language)}`}
          zoom
          ifMissing="nothing"
        />
      </div>
      <p className="type-line">{typeLine(card)}</p>
      <Stats card={card} />
      {card.banlist && <p className="badge">{label(BANLIST, card.banlist)}</p>}
      <p className="text">{text}</p>
      {note && <p className="muted">{note}</p>}
      {onLanguage && (
        <Choices
          name="language"
          title="Texto das cartas"
          value={language}
          options={{ pt: "Português", en: "Inglês" }}
          onChange={(value) => onLanguage(value as Language)}
        />
      )}
      {card.name_in_game && <p className="muted">No jogo: {card.name_in_game}</p>}
      {card.packs && (
        <>
          <h3>Pacotes</h3>
          <ul className="packs">
            {card.packs.map((item) => (
              <li key={item.id}>
                {packs.get(item.id)} · {label(RARITIES, item.rarity)}
              </li>
            ))}
          </ul>
        </>
      )}
      {card.source && (
        <p className="muted">
          Dados da <ExternalLink href={card.source}>Yugipedia</ExternalLink> (CC BY-SA).
        </p>
      )}
    </article>
  );
}
