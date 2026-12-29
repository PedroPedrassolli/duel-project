import { useState } from "react";
import { useMutation, useQueryClient } from "@tanstack/react-query";
import type { User } from "../api.ts";
import { BusyButton } from "../BusyButton.tsx";
import { PlainDialog } from "../PlainDialog.tsx";
import { queryKeys } from "../queryKeys.ts";
import { EraTabs } from "../eras/EraTabs.tsx";
import { countByEra, FIRST_ERA } from "../eras/eras.ts";
import { AvatarBadge } from "./AvatarBadge.tsx";
import { chooseAvatar, type AvatarChoice } from "./api.ts";

export function AvatarDialog(props: {
  open: boolean;
  user: User;
  choices: AvatarChoice[];
  onClose: () => void;
}) {
  const client = useQueryClient();
  const choose = useMutation({
    mutationFn: chooseAvatar,
    onSuccess: (user) => {
      client.setQueryData(queryKeys.session, (old: object | undefined) => old && { ...old, user });
      void client.invalidateQueries({ queryKey: queryKeys.profile });
    },
  });
  const current = props.user.avatar?.key;
  const characters = props.choices.filter((choice) => choice.era);
  const start =
    characters.find((choice) => choice.key === current) ??
    characters.find((choice) => choice.unlocked);
  const [era, setEra] = useState(start?.era ?? FIRST_ERA);

  const list = (choices: AvatarChoice[], look = "avatar-choices") => (
    <ul className={look}>
      {choices.map((choice) => (
        <li key={choice.key}>
          <BusyButton
            type="button"
            aria-pressed={choice.key === current}
            busy={choose.isPending && choose.variables === choice.key}
            disabled={choose.isPending || !choice.unlocked}
            aria-describedby={choice.unlocked ? undefined : `avatar-${choice.key}-dica`}
            onClick={() => choose.mutate(choice.key)}
          >
            <AvatarBadge
              nickname={props.user.nickname}
              avatar={{ key: choice.key, image: choice.image ?? undefined }}
            />
            <span>{choice.label}</span>
          </BusyButton>
          {!choice.unlocked && (
            <span id={`avatar-${choice.key}-dica`} className="hint">
              Vença para liberar
            </span>
          )}
        </li>
      ))}
    </ul>
  );

  return (
    <PlainDialog id="avatar-title" title="Trocar avatar" open={props.open} onClose={props.onClose}>
      {list(
        props.choices.filter((choice) => !choice.era),
        "avatar-choices colors",
      )}
      <EraTabs
        value={era}
        notes={countByEra(characters, (choice) => choice.unlocked)}
        onChange={(value) => value && setEra(value)}
      />
      {list(characters.filter((choice) => choice.era === era))}
      {choose.isError && (
        <p role="alert" className="form-error">
          {choose.error.message}
        </p>
      )}
      {choose.isSuccess && <p role="status">Avatar trocado.</p>}
    </PlainDialog>
  );
}
