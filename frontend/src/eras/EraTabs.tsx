import type { CSSProperties } from "react";
import { fullRows, showsVrains, type Era, type EraId } from "./eras.ts";
import { useEras } from "./useEras.ts";

const ALL = { id: "", name: "Todas", short: "Todas" } as const;

type Props = {
  value: string;
  onChange: (era: EraId | "") => void;
  notes?: Record<string, string>;
  label?: string;
  all?: boolean;
  eras?: readonly Era[];
};

export function EraTabs(props: Props) {
  const { value, onChange, notes, label = "Época", all = !notes } = props;
  const shown = useEras();
  const eras = props.eras ?? shown;
  const tabs = all ? [ALL, ...eras] : eras;
  const { columns, first } = fullRows(tabs.length);
  return (
    <div
      data-rows={showsVrains(eras) ? (tabs.length > 5 ? "many" : "few") : undefined}
      style={{ "--columns": columns, "--first": first } as CSSProperties}
      className={notes ? "segmented era-tabs with-notes" : "segmented era-tabs"}
      role="group"
      aria-label={label}
    >
      {tabs.map((era) => (
        <button
          key={era.id}
          type="button"
          aria-pressed={value === era.id}
          aria-label={notes ? `${era.name} ${notes[era.id]}` : era.name}
          onClick={() => onChange(era.id)}
        >
          <span className="era-short">{era.short}</span>{" "}
          <span className="era-name">{era.name}</span>{" "}
          {notes && <span className="era-note">{notes[era.id]}</span>}
        </button>
      ))}
    </div>
  );
}
