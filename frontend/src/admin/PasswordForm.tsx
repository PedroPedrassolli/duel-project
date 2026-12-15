import { useState } from "react";
import { useMutation } from "@tanstack/react-query";
import { TextField } from "../account/TextField.tsx";
import { confirmPassword } from "./api.ts";
import { BusyButton } from "../BusyButton.tsx";

export function PasswordForm(props: { onConfirmed: () => void }) {
  const [password, setPassword] = useState("");
  const confirm = useMutation({
    mutationFn: () => confirmPassword(password),
    onSuccess: props.onConfirmed,
  });
  return (
    <form
      className="form"
      onSubmit={(event) => {
        event.preventDefault();
        confirm.mutate();
      }}
    >
      <p>Faz mais de 15 minutos que você digitou a senha. Confirme para continuar.</p>
      <TextField
        label="Sua senha"
        type="password"
        autoComplete="current-password"
        value={password}
        onChange={setPassword}
      />
      {confirm.error && (
        <p role="alert" className="form-error">
          {confirm.error.message}
        </p>
      )}
      <BusyButton type="submit" className="cta" busy={confirm.isPending} disabled={password === ""}>
        Confirmar a senha
      </BusyButton>
    </form>
  );
}
