import { useState } from "react";
import { imageUrl } from "../catalog/cards.ts";
import type { Pile, Props } from "./boardTypes.ts";
import { CoinToss } from "./CoinToss.tsx";
import { PhaseTrack } from "./PhaseTrack.tsx";
import { PileDialog } from "./PileDialog.tsx";
import { SideArea } from "./SideArea.tsx";
import { terrainImage } from "./terrain.ts";

export function Board(props: Props) {
  const { view } = props;
  const [mine, theirs] = view.you === 0 ? view.sides : [view.sides[1], view.sides[0]];
  const [pile, setPile] = useState<Pile | null>(null);
  const track = props.track ?? true;
  const terrain = terrainImage([mine, theirs], props.cards);
  return (
    <div className={track ? "board" : "board no-track"}>
      {terrain !== undefined && (
        <div className="board-terrain" aria-hidden="true">
          <img
            key={terrain}
            src={imageUrl(terrain, "g")}
            alt=""
            decoding="async"
            fetchPriority="low"
          />
        </div>
      )}
      <SideArea {...props} side={theirs} opponent onPile={setPile} />
      {track && <PhaseTrack {...props} />}
      <SideArea {...props} side={mine} onPile={setPile} />
      <CoinToss event={props.coinToss} names={props.names} />
      <PileDialog {...props} pile={pile} onClose={() => setPile(null)} />
    </div>
  );
}
