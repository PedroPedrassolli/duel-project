import { CardImage } from "../catalog/CardImage.tsx";
import type { Character } from "./api.ts";

export function CharacterHead(props: {
  id: string;
  kicker: string;
  character: Character | undefined;
  onClose: () => void;
}) {
  const { character } = props;
  return (
    <header className="deck-dialog-head">
      {character?.signature && (
        <span className="deck-dialog-art card-art" aria-hidden="true">
          <CardImage
            card={character.signature}
            size="m"
            width={268}
            height={391}
            sizes="34rem"
            ifMissing="nothing"
          />
        </span>
      )}
      <h2 id={props.id}>
        <span className="hero-kicker">{props.kicker}</span>{" "}
        <span className="deck-dialog-name">{character?.name ?? "um personagem"}</span>
      </h2>
      <button
        type="button"
        className="secondary deck-dialog-close"
        aria-label="Fechar"
        onClick={props.onClose}
      >
        ×
      </button>
    </header>
  );
}
