import { useState } from "react";
import { useSearchParams, Link } from "react-router";
import { LoadError } from "../LoadError.tsx";
import { useAdminUsers } from "./api.ts";
import { AdminOnly } from "./AdminOnly.tsx";
import { AdminNav } from "./AdminNav.tsx";
import { UserChips } from "./UserChips.tsx";

export function AdminUsersPage() {
  return (
    <AdminOnly title="Admin">
      <UserSearch />
    </AdminOnly>
  );
}

function UserSearch() {
  const [params, setParams] = useSearchParams();
  const query = params.get("q") ?? "";
  const [text, setText] = useState(query);
  const users = useAdminUsers(query);

  return (
    <main className="page admin-page">
      <h1>Admin</h1>
      <AdminNav />
      <form
        role="search"
        className="admin-search"
        onSubmit={(event) => {
          event.preventDefault();
          setParams(text.trim() ? { q: text.trim() } : {});
        }}
      >
        <label htmlFor="admin-q">Buscar por apelido ou e-mail</label>
        <input
          id="admin-q"
          type="search"
          enterKeyHint="search"
          autoCapitalize="none"
          spellCheck={false}
          autoComplete="off"
          value={text}
          onChange={(event) => setText(event.target.value)}
        />
        <button type="submit">Buscar</button>
      </form>
      {users.isError && (
        <LoadError what="os jogadores" error={users.error} onRetry={() => void users.refetch()} />
      )}
      {users.data?.length === 0 && <p>Nenhum jogador encontrado.</p>}
      <ul className="admin-list">
        {users.data?.map((user) => (
          <li key={user.id}>
            <h2>
              <Link to={`/admin/jogadores/${user.id}`}>{user.nickname}</Link>
            </h2>
            <p className="hint">{user.email}</p>
            <UserChips user={user} />
          </li>
        ))}
      </ul>
    </main>
  );
}
