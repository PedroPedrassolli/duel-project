import { Link } from "react-router";
import { useModal } from "../useModal.ts";
import type { LessonSummary } from "./api.ts";

export function LessonEnd(props: {
  name: string;
  ending: string;
  prize?: number;
  next?: LessonSummary;
  visitor: boolean;
  onRepeat: () => void;
}) {
  const dialog = useModal(true);
  return (
    <dialog ref={dialog} className="duel-dialog duel-result" aria-labelledby="lesson-end-title">
      <h2 id="lesson-end-title" className="result-title win">
        Lição concluída
      </h2>
      <p>{props.ending}</p>
      {props.prize !== undefined && <p className="lesson-prize">+{props.prize} DP</p>}
      {props.visitor && (
        <p className="muted">
          <Link to="/cadastro">Crie uma conta</Link> para guardar o progresso e ganhar o DP.
        </p>
      )}
      <p className="duel-actions">
        {props.next && (
          <Link className="cta" to={`/aprender/${props.next.id}`}>
            Próxima: {props.next.name}
          </Link>
        )}
        <button type="button" className="cta secondary" onClick={props.onRepeat}>
          Repetir
        </button>
        <Link className="cta secondary" to="/aprender">
          Ver as lições
        </Link>
      </p>
    </dialog>
  );
}
