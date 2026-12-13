import { type ReportRequest, openReport } from "./store.ts";

export function ReportLink(props: { label: string; report?: ReportRequest }) {
  return (
    <button type="button" className="report-link" onClick={() => openReport(props.report)}>
      {props.label}
    </button>
  );
}
