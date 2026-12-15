import { useState } from "react";
import { BusyButton } from "./BusyButton.tsx";

export function LoadError(props: { what: string; error: Error; onRetry: () => Promise<unknown> }) {
  const [retrying, setRetrying] = useState(false);

  function retry() {
    setRetrying(true);
    void props.onRetry().finally(() => setRetrying(false));
  }

  return (
    <div role="alert" className="load-error">
      <p>
        Não deu para carregar {props.what}. {props.error.message}
      </p>
      <BusyButton type="button" className="secondary" busy={retrying} onClick={retry}>
        Tentar de novo
      </BusyButton>
    </div>
  );
}
