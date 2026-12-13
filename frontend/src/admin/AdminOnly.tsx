import type { ReactNode } from "react";
import { useSession } from "../account/api.ts";
import { SignInFirst } from "../SignInFirst.tsx";
import { PageNotice } from "../PageNotice.tsx";

export function AdminOnly(props: { title: string; children: ReactNode }) {
  const session = useSession();
  const user = session.data?.user;
  if (session.isSuccess && !user)
    return <SignInFirst title={props.title} reason="para usar o admin" />;
  if (!user) {
    return (
      <PageNotice title={props.title}>
        <p role="status">Carregando…</p>
      </PageNotice>
    );
  }
  if (user.role !== "admin") {
    return (
      <PageNotice title={props.title}>
        <p role="alert">Esta área é só para quem é admin.</p>
      </PageNotice>
    );
  }
  return props.children;
}
