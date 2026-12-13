import { useModal } from "../useModal.ts";
import type { Prompt } from "./api.ts";
import { promptTitle, PromptBody } from "./PromptPanel.tsx";
import type { DialogBase } from "./dialogBase.ts";

export function CommandsDialog(
  props: DialogBase & { prompt: Prompt; open: boolean; onClose: () => void },
) {
  const dialog = useModal(props.open);
  return (
    <dialog
      ref={dialog}
      className="duel-dialog"
      closedby="any"
      aria-labelledby="commands-title"
      onClose={props.onClose}
    >
      {props.open && (
        <>
          <header className="duel-dialog-header">
            <h2 id="commands-title">{promptTitle(props.prompt, props)}</h2>
            <button type="button" className="secondary" onClick={() => dialog.current?.close()}>
              Fechar
            </button>
          </header>
          <PromptBody
            {...props}
            onAnswer={(response) => {
              props.onAnswer(response);
              dialog.current?.close();
            }}
          />
        </>
      )}
    </dialog>
  );
}
