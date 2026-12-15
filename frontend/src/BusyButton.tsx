import type { ComponentProps } from "react";

type Props = ComponentProps<"button"> & { busy: boolean };

export function BusyButton({ busy, disabled, children, ...rest }: Props) {
  return (
    <button {...rest} disabled={busy || disabled} aria-busy={busy || undefined}>
      {busy && <span className="spinner" aria-hidden="true" />}
      {children}
    </button>
  );
}
