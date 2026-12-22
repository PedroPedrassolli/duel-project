import { ERAS } from "./eras.ts";

const ALL = { id: "", name: "Todas", short: "Todas" };

export function EraTabs(props: { value: string; onChange: (era: string) => void }) {
  return (
    <div className="segmented era-tabs" role="group" aria-label="Época">
      {[ALL, ...ERAS].map((era) => (
        <button
          key={era.id}
          type="button"
          aria-pressed={props.value === era.id}
          aria-label={era.name}
          onClick={() => props.onChange(era.id)}
        >
          <span className="era-short">{era.short}</span>
          <span className="era-name">{era.name}</span>
        </button>
      ))}
    </div>
  );
}
