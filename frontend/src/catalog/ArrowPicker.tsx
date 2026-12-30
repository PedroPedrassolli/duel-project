import { ARROWS, arrowTurn } from "../duel/linkArrows.ts";

const READING_ORDER = [0x40, 0x80, 0x100, 0x8, 0, 0x20, 0x1, 0x2, 0x4];

export function ArrowPicker(props: { value: number; onChange: (arrows: number) => void }) {
  return (
    <fieldset className="arrow-picker">
      <legend>Setas de Link</legend>
      <div>
        {READING_ORDER.map((bit) => {
          const arrow = ARROWS.find(([arrowBit]) => arrowBit === bit);
          if (!arrow)
            return (
              <button
                key="limpar"
                type="button"
                className="arrow-clear"
                aria-label="Limpar as setas"
                disabled={props.value === 0}
                onClick={() => props.onChange(0)}
              >
                <svg viewBox="-5 -5 10 10" aria-hidden="true">
                  <path d="M-3-3 3 3M3-3-3 3" />
                </svg>
              </button>
            );
          const [, right, up, name] = arrow;
          return (
            <button
              key={bit}
              type="button"
              aria-label={`Seta para ${name}`}
              aria-pressed={(props.value & bit) !== 0}
              onClick={() => props.onChange(props.value ^ bit)}
            >
              <svg viewBox="-5 -5 10 10" aria-hidden="true">
                <path
                  d={right && up ? "M-3-3H3V3Z" : "M-4 2.4 0-2.8 4 2.4Z"}
                  transform={`rotate(${arrowTurn(right, up)})`}
                />
              </svg>
            </button>
          );
        })}
      </div>
      <p>Mostra os monstros que têm todas as setas marcadas.</p>
    </fieldset>
  );
}
