import { useSearchParams, Link } from "react-router";
import { LoadError } from "../LoadError.tsx";
import { REASONS, reasonLabel } from "../report/reasons.ts";
import { AdminOnly } from "./AdminOnly.tsx";
import { AdminNav } from "./AdminNav.tsx";
import { useBugReports, type ReportState, type BugReport } from "./api.ts";
import { moment } from "../dates.ts";
import { STATES } from "./format.ts";
import { BusyButton } from "../BusyButton.tsx";

export function AdminReportsPage() {
  return (
    <AdminOnly title="Admin">
      <ReportList />
    </AdminOnly>
  );
}

function ReportList() {
  const [params, setParams] = useSearchParams();
  const filters = {
    state: params.get("estado") ?? "",
    reason: params.get("motivo") ?? "",
    card_id: params.get("carta") ?? "",
    from: params.get("de") ?? "",
    to: params.get("ate") ?? "",
  };
  const reports = useBugReports(filters);
  const pages = reports.data?.pages ?? [];
  const rows = pages.flatMap((page) => page.data);
  const counts = pages[0]?.meta.counts;
  const filter = (key: string, value: string) => {
    const next = new URLSearchParams(params);
    if (value) next.set(key, value);
    else next.delete(key);
    setParams(next);
  };

  return (
    <main className="page admin-page">
      <h1>Reports de problema</h1>
      <AdminNav />
      <div className="admin-filters">
        <div className="field">
          <label htmlFor="report-state">Estado</label>
          <select
            id="report-state"
            value={filters.state}
            onChange={(event) => filter("estado", event.target.value)}
          >
            <option value="">Todos</option>
            {Object.entries(STATES).map(([value, label]) => (
              <option key={value} value={value}>
                {counts ? `${label} (${counts[value as ReportState]})` : label}
              </option>
            ))}
          </select>
        </div>
        <div className="field">
          <label htmlFor="report-reason">Motivo</label>
          <select
            id="report-reason"
            value={filters.reason}
            onChange={(event) => filter("motivo", event.target.value)}
          >
            <option value="">Todos</option>
            {REASONS.map(([value, label]) => (
              <option key={value} value={value}>
                {label}
              </option>
            ))}
          </select>
        </div>
        <div className="field">
          <label htmlFor="report-from">De</label>
          <input
            id="report-from"
            type="date"
            value={filters.from}
            onChange={(event) => filter("de", event.target.value)}
          />
        </div>
        <div className="field">
          <label htmlFor="report-to">Até</label>
          <input
            id="report-to"
            type="date"
            value={filters.to}
            onChange={(event) => filter("ate", event.target.value)}
          />
        </div>
        {filters.card_id && (
          <button type="button" className="secondary" onClick={() => filter("carta", "")}>
            Ver de todas as cartas
          </button>
        )}
      </div>
      {reports.isError && (
        <LoadError what="os reports" error={reports.error} onRetry={() => reports.refetch()} />
      )}
      {reports.isSuccess && rows.length === 0 && <p>Nenhum report com estes filtros.</p>}
      <ul className="admin-rows">
        {rows.map((report) => (
          <ReportRow
            key={report.id}
            report={report}
            onCard={(card) => filter("carta", String(card))}
          />
        ))}
      </ul>
      {reports.hasNextPage && (
        <p className="actions">
          <BusyButton
            type="button"
            className="secondary"
            busy={reports.isFetchingNextPage}
            onClick={() => reports.fetchNextPage()}
          >
            Carregar mais
          </BusyButton>
        </p>
      )}
    </main>
  );
}

function ReportRow(props: { report: BugReport; onCard: (card: number) => void }) {
  const { report } = props;
  const card = report.card;
  return (
    <li>
      <span>
        <Link to={`/admin/reports/${report.id}`}>
          <strong>Report nº {report.id}</strong>
        </Link>
        : {reasonLabel(report.reason)} ({STATES[report.state]})
      </span>
      {report.note && <span className="report-note-line">{report.note}</span>}
      <span className="hint">
        {report.user ? (
          <Link to={`/admin/jogadores/${report.user.id}`}>{report.user.nickname}</Link>
        ) : (
          "Sem login"
        )}
        , em {moment(report.created_at)}
        {report.route && `, na tela ${report.route}`}
      </span>
      {card && (
        <button type="button" className="report-link" onClick={() => props.onCard(card.id)}>
          Ver os reports de {card.name}
        </button>
      )}
    </li>
  );
}
