import type { ReactNode } from "react";
import type { Prompt } from "./api.ts";
import { BitsChoice } from "./BitsChoice.tsx";
import { CardNameChoice } from "./CardNameChoice.tsx";
import { CounterChoice } from "./CounterChoice.tsx";
import { HandChoice } from "./HandChoice.tsx";
import { NumberChoice } from "./NumberChoice.tsx";
import { ZoneChoice } from "./ZoneChoice.tsx";
import { CardChoice } from "./CardChoice.tsx";
import { SortChoice } from "./SortChoice.tsx";
import { UnselectChoice } from "./UnselectChoice.tsx";
import { chainWords } from "./chainWords.ts";
import { commands, phaseCommands } from "./commands.ts";
import { hintText, systemText } from "./hints.ts";
import { cardLabel, cardName, list, type PromptCard, type PromptProps } from "./promptParts.ts";
import { Choice } from "./Choice.tsx";
import { placeLabel } from "./zones.ts";

type Props = PromptProps;

const COIN_CALL = 552;

const POSITIONS: [number, string][] = [
  [0x1, "Ataque, com a face para cima"],
  [0x2, "Ataque, com a face para baixo"],
  [0x4, "Defesa, com a face para cima"],
  [0x8, "Defesa, com a face para baixo"],
];

export function PromptBody(props: Props) {
  return (
    <fieldset disabled={props.pending}>
      <legend className="visually-hidden">Escolha</legend>
      {body(props)}
    </fieldset>
  );
}

export function promptTitle(prompt: Prompt, props: Omit<Props, "prompt">) {
  switch (prompt.type) {
    case "select_idlecmd":
      return "Fase principal: o que fazer?";
    case "select_battlecmd":
      return "Batalha: o que fazer?";
    case "select_chain":
      return chainWords(Boolean(prompt.forced), Boolean(props.chained)).title;
    case "select_effectyn": {
      const card = prompt as unknown as PromptCard;
      return (
        (prompt.text as string) ??
        systemText(prompt.description, cardName(card, props), placeLabel(card, props.you)) ??
        `Ativar o efeito de ${cardLabel(card, props)}?`
      );
    }
    case "select_yesno":
      return (prompt.text as string) ?? systemText(prompt.description) ?? "Confirmar?";
    case "select_option":
      return Number(prompt.hint) === COIN_CALL ? hintText(prompt) : "Escolha uma opção";
    case "select_position":
      return hintText(prompt) ?? "Em que posição?";
    case "select_card":
    case "select_tribute":
    case "select_sum":
    case "select_unselect_card":
      return hintText(prompt) ?? "Escolha as cartas";
    case "sort_card":
      return hintText(prompt) ?? "Ordene as cartas";
    case "sort_chain":
      return "Ordem dos efeitos na corrente";
    case "select_place":
    case "select_disfield":
      return hintText(prompt) ?? "Escolha a zona";
    case "select_counter":
      return `Tire ${Number(prompt.count)} marcadores`;
    case "announce_race":
      return hintText(prompt) ?? "Declare um Tipo";
    case "announce_attrib":
      return hintText(prompt) ?? "Declare um Atributo";
    case "announce_card":
      return hintText(prompt) ?? "Declare o nome de uma carta";
    case "announce_number":
      return hintText(prompt) ?? "Declare um número";
    case "rock_paper_scissors":
      return "Pedra, papel e tesoura";
    default:
      return hintText(prompt) ?? "Sua vez";
  }
}

function body(props: Props): ReactNode {
  const { prompt, onAnswer } = props;
  switch (prompt.type) {
    case "select_idlecmd":
    case "select_battlecmd":
      return <CommandList {...props} />;
    case "select_chain": {
      const words = chainWords(Boolean(prompt.forced), Boolean(props.chained));
      return (
        <>
          {props.reason && <p className="prompt-reason">{props.reason}</p>}
          <p className="actions">
            {list(prompt, "chains").map((card, index) => (
              <Choice
                key={index}
                label={`${words.verb} ${cardLabel(card, props)}`}
                detail={card.text}
                onClick={() => onAnswer({ index })}
              />
            ))}
            {words.skip && <Choice label={words.skip} onClick={() => onAnswer({ index: -1 })} />}
          </p>
        </>
      );
    }
    case "select_effectyn":
      return (
        <>
          {props.reason && <p className="prompt-reason">{props.reason}</p>}
          <p className="actions">
            <Choice label="Sim, usar" onClick={() => onAnswer({ yes: true })} />
            <Choice label="Não usar" onClick={() => onAnswer({ yes: false })} />
          </p>
        </>
      );
    case "select_yesno":
      return (
        <p className="actions">
          <Choice label="Sim" onClick={() => onAnswer({ yes: true })} />
          <Choice label="Não" onClick={() => onAnswer({ yes: false })} />
        </p>
      );
    case "select_option": {
      const texts = (prompt.options_text as (string | null)[] | undefined) ?? [];
      return (
        <p className="actions">
          {((prompt.options as number[] | undefined) ?? []).map((option, index) => (
            <Choice
              key={index}
              label={texts[index] ?? systemText(option) ?? `Opção ${index + 1}`}
              onClick={() => onAnswer({ index })}
            />
          ))}
        </p>
      );
    }
    case "select_position":
      return (
        <p className="actions">
          {POSITIONS.filter(([bit]) => (Number(prompt.positions) & bit) !== 0).map(
            ([position, label]) => (
              <Choice key={position} label={label} onClick={() => onAnswer({ position })} />
            ),
          )}
        </p>
      );
    case "select_card":
    case "select_tribute":
    case "select_sum":
      return <CardChoice {...props} />;
    case "select_unselect_card":
      return <UnselectChoice {...props} />;
    case "sort_card":
    case "sort_chain":
      return <SortChoice {...props} />;
    case "select_place":
    case "select_disfield":
      return <ZoneChoice {...props} />;
    case "select_counter":
      return <CounterChoice {...props} />;
    case "announce_race":
    case "announce_attrib":
      return <BitsChoice {...props} />;
    case "announce_card":
      return <CardNameChoice {...props} />;
    case "announce_number":
      return <NumberChoice {...props} />;
    case "rock_paper_scissors":
      return <HandChoice {...props} />;
    default:
      return <p>Esta pergunta ainda não tem tela.</p>;
  }
}

function CommandList(props: Props) {
  return (
    <>
      <p className="actions command-list">
        {commands(props.prompt).map((item) => (
          <Choice
            key={`${item.command}-${item.index}`}
            label={`${item.prefix} ${cardLabel(item.card, props)}`}
            detail={item.card.text}
            onClick={() => props.onAnswer({ command: item.command, index: item.index })}
          />
        ))}
      </p>
      <p className="actions">
        {phaseCommands(props.prompt).map((item) => (
          <Choice
            key={item.command}
            label={item.label}
            onClick={() => props.onAnswer({ command: item.command })}
          />
        ))}
      </p>
    </>
  );
}
