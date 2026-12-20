import { useRef } from "react";
import { BusyButton } from "../BusyButton.tsx";

export function SurrenderButton(props: { surrendering: boolean; onSurrender: () => void }) {
  const dialog = useRef<HTMLDialogElement>(null);
  return (
    <>
      <BusyButton
        type="button"
        className="secondary"
        busy={props.surrendering}
        onClick={() => dialog.current?.showModal()}
      >
        Desistir
      </BusyButton>
      <dialog
        ref={dialog}
        className="pile-dialog"
        closedby="any"
        aria-labelledby="surrender-title"
        onClose={() => {
          if (dialog.current?.returnValue === "surrender") props.onSurrender();
          if (dialog.current) dialog.current.returnValue = "";
        }}
      >
        <h2 id="surrender-title">Desistir do duelo?</h2>
        <p>Você perde, e a sala volta a esperar os dois ficarem prontos.</p>
        <form method="dialog" className="dialog-actions">
          <button type="submit" value="" className="secondary">
            Continuar jogando
          </button>
          <BusyButton type="submit" value="surrender" className="danger" busy={props.surrendering}>
            Desistir
          </BusyButton>
        </form>
      </dialog>
    </>
  );
}
