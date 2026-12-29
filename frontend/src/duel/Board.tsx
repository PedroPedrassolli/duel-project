import { useState } from "react";
import { imageUrl } from "../catalog/cards.ts";
import { ExtraZones } from "./ExtraZones.tsx";
import { LinkLines } from "./LinkLines.tsx";
import type { Props } from "./boardTypes.ts";
import { PhaseSlot } from "./PhaseSlot.tsx";
import { PhaseTrack } from "./PhaseTrack.tsx";
import { PileDialog } from "./PileDialog.tsx";
import { SideArea } from "./SideArea.tsx";
import { terrainImage } from "./terrain.ts";

export function Board(props: Props) {
  const { view } = props;
  const [mine, theirs] = view.you === 0 ? view.sides : [view.sides[1], view.sides[0]];
  const [pile, setPile] = useState<string | null>(null);
  const track = props.track ?? true;
  const terrain = terrainImage([mine, theirs], props.cards);
  return (
    <div
      className={["board", track ? "" : "no-track", view.links ? "with-links" : "", props.offline ? "offline" : ""]
        .filter(Boolean)
        .join(" ")}
      inert={props.offline}
    >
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
      {view.links ? (
        <ExtraZones {...props} />
      ) : track ? (
        <PhaseTrack {...props} />
      ) : (
        <div className="phase-row">
          <PhaseSlot {...props} />
        </div>
      )}
      <SideArea {...props} side={mine} onPile={setPile} />
      <LinkLines sides={view.sides} />
      <PileDialog {...props} pile={pile} onPile={setPile} onClose={() => setPile(null)} />
    </div>
  );
}
