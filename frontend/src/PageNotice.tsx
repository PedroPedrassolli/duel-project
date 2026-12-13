import type { ReactNode } from "react";

export function PageNotice({ title, children }: { title: string; children: ReactNode }) {
  return (
    <main className="page narrow">
      <h1>{title}</h1>
      {children}
    </main>
  );
}
