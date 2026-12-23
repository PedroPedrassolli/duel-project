import { useState } from "react";
import type { CardSummary } from "../catalog/api.ts";
import type { Language } from "../catalog/cards.ts";
import { CardPanel } from "../catalog/CardPanel.tsx";
import { useCardLanguage } from "../catalog/language.ts";
import { useCatalog, NO_PACKS } from "../catalog/api.ts";
import { BusyButton } from "../BusyButton.tsx";
import type { BuiltDeck as Built } from "./api.ts";
import { BuildNotes } from "./BuildNotes.tsx";
import { buildNotes } from "./buildNotes.ts";
import { DeckSection } from "./DeckSection.tsx";
import { TypeCounts } from "./TypeCounts.tsx";
import { sectionCount, typeCounts } from "./deck.ts";

type Props = {
  name: string;
  built: Built;
  cards: Map<number, CardSummary>;
  language: Language;
  saving: boolean;
  onSave: () => void;
};

export function BuiltDeck({ name, built, cards, language, saving, onSave }: Props) {
  const [reading, setReading] = useState(0);
  const [, setLanguage] = useCardLanguage();
  const packs = useCatalog().data?.packNames ?? NO_PACKS;
  return (
    <div className="built-deck">
      <p role="status">Deck montado em volta de {name}.</p>
      <TypeCounts
        counts={typeCounts(built.cards, cards, "main")}
        extra={sectionCount(built.cards, "extra")}
      />
      <BuildNotes notes={buildNotes(built, cards, language, name)} />
      {(["main", "extra"] as const).map((section) => (
        <DeckSection
          key={section}
          section={section}
          rows={built.cards}
          cards={cards}
          language={language}
          selected={reading}
          onSelect={setReading}
        />
      ))}
      <p className="actions build-actions">
        <BusyButton type="button" className="cta" busy={saving} onClick={onSave}>
          Criar este deck
        </BusyButton>
      </p>
      {reading > 0 && (
        <CardPanel
          cardId={reading}
          language={language}
          onLanguage={setLanguage}
          packs={packs}
          wide={false}
          onClose={() => setReading(0)}
        />
      )}
    </div>
  );
}
