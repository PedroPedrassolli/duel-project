import { ARROW_NAMES } from "../duel/linkArrows.ts";

export function ArrowPicker(props: { value: number; onChange: (arrows: number) => void }) {
  return (
    <div className="arrow-picker" role="group" aria-label="Setas de Link">
      <span aria-hidden="true">Setas de Link</span>
      <div>
        {ARROW_NAMES.map(([bit, symbol, name]) => (
          <button
            key={bit}
            type="button"
            aria-label={name}
            aria-pressed={(props.value & bit) !== 0}
            onClick={() => props.onChange(props.value ^ bit)}
          >
            {symbol}
          </button>
        ))}
      </div>
    </div>
  );
}
