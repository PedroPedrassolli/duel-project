import type { CSSProperties } from "react";
import { ERAS, fullRows, type Era, type EraId } from "./eras.ts";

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
  const { value, onChange, notes, label = "Época", all = !notes, eras = ERAS } = props;
  const tabs = all ? [ALL, ...eras] : eras;
  const rows = fullRows(tabs.length);
  return (
    <div
      data-many={tabs.length > 5 || undefined}
      style={{ "--columns": rows.columns, "--first": rows.first } as CSSProperties}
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
