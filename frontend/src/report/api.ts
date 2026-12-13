import { request } from "../api.ts";
import type { currentContext } from "./collect.ts";
import type { Reason } from "./reasons.ts";

export type BugReportForm = {
  reason: Reason | "";
  note: string;
  card_id?: number;
  context: ReturnType<typeof currentContext>;
};

export const sendBugReport = (report: BugReportForm) =>
  request<{ data: { id: number } }>("POST", "/api/bug_reports", report);
