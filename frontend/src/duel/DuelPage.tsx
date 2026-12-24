import { Link, useParams } from "react-router";
import { ApiError } from "../api.ts";
import { useSession } from "../account/api.ts";
import { LoadError } from "../LoadError.tsx";
import { PageNotice } from "../PageNotice.tsx";
import { SignInFirst } from "../SignInFirst.tsx";
import { DuelTable } from "./DuelTable.tsx";
import { useChainSettings, useDuelActions, useDuelMatch } from "./useDuel.ts";

export function DuelPage() {
  const id = useParams().id ?? "";
  const session = useSession();
  const user = session.data?.user;
  const { match, addEmote } = useDuelMatch(id, user?.id);
  const chainSettings = useChainSettings(id, match.data);
  const { say, giveUp, answer, send } = useDuelActions(id, match, addEmote);

  if (session.isSuccess && !user) {
    return <SignInFirst title="Duelo" reason="para jogar" />;
  }
  const lost = match.error instanceof ApiError && match.error.status === 404;
  if (match.error && (lost || !match.data)) {
    return (
      <PageNotice title="Duelo">
        {lost ? (
          <>
            <p role="alert">Não achamos este duelo.</p>
            <p>
              <Link to="/salas">Ver as salas</Link>
            </p>
          </>
        ) : (
          <LoadError what="a mesa" query={match} />
        )}
      </PageNotice>
    );
  }
  if (!match.data) {
    return (
      <PageNotice title="Duelo">
        <p role="status">Carregando a mesa…</p>
      </PageNotice>
    );
  }
  return (
    <DuelTable
      match={match.data}
      pending={answer.isPending}
      error={answer.error?.message}
      offline={Boolean(match.error)}
      onAnswer={send}
      onRefresh={() => void match.refetch()}
      chainSettings={chainSettings}
      say={{
        pending: say.isPending,
        error: say.error?.message,
        send: (emote) => say.mutate(emote),
      }}
      surrendering={giveUp.isPending}
      onSurrender={() => giveUp.mutate()}
    />
  );
}
