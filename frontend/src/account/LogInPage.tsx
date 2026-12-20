import { useState, type FormEvent } from "react";
import { Link, useLocation, useNavigate } from "react-router";
import { ApiError } from "../api.ts";
import { useLogIn } from "./api.ts";
import { TextField } from "./TextField.tsx";
import { returnPath } from "./returnPath.ts";
import { BusyButton } from "../BusyButton.tsx";
import { AuthCall } from "./AuthCall.tsx";
import "./auth.css";

export function LogInPage() {
  const logIn = useLogIn();
  const navigate = useNavigate();
  const location = useLocation();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");

  function submit(event: FormEvent) {
    event.preventDefault();
    logIn.mutate(
      { email, password },
      { onSuccess: () => navigate(returnPath(location.state), { replace: true }) },
    );
  }

  return (
    <main className="page sign-in-page">
      <AuthCall />
      <section className="sign-in-panel" aria-labelledby="sign-in-title">
        <h1 id="sign-in-title">Entrar</h1>
        <form className="form" onSubmit={submit} noValidate>
          <TextField
            label="E-mail"
            type="email"
            autoComplete="email"
            value={email}
            onChange={setEmail}
          />
          <TextField
            label="Senha"
            type="password"
            autoComplete="current-password"
            value={password}
            onChange={setPassword}
          />
          <p className="sign-in-forgot">
            <Link to="/esqueci-a-senha">Esqueci a senha</Link>
          </p>
          {logIn.error && (
            <p role="alert" className="form-error">
              {logIn.error instanceof ApiError
                ? logIn.error.message
                : "Sem conexão. Tente de novo."}
            </p>
          )}
          <BusyButton type="submit" className="cta" busy={logIn.isPending}>
            {logIn.isPending ? "Entrando…" : "Entrar"}
          </BusyButton>
        </form>
        <p className="sign-in-new">
          Ainda não tem conta? <Link to="/cadastro">Criar conta</Link>
        </p>
      </section>
    </main>
  );
}
