import type { ReactNode } from "react";
import { Link } from "react-router";
import { PlainDialog } from "../PlainDialog.tsx";
import { ReportLink } from "../report/ReportLink.tsx";
import type { MatchState } from "./api.ts";
import type { PhaseCommand } from "./commands.ts";
import { EmoteList } from "./EmoteList.tsx";
import { SurrenderButton } from "./SurrenderButton.tsx";
import { clock } from "./time.ts";
import { useNow } from "./useDeadline.ts";

type Props = {
  open: boolean;
  onClose: () => void;
  state: MatchState;
  more: PhaseCommand[];
  commands: boolean;
  pending: boolean;
  onAnswer: (response: Record<string, unknown>) => void;
  onAllCommands: () => void;
  emotes?: { pending: boolean; onSend: (emote: string) => void };
  surrender?: { surrendering: boolean; onSurrender: () => void };
  children: ReactNode;
};

export function DuelMenu(props: Props) {
  const { surrender, emotes } = props;
  const close = (after: () => void) => () => {
    props.onClose();
    after();
  };
  return (
    <PlainDialog id="more-title" title="Duelo" open={props.open} onClose={props.onClose}>
      <div className="duel-more">
        {(props.more.length > 0 || props.commands) && (
          <div className="duel-more-actions">
            {props.more.map((item) => (
              <button
                key={item.command}
                type="button"
                className="secondary"
                disabled={props.pending}
                onClick={close(() => props.onAnswer({ command: item.command }))}
              >
                {item.label}
              </button>
            ))}
            {props.commands && (
              <button type="button" className="secondary" onClick={close(props.onAllCommands)}>
                Todas as ações
              </button>
            )}
          </div>
        )}
        {props.state.ends_at && props.state.status === "dueling" && (
          <DuelClock ends={props.state.ends_at} />
        )}
        {props.children}
        {emotes && (
          <section className="duel-more-emotes" aria-labelledby="more-emotes-title">
            <h2 id="more-emotes-title">Frases</h2>
            <EmoteList
              pending={emotes.pending}
              onSend={(emote) => {
                props.onClose();
                emotes.onSend(emote);
              }}
            />
          </section>
        )}
        <div className="duel-more-footer">
          <ReportLink label="Reportar problema" />
          <Link to="/" className="cta secondary">
            Sair da mesa
          </Link>
          {surrender && (
            <SurrenderButton
              surrendering={surrender.surrendering}
              onSurrender={close(surrender.onSurrender)}
            />
          )}
        </div>
      </div>
    </PlainDialog>
  );
}

function DuelClock(props: { ends: string }) {
  const now = useNow();
  return (
    <p className="duel-more-clock">
      Tempo do duelo: <span role="timer">{clock(Date.parse(props.ends) - now)}</span>
    </p>
  );
}
