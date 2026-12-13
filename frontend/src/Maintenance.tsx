import { Link } from "react-router";
import { PageNotice } from "./PageNotice.tsx";

export function MaintenanceNotice(props: { title: string; message: string }) {
  return (
    <PageNotice title={props.title}>
      <p role="status">Em manutenção.</p>
      <p>{props.message}</p>
      <p>
        <Link to="/">Voltar para o início</Link>
      </p>
    </PageNotice>
  );
}
