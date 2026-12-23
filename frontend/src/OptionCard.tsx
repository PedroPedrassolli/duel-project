import type { ReactNode } from "react";
import { OptionStatus, type Status } from "./OptionStatus.tsx";

type Props = {
  group: string;
  value: string | number;
  checked: boolean;
  onChoose: () => void;
  title: string;
  status?: Status;
  children: ReactNode;
};

export function OptionCard({ status, ...props }: Props) {
  return (
    <label className="deck-option">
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
      {status && <OptionStatus {...status} />}
    </label>
  );
}
