import { useState } from "react";
import { useModal } from "../useModal.ts";
import type { Prompt, ChainLink } from "./api.ts";
import { ChainStack } from "./ChainStack.tsx";
import { promptTitle, PromptBody } from "./PromptPanel.tsx";
import type { DialogBase } from "./dialogBase.ts";
import { CardText } from "./CardText.tsx";

const SINGLE_CARD_PROMPTS = new Set(["select_effectyn", "select_position"]);

function singleCardCode(prompt: Prompt) {
  const code = Number(prompt.code);
  return SINGLE_CARD_PROMPTS.has(prompt.type) && code > 0 ? code : null;
}

function ErrorLine({ error }: { error?: string }) {
  if (!error) return null;
  return (
    <p role="alert" className="form-error">
      {error}
    </p>
  );
}

export function PromptDialog(
  props: DialogBase & {
    prompt: Prompt;
    chain: ChainLink[];
    names: string[];
    minimized: boolean;
    onMinimize: () => void;
  },
) {
  const dialog = useModal(!props.minimized);
  const title = promptTitle(props.prompt, props);
  const [preview, setPreview] = useState(() => singleCardCode(props.prompt));
  return (
    <dialog
      ref={dialog}
      className="duel-dialog prompt-dialog"
      aria-labelledby="prompt-title"
      onClose={props.onMinimize}
    >
      <header className="duel-dialog-header">
        <h2 id="prompt-title">{title}</h2>
        <button type="button" className="secondary" onClick={() => dialog.current?.close()}>
          Ver a mesa
        </button>
      </header>
      {props.chain.length > 0 && (
        <ChainStack
          chain={props.chain}
          you={props.you}
          names={props.names}
          cards={props.cards}
          language={props.language}
        />
      )}
      <PromptBody {...props} onCard={setPreview} />
      <ErrorLine error={props.error} />
      <CardText code={preview} cards={props.cards} language={props.language} />
    </dialog>
  );
}
