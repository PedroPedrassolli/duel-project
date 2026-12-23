import type { ReactNode } from "react";

type Props = {
  group: string;
  value: string | number;
  checked: boolean;
  onChoose: () => void;
  title: string;
  status?: { ok: boolean; label: string };
  children: ReactNode;
};

export function OptionCard({ status, ...props }: Props) {
  return (
    <label className={status?.ok === false ? "deck-option short" : "deck-option"}>
      <input
        type="radio"
        name={props.group}
        value={props.value}
        checked={props.checked}
        onChange={props.onChoose}
      />
      <span className="deck-option-text">
        <strong>{props.title}</strong>
        {props.children}
      </span>
      {status && (
        <span className="deck-option-status">{status.ok ? `✓ ${status.label}` : status.label}</span>
      )}
    </label>
  );
}
