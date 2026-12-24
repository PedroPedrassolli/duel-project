import { useModal } from "../useModal.ts";
import { CardImage } from "../catalog/CardImage.tsx";
import { displayName } from "../catalog/cards.ts";
import type { Command } from "./commands.ts";
import type { DialogBase } from "./dialogBase.ts";
import { CardText } from "./CardText.tsx";

export function CardActionsDialog(
  props: DialogBase & { code: number | null; actions: Command[]; onClose: () => void },
) {
  const open = props.code !== null && props.actions.length > 0;
  const dialog = useModal(open);
  const data = props.code ? props.cards.get(props.code) : undefined;
  const name = data ? displayName(data, props.language) : "Carta";
  return (
    <dialog
      ref={dialog}
      className="duel-dialog card-actions"
      closedby="any"
      aria-labelledby="card-actions-title"
      onClose={props.onClose}
    >
      {open && (
        <>
          <header className="duel-dialog-header">
            <h2 id="card-actions-title">{name}</h2>
          </header>
          {props.tip && <p className="lesson-tip">{props.tip}</p>}
          <div className="card-actions-body">
            <CardImage card={data} size="m" width={134} height={196} />
            <p className="actions">
              {props.actions.map((item) => (
                <button
                  key={`${item.command}-${item.index}`}
                  type="button"
                  className="cta"
                  disabled={props.pending}
                  onClick={() => {
                    props.onAnswer({ command: item.command, index: item.index });
                    dialog.current?.close();
                  }}
                >
                  {item.verb}
                  {item.card.text && <span className="choice-detail">{item.card.text}</span>}
                </button>
              ))}
              <button type="button" className="secondary" onClick={() => dialog.current?.close()}>
                Cancelar
              </button>
            </p>
          </div>
          <CardText code={props.code} cards={props.cards} language={props.language} />
        </>
      )}
    </dialog>
  );
}
