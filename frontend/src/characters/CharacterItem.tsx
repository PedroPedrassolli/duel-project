import { CardImage } from "../catalog/CardImage.tsx";
import { IMAGE_WIDTHS, displayName } from "../catalog/cards.ts";
import { useCardLanguage } from "../catalog/language.ts";
import { formatNumber } from "../format.ts";
import { LockIcon } from "../LockIcon.tsx";
import { type Character } from "./api.ts";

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
  return (
    <li className={`character ${character.status}${props.next ? " next" : ""}`}>
      <div className="character-bar">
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
      </div>
      <span className="character-art card-art">
        <CardImage card={card} size="m" width={IMAGE_WIDTHS.m} height={391} lazy />
        {locked && <LockIcon className="character-lock-icon" />}
      </span>
      <div className="character-text">
        {props.next && <p className="character-next">Próximo desafio</p>}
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
              {character.status === "beaten" && (
                <p className="character-wins">
                  Vencido {character.wins === 1 ? "1 vez" : `${character.wins} vezes`}
                </p>
              )}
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
