import { Link } from "react-router";
import type { AdminAction } from "./api.ts";
import { moment } from "../dates.ts";
import { KINDS, change } from "./format.ts";

export function ActionRows({ actions }: { actions: AdminAction[] }) {
  return (
    <ul className="admin-rows">
      {actions.map((action) => (
        <li key={action.id}>
          <span>
            <strong>{KINDS[action.kind]}</strong>
            {change(action) && `: ${change(action)}`}
            {action.user && (
              <>
                {" "}
                em <Link to={`/admin/jogadores/${action.user_id}`}>{action.user}</Link>
              </>
            )}
            {action.bug_report_id && (
              <>
                {" "}
                no{" "}
                <Link to={`/admin/reports/${action.bug_report_id}`}>
                  report nº {action.bug_report_id}
                </Link>
              </>
            )}
          </span>
          <span>Motivo: {action.reason}</span>
          <span className="hint">
            {action.admin ? `Por ${action.admin}` : "Pelo workflow do banco"}, em{" "}
            {moment(action.created_at)}
          </span>
        </li>
      ))}
    </ul>
  );
}
