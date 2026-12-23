import { useEffect, useRef, type ReactNode } from "react";
import { ArtHead, type Art } from "./ArtHead.tsx";

type Props = {
  id: string;
  kicker: string;
  name: string;
  art?: Art;
  note?: ReactNode;
  action?: ReactNode;
  closeLabel?: string;
  onClose: () => void;
  children: ReactNode;
};

export function PickerDialog({ closeLabel = "Cancelar", ...props }: Props) {
  const dialog = useRef<HTMLDialogElement>(null);
  const close = () => dialog.current?.close();

  useEffect(() => {
    if (!dialog.current?.open) dialog.current?.showModal();
  }, []);

  return (
    <dialog
      ref={dialog}
      className="duel-dialog picker-dialog"
      closedby="any"
      aria-labelledby={props.id}
      onClose={props.onClose}
    >
      <ArtHead id={props.id} kicker={props.kicker} name={props.name} art={props.art}>
        <button
          type="button"
          className="secondary picker-close"
          aria-label="Fechar"
          onClick={close}
        >
          ×
        </button>
      </ArtHead>
      {props.children}
      <footer className="picker-foot">
        {props.note}
        <p className="actions">
          {props.action}
          <button type="button" className="secondary" onClick={close}>
            {closeLabel}
          </button>
        </p>
      </footer>
    </dialog>
  );
}
