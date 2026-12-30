import { CHAIN_MODES, type ChainMode } from "./chainSetting.ts";
import { LessMotionNote } from "./LessMotionNote.tsx";
import { MOTIONS, type Motion } from "./motionSetting.ts";

export function DuelSettings(props: {
  motion: Motion;
  onMotion: (value: Motion) => void;
  chainMode: ChainMode;
  onChainMode: (value: ChainMode) => void;
  selfChain: boolean;
  onSelfChain: (value: boolean) => void;
  chooseOrder: boolean;
  onChooseOrder: (value: boolean) => void;
  shortcuts?: { on: boolean; onChange: (value: boolean) => void };
}) {
  return (
    <div className="duel-settings">
      <label htmlFor="duel-motion">Animações</label>
      <select
        id="duel-motion"
        value={props.motion}
        onChange={(event) => props.onMotion(event.target.value as Motion)}
      >
        {MOTIONS.map(([value, label]) => (
          <option key={value} value={value}>
            {label}
          </option>
        ))}
      </select>
      <LessMotionNote motion={props.motion} />
      <label htmlFor="duel-chain">Perguntar na corrente</label>
      <select
        id="duel-chain"
        value={props.chainMode}
        onChange={(event) => props.onChainMode(event.target.value as ChainMode)}
      >
        {CHAIN_MODES.map(([value, label]) => (
          <option key={value} value={value}>
            {label}
          </option>
        ))}
      </select>
      <label htmlFor="duel-self-chain">Encadear nos meus efeitos</label>
      <select
        id="duel-self-chain"
        value={props.selfChain ? "ask" : "skip"}
        onChange={(event) => props.onSelfChain(event.target.value === "ask")}
      >
        <option value="skip">Não perguntar</option>
        <option value="ask">Perguntar</option>
      </select>
      <label htmlFor="duel-order">Ordem dos efeitos simultâneos</label>
      <select
        id="duel-order"
        value={props.chooseOrder ? "choose" : "auto"}
        onChange={(event) => props.onChooseOrder(event.target.value === "choose")}
      >
        <option value="auto">Automática</option>
        <option value="choose">Eu escolho</option>
      </select>
      {props.shortcuts && (
        <>
          <label htmlFor="duel-shortcuts">Atalhos do teclado</label>
          <select
            id="duel-shortcuts"
            value={props.shortcuts.on ? "on" : "off"}
            aria-describedby="duel-shortcuts-hint"
            onChange={(event) => props.shortcuts?.onChange(event.target.value === "on")}
          >
            <option value="on">Ligados</option>
            <option value="off">Desligados</option>
          </select>
          <p id="duel-shortcuts-hint" className="hint">
            Espaço faz a ação principal da vez, e Esc fecha a carta aberta.
          </p>
        </>
      )}
    </div>
  );
}
