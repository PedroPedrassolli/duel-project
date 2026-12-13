import { NavLink } from "react-router";
import { useNewReportCount } from "./api.ts";

export function AdminNav() {
  const fresh = useNewReportCount().data;
  return (
    <nav className="admin-nav" aria-label="Admin">
      <NavLink to="/admin" end>
        Jogadores
      </NavLink>
      <NavLink to="/admin/reports">
        Reports{fresh ? ` (${fresh} ${fresh === 1 ? "novo" : "novos"})` : ""}
      </NavLink>
      <NavLink to="/admin/jogo">Jogo</NavLink>
      <NavLink to="/admin/historico">Histórico</NavLink>
      <NavLink to="/admin/desempenho">Desempenho</NavLink>
    </nav>
  );
}
