import { useState, type FormEvent } from "react";
import { useMutation } from "@tanstack/react-query";
import { TextField } from "./TextField.tsx";
import { SpamHint } from "./SpamHint.tsx";
import { errorMessage } from "./errorMessage.ts";
import { askPasswordReset } from "./api.ts";
import { BusyButton } from "../BusyButton.tsx";

export function ForgotPasswordPage() {
  const [email, setEmail] = useState("");
  const ask = useMutation({ mutationFn: () => askPasswordReset(email) });

  function submit(event: FormEvent) {
    event.preventDefault();
    ask.mutate();
  }

  return (
    <main className="page narrow">
      <h1>Esqueci a senha</h1>
      {ask.isSuccess ? (
        <p role="status">
          Se <strong>{email}</strong> tiver conta, mandamos um link para criar uma senha nova. Ele
          vale por 1 hora. <SpamHint />
        </p>
      ) : (
        <form className="form" onSubmit={submit} noValidate>
          <TextField
            label="E-mail"
            type="email"
            autoComplete="email"
            value={email}
            onChange={setEmail}
          />
          {ask.error && (
            <p role="alert" className="form-error">
              {errorMessage(ask.error)}
            </p>
          )}
          <BusyButton type="submit" className="cta" busy={ask.isPending}>
            Mandar o link
          </BusyButton>
        </form>
      )}
    </main>
  );
}
