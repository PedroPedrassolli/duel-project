import type { ReactNode } from "react";
import { useModal } from "./useModal.ts";

export function PlainDialog(props: {
  id: string;
  title: string;
  open: boolean;
  onClose: () => void;
  children: ReactNode;
}) {
  const dialog = useModal(props.open);
  return (
    <dialog
      ref={dialog}
      className="duel-dialog"
      closedby="any"
      aria-labelledby={props.id}
      onClose={props.onClose}
    >
      {props.open && (
        <>
          <header className="duel-dialog-header">
            <h2 id={props.id}>{props.title}</h2>
            <button type="button" className="secondary" onClick={() => dialog.current?.close()}>
              Fechar
            </button>
          </header>
          {props.children}
        </>
      )}
    </dialog>
  );
}
