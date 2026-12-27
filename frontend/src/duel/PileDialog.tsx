import { useModal } from "../useModal.ts";
import type { Props } from "./boardTypes.ts";
import { PileList } from "./PileList.tsx";
import { pilesOf } from "./piles.ts";
import { PileTabs } from "./PileTabs.tsx";

type PileDialogProps = Props & {
  pile: string | null;
  onPile: (key: string) => void;
  onClose: () => void;
};

export function PileDialog(props: PileDialogProps) {
  const dialog = useModal(props.pile !== null);
  const piles = pilesOf(props.view, props.names);
  const current = piles.find((pile) => pile.key === props.pile) ?? piles[0];
  const show = (place: string, code: number) => {
    dialog.current?.close();
    if (props.onCardAt) props.onCardAt(place, code);
    else props.onCard(code);
  };
  return (
    <dialog
      ref={dialog}
      className="pile-dialog pile-window"
      closedby="any"
      aria-labelledby="pile-title"
      data-rival={current?.team !== props.view.you || undefined}
      onClose={props.onClose}
    >
      {props.pile !== null && current && (
        <>
          <h2 id="pile-title" className="visually-hidden">
            {current.title} ({current.cards.length})
          </h2>
          <PileTabs {...props} piles={piles} current={current} />
          <PileList key={current.key} {...props} pile={current} onShow={show} />
          <form method="dialog">
            <button type="submit" autoFocus>
              Fechar
            </button>
          </form>
        </>
      )}
    </dialog>
  );
}
