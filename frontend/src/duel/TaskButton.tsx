import type { TableTask } from "./tableTask.ts";

export function TaskButton({ task, pending }: { task: TableTask; pending: boolean }) {
  return (
    <button
      type="button"
      className="cta"
      disabled={pending || task.main.disabled}
      onClick={task.main.run}
    >
      {task.main.label}
    </button>
  );
}
