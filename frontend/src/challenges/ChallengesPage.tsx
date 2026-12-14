import { useState } from "react";
import { useSession } from "../account/api.ts";
import { formatNumber } from "../format.ts";
import { LoadError } from "../LoadError.tsx";
import { SignInFirst } from "../SignInFirst.tsx";
import { useChallenges, useDailyMissions, useMissions } from "./api.ts";

export function ChallengesPage() {
  const session = useSession();
  const user = session.data?.user;
  const [onlyMissing, setOnlyMissing] = useState(false);
  const challenges = useChallenges(Boolean(user));
  const missions = useMissions(Boolean(user));
  const daily = useDailyMissions(Boolean(user));
  const loading = daily.isPending || missions.isPending || challenges.isPending;

  if (session.isSuccess && !user) {
    return (
      <SignInFirst
        title="Missões e desafios"
        reason="para ver as suas missões e os seus desafios"
      />
    );
  }
  const data = challenges.data;
  const list = data?.challenges.filter((challenge) => !onlyMissing || !challenge.done) ?? [];

  return (
    <main className="page challenges-page">
      <h1>Missões e desafios</h1>
      {daily.isError && (
        <LoadError
          what="as missões de hoje"
          error={daily.error}
          onRetry={() => void daily.refetch()}
        />
      )}
      {missions.isError && (
        <LoadError
          what="as missões"
          error={missions.error}
          onRetry={() => void missions.refetch()}
        />
      )}
      {challenges.isError && (
        <LoadError
          what="os desafios"
          error={challenges.error}
          onRetry={() => void challenges.refetch()}
        />
      )}
      {user && loading && <p role="status">Carregando as missões e os desafios…</p>}
      {!loading && daily.data && (
        <section aria-labelledby="daily-title">
          <h2 id="daily-title">Missões de hoje</h2>
          <ul className="missions daily-missions">
            {daily.data.list.map((mission) => (
              <li key={mission.id} className={mission.done ? "done" : undefined}>
                <p className="daily-head">
                  <span className={`difficulty difficulty-${mission.difficulty}`}>
                    {mission.difficulty_label}
                  </span>
                  <span className="daily-dp">+{formatNumber(mission.dp)} DP</span>
                </p>
                <h3>{mission.name}</h3>
                <p className="mission-progress">
                  <progress
                    value={mission.done ? mission.target : mission.progress}
                    max={mission.target}
                    aria-hidden="true"
                  />
                  <span>
                    {mission.done
                      ? "Concluída"
                      : `${formatNumber(mission.progress)} de ${formatNumber(mission.target)}`}
                  </span>
                </p>
              </li>
            ))}
          </ul>
          <p className="hint">{daily.data.hint}</p>
        </section>
      )}
      {!loading && missions.data && (
        <section aria-labelledby="missions-title">
          <h2 id="missions-title">Missões</h2>
          <ul className="missions">
            {missions.data.list.map((mission) => (
              <li key={mission.id} className={mission.done ? "done" : undefined}>
                <h3>{mission.name}</h3>
                <p>
                  {mission.goal}. {mission.reward}.
                </p>
                <p className="mission-progress">
                  <progress
                    value={mission.done ? mission.target : mission.progress}
                    max={mission.target}
                    aria-hidden="true"
                  />
                  <span>
                    {mission.done
                      ? mission.repeats
                        ? "Concluída nesta semana; volta na segunda-feira"
                        : "Concluída"
                      : `${mission.progress} de ${mission.target}`}
                  </span>
                </p>
              </li>
            ))}
          </ul>
          <p className="hint">{missions.data.hint}</p>
        </section>
      )}
      {!loading && data && (
        <section aria-labelledby="progress-title" className="challenges-panel">
          <div className="challenges-head">
            <h2 id="progress-title">
              Você concluiu {data.done} de {data.total} desafios
            </h2>
            <p className="choice">
              <input
                id="only-missing"
                type="checkbox"
                checked={onlyMissing}
                onChange={(event) => setOnlyMissing(event.target.checked)}
              />
              <label htmlFor="only-missing">Só os que faltam</label>
            </p>
          </div>
          <progress value={data.done} max={data.total} aria-labelledby="progress-title" />
          <p className="hint">
            Cada desafio concluído paga 2 DP no fim de todo duelo. Os de vencer só contam quando o
            duelo vai até o fim: desistência e tempo esgotado não valem.
          </p>
          <ol className="challenges">
            {list.map((challenge) => (
              <li
                key={challenge.number}
                value={challenge.number}
                className={challenge.done ? "done" : undefined}
              >
                <div className="challenge-row">
                  <span>{challenge.label}</span>
                  <span className="challenge-state">
                    {challenge.done ? "Concluído" : challenge.possible ? "" : "Em breve"}
                  </span>
                </div>
              </li>
            ))}
          </ol>
        </section>
      )}
    </main>
  );
}
