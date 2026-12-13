import { PlainDialog } from "../PlainDialog.tsx";
import { PasswordForm } from "./PasswordForm.tsx";

export function PasswordDialog(props: { onConfirmed: () => void; onClose: () => void }) {
  return (
    <PlainDialog id="admin-password-title" title="Confirme sua senha" open onClose={props.onClose}>
      <PasswordForm onConfirmed={props.onConfirmed} />
    </PlainDialog>
  );
}
