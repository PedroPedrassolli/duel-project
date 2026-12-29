import { useState } from "react";
import { beatenByEra, trailOf, useCharacters } from "../characters/api.ts";
import { EraTabs } from "../eras/EraTabs.tsx";
import type { EraId } from "../eras/eras.ts";
import { characterSleeve, SLEEVE_COLORS, sleeveLook, type Sleeve } from "../sleeve.ts";

type Option = { sleeve: Sleeve; label: string; locked?: boolean };

export function SleevePicker(props: { value: Sleeve; onChange: (sleeve: Sleeve) => void }) {
  const characters = useCharacters(true).data?.characters ?? [];
  const [picked, setPicked] = useState<EraId>();
  const chosen = characters.find(({ id }) => characterSleeve(id) === props.value.sleeve);
  const era = trailOf(characters, picked ?? chosen?.era);
  const colors: Option[] = SLEEVE_COLORS.map(([sleeve, label]) => ({ sleeve: { sleeve }, label }));
  const people: Option[] = characters
    .filter((character) => character.era === era)
    .map((character) => ({
      sleeve: { sleeve: characterSleeve(character.id), sleeve_image: character.signature?.image },
      label: character.name,
      locked: character.status !== "beaten",
    }));
  return (
    <div className="sleeve-picker">
      <p className="hint">É o verso que o oponente vê na sua mão e no seu deck.</p>
      <Group title="Cores" options={colors} {...props} />
      {era && (
        <>
          <EraTabs
            value={era}
            notes={beatenByEra(characters)}
            onChange={(value) => value && setPicked(value)}
          />
          <Group title="Personagens" options={people} {...props} />
        </>
      )}
    </div>
  );
}

function Group(props: {
  title: string;
  options: Option[];
  value: Sleeve;
  onChange: (sleeve: Sleeve) => void;
}) {
  const current = props.value.sleeve ?? "original";
  return (
    <fieldset>
      <legend>{props.title}</legend>
      <ul className="sleeve-options">
        {props.options.map((option) => {
          const look = sleeveLook(option.sleeve);
          return (
            <li key={option.sleeve.sleeve}>
              <label className={option.locked ? "locked" : undefined}>
                <input
                  type="radio"
                  name="sleeve"
                  checked={current === option.sleeve.sleeve}
                  disabled={option.locked}
                  onChange={() => props.onChange(option.sleeve)}
                />
                <span className={`sleeve-preview ${look.className}`} style={look.style} />
                <span>{option.label}</span>
                {option.locked && <small>Vença para liberar</small>}
              </label>
            </li>
          );
        })}
      </ul>
    </fieldset>
  );
}
