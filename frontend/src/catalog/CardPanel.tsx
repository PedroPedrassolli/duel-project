import { type ReactNode, useRef, useEffect } from "react";
import { type CardDetail, useCardDetail, useCatalog } from "./api.ts";
import type { Language } from "./cards.ts";
import { Detail } from "./Detail.tsx";
import { ReportLink } from "../report/ReportLink.tsx";

export const WIDE = "(width >= 60rem)";

type Props = {
  cardId: number;
  card?: CardDetail;
  language: Language;
  onLanguage?: (language: Language) => void;
  packs: Map<number, string>;
  wide: boolean;
  onClose: () => void;
  className?: string;
  now?: ReactNode;
  children?: ReactNode;
};

export function CardPanel(props: Props) {
  const detail = useCardDetail(props.cardId);
  const summary = useCatalog().data?.byId.get(props.cardId);
  const card = props.card ?? detail.data ?? summary;
  const pending = props.card || detail.data ? undefined : detail.isError ? "failed" : "loading";
  const body = card ? (
    <Detail
      card={card}
      pending={pending}
      language={props.language}
      packs={props.packs}
      onLanguage={props.onLanguage}
      now={props.now}
    />
  ) : (
    <h2 id="detail-title">{detail.isError ? "Carta não encontrada." : "Carregando a carta…"}</h2>
  );
  const report = card && props.cardId > 0 && (
    <ReportLink
      label="Reportar problema nesta carta"
      report={{ card: { id: props.cardId, name: card.name } }}
    />
  );
  if (!props.wide) {
    if (pending === "loading") return null;
    return (
      <CardDialog onClose={props.onClose} footer={props.children}>
        {body}
        {report}
      </CardDialog>
    );
  }
  return (
    <section
      className={["card-detail", props.className].filter(Boolean).join(" ")}
      aria-labelledby="detail-title"
    >
      {body}
      {report}
      {props.children}
    </section>
  );
}

function CardDialog(props: { onClose: () => void; footer?: ReactNode; children: ReactNode }) {
  const dialog = useRef<HTMLDialogElement>(null);
  const close = useRef<HTMLButtonElement>(null);
  useEffect(() => {
    if (!dialog.current || dialog.current.open) return;
    dialog.current.showModal();
    close.current?.focus();
    dialog.current.scrollTop = 0;
  }, []);
  return (
    <dialog
      ref={dialog}
      className="card-dialog"
      closedby="any"
      aria-labelledby="detail-title"
      onClose={props.onClose}
    >
      {props.children}
      <div className="dialog-footer">
        {props.footer}
        <form method="dialog">
          <button type="submit" ref={close}>
            Fechar
          </button>
        </form>
      </div>
    </dialog>
  );
}
