import { useState } from "react";
import { BusyButton } from "./BusyButton.tsx";

type Query = { error: Error | null; refetch: () => Promise<unknown> };

export function LoadError({ what, query }: { what: string; query: Query }) {
  const [retrying, setRetrying] = useState<Error | null>(null);
  const error = query.error ?? retrying;
  if (!error) return null;

  function retry() {
    setRetrying(error);
    void query.refetch().finally(() => setRetrying(null));
  }

  return (
    <div role="alert" className="load-error">
      <p>
        Não deu para carregar {what}. {error.message}
      </p>
      <BusyButton type="button" className="secondary" busy={retrying !== null} onClick={retry}>
        Tentar de novo
      </BusyButton>
    </div>
  );
}
