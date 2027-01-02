import { CardImage } from "../catalog/CardImage.tsx";
import { IMAGE_WIDTHS, displayName } from "../catalog/cards.ts";
import { useCardLanguage } from "../catalog/language.ts";
import { formatNumber } from "../format.ts";
import { LockIcon } from "../LockIcon.tsx";
import { type Character } from "./api.ts";

const HEAD_AT_TOP = new Set(["ghost_gal", "gore", "blue_angel"]);

export function CharacterItem(props: {
  character: Character;
  next: boolean;
  onDuel: () => void;
  onRecipe: () => void;
}) {
  const { character, onDuel } = props;
  const [language] = useCardLanguage();
  const card = character.signature;
  const cardName = card ? displayName(card, language) : null;
  const locked = character.status === "locked";
  const wins = character.wins === 1 ? "1 vez" : `${character.wins} vezes`;
  return (
    <li className={`character ${character.status}${props.next ? " next" : ""}`}>
      <span
        className={`character-art card-art${HEAD_AT_TOP.has(character.id) ? " head-at-top" : ""}`}
      >
        <CardImage
          card={card}
          size="m"
          width={IMAGE_WIDTHS.m}
          height={391}
          sizes="(width >= 36rem) 19rem, 60vw"
          lazy
        />
        {locked ? (
          <span className="character-tag">
            <LockIcon className="character-lock-icon" />
            Trancado
          </span>
        ) : props.next ? (
          <span className="character-tag">Próximo desafio</span>
        ) : (
          character.status === "beaten" && (
            <span className="character-tag">
              <span aria-hidden="true">✓ </span>Vencido {wins}
            </span>
          )
        )}
      </span>
      <div className="character-text">
        <h3>{character.name}</h3>
        {character.level > 0 && (
          <span
            className="character-level"
            role="img"
            aria-label={`Deck de nível ${character.level}`}
          >
            {"★".repeat(character.level)}
          </span>
        )}
        <p className="character-description">{character.description}</p>
        <p className="hint">
          {cardName && <>Primeira vitória: a carta {cardName}. </>}
          Toda vitória: +{formatNumber(character.bonus)} DP.
        </p>
        <div className="character-action">
          {locked ? (
            <p className="character-lock">{character.unlock_hint}</p>
          ) : (
            <>
              <button type="button" className="cta" onClick={onDuel}>
                Duelar<span className="visually-hidden"> contra {character.name}</span>
              </button>
              {character.status === "beaten" && (
                <button type="button" className="secondary" onClick={props.onRecipe}>
                  Usar como receita
                  <span className="visually-hidden"> o deck de {character.name}</span>
                </button>
              )}
            </>
          )}
        </div>
      </div>
    </li>
  );
}
