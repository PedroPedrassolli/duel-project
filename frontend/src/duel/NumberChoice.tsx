import type { PromptProps } from "./promptParts.ts";
import { Choice } from "./Choice.tsx";

export function NumberChoice(props: PromptProps) {
  const options = (props.prompt.options as number[] | undefined) ?? [];
  return (
    <p className="actions">
      {options.map((value, index) => (
        <Choice key={index} label={String(value)} onClick={() => props.onAnswer({ index })} />
      ))}
    </p>
  );
}
