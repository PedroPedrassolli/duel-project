export function LoadError(props: { what: string; error: Error; onRetry: () => void }) {
  return (
    <div role="alert" className="load-error">
      <p>
        Não deu para carregar {props.what}. {props.error.message}
      </p>
      <button type="button" className="secondary" onClick={props.onRetry}>
        Tentar de novo
      </button>
    </div>
  );
}
