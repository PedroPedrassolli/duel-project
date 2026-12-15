import { useState } from "react";
import { useMutation } from "@tanstack/react-query";
import { ApiError } from "../api.ts";
import { TextField } from "../account/TextField.tsx";
import { PlainDialog } from "../PlainDialog.tsx";
import { PasswordForm } from "./PasswordForm.tsx";
import { BusyButton } from "../BusyButton.tsx";

export type ActionField = {
  name: string;
  label: string;
  type?: string;
  hint?: string;
  optional?: boolean;
};

const needsPassword = (error: unknown) => error instanceof ApiError && error.status === 428;

export function ActionDialog<T>(props: {
  title: string;
  submit: string;
  danger?: boolean;
  fields: ActionField[];
  run: (values: Record<string, string>) => Promise<T>;
  onDone: (result: T) => void;
  onClose: () => void;
}) {
  const [values, setValues] = useState<Record<string, string>>({});
  const [asking, setAsking] = useState(false);
  const action = useMutation({
    mutationFn: () => props.run(values),
    onSuccess: (result) => {
      props.onDone(result);
      props.onClose();
    },
    onError: (error) => setAsking(needsPassword(error)),
  });
  const error = needsPassword(action.error) ? null : action.error;

  return (
    <PlainDialog id="admin-dialog-title" title={props.title} open onClose={props.onClose}>
      {asking ? (
        <PasswordForm
          onConfirmed={() => {
            setAsking(false);
            action.mutate();
          }}
        />
      ) : (
        <form
          className="form"
          onSubmit={(event) => {
            event.preventDefault();
            action.mutate();
          }}
        >
          {props.fields.map((field) => (
            <TextField
              key={field.name}
              label={field.label}
              type={field.type}
              hint={field.hint}
              required={!field.optional}
              value={values[field.name] ?? ""}
              onChange={(value) => setValues({ ...values, [field.name]: value })}
            />
          ))}
          {error && (
            <p role="alert" className="form-error">
              {error.message}
            </p>
          )}
          <BusyButton
            type="submit"
            className={props.danger ? "danger" : "cta"}
            busy={action.isPending}
          >
            {props.submit}
          </BusyButton>
        </form>
      )}
    </PlainDialog>
  );
}
