export type Status = { ok: boolean; label: string };

export function OptionStatus({ ok, label }: Status) {
  return (
    <span className={ok ? "option-status" : "option-status short"}>
      {ok ? `✓ ${label}` : label}
    </span>
  );
}
