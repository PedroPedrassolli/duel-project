import { formatNumber } from "../format.ts";
import type { Challenge } from "./api.ts";

export function ChallengeList({ challenges }: { challenges: Challenge[] }) {
  return (
    <ol className="challenges">
      {challenges.map((challenge) => (
        <li
          key={challenge.number}
          value={challenge.number}
          className={challenge.done ? "done" : undefined}
        >
          <div className="challenge-row">
            <span>{challenge.label}</span>
            <span className="challenge-state">
              {challenge.done ? (
                <>
                  <span aria-hidden="true">✓ </span>Concluído
                </>
              ) : (
                `+${formatNumber(challenge.dp)} DP`
              )}
            </span>
          </div>
        </li>
      ))}
    </ol>
  );
}
