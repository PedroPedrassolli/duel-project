import type { ReactNode } from "react";
import { CardImage } from "../catalog/CardImage.tsx";
import { formatNumber } from "../format.ts";
import { missionArt } from "./art.ts";

type Props = {
  id: string;
  name: string;
  detail: ReactNode;
  progress: number;
  target: number;
  done: boolean;
  doneText: string;
  prize?: string;
};

export function MissionRow(props: Props) {
  return (
    <li className={props.done ? "mission-row done" : "mission-row"}>
      <span className="mission-art card-art" aria-hidden="true">
        <CardImage
          card={{ image: missionArt(props.id) }}
          size="p"
          width={112}
          height={163}
          lazy
          ifMissing="nothing"
        />
      </span>
      <div className="mission-main">
        <h3>{props.name}</h3>
        <p className="mission-detail">{props.detail}</p>
        <p className="mission-progress">
          <progress
            value={props.done ? props.target : props.progress}
            max={props.target}
            aria-hidden="true"
          />
          <span>
            {props.done
              ? props.doneText
              : `${formatNumber(props.progress)} de ${formatNumber(props.target)}`}
          </span>
        </p>
      </div>
      {props.prize && (
        <p className="mission-prize">
          {props.done && <span aria-hidden="true">✓ </span>}
          {props.prize}
        </p>
      )}
    </li>
  );
}
