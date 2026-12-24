import { Link } from "react-router";

export function LessonGuide(props: {
  name: string;
  step: number;
  steps: number;
  text: string;
  alone?: boolean;
  onHint: () => void;
}) {
  return (
    <section className="lesson-guide" aria-label={`Lição: ${props.name}`}>
      <p className="lesson-guide-head">
        <span className="lesson-count">
          Passo {props.step} de {props.steps}
        </span>
        {props.alone && (
          <button type="button" className="link-button" onClick={props.onHint}>
            Mostrar onde
          </button>
        )}
        <Link to="/aprender">Sair</Link>
      </p>
      <progress value={props.step} max={props.steps} aria-hidden="true" />
      <p className="lesson-text" role="status">
        {props.text}
      </p>
    </section>
  );
}
