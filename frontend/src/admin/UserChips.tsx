import type { AdminUser } from "./api.ts";
import { day } from "../dates.ts";
import { banText } from "./format.ts";

export function UserChips({ user }: { user: AdminUser }) {
  return (
    <ul className="room-chips" aria-label="Situação">
      {user.banned && <li className="admin-banned">{banText(user.banned.until)}</li>}
      {user.role === "admin" && <li>Admin</li>}
      <li>Nível {user.level}</li>
      <li>{user.dp.toLocaleString("pt-BR")} DP</li>
      <li>{user.email_verified ? "E-mail confirmado" : "E-mail não confirmado"}</li>
      <li>Cadastro em {day(user.created_at)}</li>
      <li>{user.last_login_at ? `Último login em ${day(user.last_login_at)}` : "Nunca entrou"}</li>
    </ul>
  );
}
