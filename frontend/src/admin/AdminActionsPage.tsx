import { useSearchParams } from "react-router";
import { LoadError } from "../LoadError.tsx";
import { useAdminActions } from "./api.ts";
import { KINDS } from "./format.ts";
import { AdminOnly } from "./AdminOnly.tsx";
import { AdminNav } from "./AdminNav.tsx";
import { ActionRows } from "./ActionRows.tsx";
import { BusyButton } from "../BusyButton.tsx";

export function AdminActionsPage() {
  return (
    <AdminOnly title="Admin">
      <ActionHistory />
    </AdminOnly>
  );
}

function ActionHistory() {
  const [params, setParams] = useSearchParams();
  const filters = {
    kind: params.get("tipo") ?? "",
    user_id: params.get("jogador") ?? "",
    from: params.get("de") ?? "",
    to: params.get("ate") ?? "",
  };
  const actions = useAdminActions(filters);
  const rows = actions.data?.pages.flatMap((page) => page.data) ?? [];
  const filter = (key: string, value: string) => {
    const next = new URLSearchParams(params);
    if (value) next.set(key, value);
    else next.delete(key);
    setParams(next);
  };

  return (
    <main className="page admin-page">
      <h1>Histórico do admin</h1>
      <AdminNav />
      <div className="admin-filters">
        <div className="field">
          <label htmlFor="admin-kind">Tipo</label>
          <select
            id="admin-kind"
            value={filters.kind}
            onChange={(event) => filter("tipo", event.target.value)}
          >
            <option value="">Todos</option>
            {Object.entries(KINDS).map(([value, label]) => (
              <option key={value} value={value}>
                {label}
              </option>
            ))}
          </select>
        </div>
        <div className="field">
          <label htmlFor="admin-from">De</label>
          <input
            id="admin-from"
            type="date"
            value={filters.from}
            onChange={(event) => filter("de", event.target.value)}
          />
        </div>
        <div className="field">
          <label htmlFor="admin-to">Até</label>
          <input
            id="admin-to"
            type="date"
            value={filters.to}
            onChange={(event) => filter("ate", event.target.value)}
          />
        </div>
        {filters.user_id && (
          <button type="button" className="secondary" onClick={() => filter("jogador", "")}>
            Ver de todos os jogadores
          </button>
        )}
      </div>
      {actions.isError && (
        <LoadError what="o histórico" error={actions.error} onRetry={() => actions.refetch()} />
      )}
      {actions.isSuccess && rows.length === 0 && <p>Nenhuma ação com estes filtros.</p>}
      <ActionRows actions={rows} />
      {actions.hasNextPage && (
        <p className="actions">
          <BusyButton
            type="button"
            className="secondary"
            busy={actions.isFetchingNextPage}
            onClick={() => actions.fetchNextPage()}
          >
            Carregar mais
          </BusyButton>
        </p>
      )}
    </main>
  );
}
