import { useState } from "react";
import { Link } from "react-router";
import { useMutation } from "@tanstack/react-query";
import { displayName } from "../catalog/cards.ts";
import { useCardLanguage } from "../catalog/language.ts";
import { Thumb } from "../catalog/Thumb.tsx";
import { formatNumber, listNames } from "../format.ts";
import { type CodeResult, redeemCode } from "./api.ts";
import { BusyButton } from "../BusyButton.tsx";

const SYMBOLS = ["↑", "↓", "←", "→", "×", "○"];

const SYMBOL_NAMES: Record<string, string> = {
  "↑": "Cima",
  "↓": "Baixo",
  "←": "Esquerda",
  "→": "Direita",
  "×": "Xis",
  "○": "Círculo",
};

export function SecretCode({ onUnlocked }: { onUnlocked: () => void }) {
  const [code, setCode] = useState("");
  const redeem = useMutation({
    mutationFn: () => redeemCode(code),
    onSuccess: () => {
      setCode("");
      onUnlocked();
    },
  });
  return (
    <div className="secret-code">
      <p className="hint">Alguns pacotes só aparecem para quem sabe o código.</p>
      <p className="code-typed" role="status" aria-label="Código digitado">
        {code || "…"}
      </p>
      <div className="code-keys" role="group" aria-label="Símbolos do código">
        {SYMBOLS.map((symbol) => (
          <button
            key={symbol}
            type="button"
            aria-label={SYMBOL_NAMES[symbol]}
            disabled={code.length >= 16}
            onClick={() => setCode(code + symbol)}
          >
            {symbol}
          </button>
        ))}
      </div>
      {code.length >= 16 && <p className="hint">O código tem no máximo 16 símbolos.</p>}
      <p className="actions">
        <BusyButton
          type="button"
          className="cta"
          busy={redeem.isPending}
          disabled={code === ""}
          onClick={() => redeem.mutate()}
        >
          Enviar o código
        </BusyButton>
        <button type="button" disabled={code === ""} onClick={() => setCode("")}>
          Apagar
        </button>
      </p>
      {redeem.data && <Unlocked result={redeem.data} />}
      {redeem.error && (
        <p role="alert" className="form-error">
          {redeem.error.message}
        </p>
      )}
    </div>
  );
}

function Unlocked({ result }: { result: CodeResult }) {
  const [language] = useCardLanguage();
  const { packs, cards, dp } = result;
  const prize = [
    dp > 0 && `${formatNumber(dp)} DP`,
    cards.length > 0 && (cards.length === 1 ? "1 carta" : `${cards.length} cartas`),
  ].filter(Boolean);
  return (
    <div role="status" className="code-result">
      {result.again && <p>Você já tinha usado esse código nesta conta.</p>}
      {prize.length > 0 && (
        <p>
          Você ganhou {prize.join(" e ")}
          {cards.length > 0 ? ":" : "."}
        </p>
      )}
      {cards.length > 0 && (
        <>
          <ul className="code-cards">
            {cards.map((card) => (
              <li key={card.id}>
                <Thumb card={card} />
                {displayName(card, language)}
              </li>
            ))}
          </ul>
          <p>
            {cards.length === 1 ? "Ela já está" : "Elas já estão"} na{" "}
            <Link to="/colecao">sua coleção</Link>.
          </p>
        </>
      )}
      {packs.length > 0 && (
        <p>
          {packs.length === 1 ? "Pacote liberado" : "Pacotes liberados"}: {listNames(packs)}.
        </p>
      )}
    </div>
  );
}
