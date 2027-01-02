import type { FieldCard } from "./api.ts";
import type { Props } from "./boardTypes.ts";
import { CardImage } from "../catalog/CardImage.tsx";
import { chainLinksByPlace, targetPlaces } from "./actionable.ts";
import { CardView } from "./CardView.tsx";
import { ChainBadge } from "./ChainBadge.tsx";
import { LockedMark } from "./LockedMark.tsx";
import { LinkArrows } from "./LinkArrows.tsx";
import { sameZone } from "./linkArrows.ts";
import { PointedMarks } from "./PointedMarks.tsx";
import { ZoneButton } from "./ZoneButton.tsx";

type MonsterZoneProps = Props & {
  place: string;
  card: FieldCard | null | undefined;
  className?: string;
};

export function MonsterZone(props: MonsterZoneProps) {
  const { place, card, zones, ghost } = props;
  const names = [place, sameZone(place)].filter((name) => name !== undefined);
  const has = (places: Pick<Set<string>, "has"> | undefined) =>
    names.some((name) => places?.has(name)) || undefined;
  const free = names.find((name) => zones?.free.has(name)) ?? place;
  const links = chainLinksByPlace(props.chain);
  const marks = props.pointed?.get(place);
  const preview = ghost && names.includes(ghost.place) ? props.cards.get(ghost.code) : undefined;
  return (
    <li
      className={props.className ? `zone ${props.className}` : "zone"}
      data-place={place}
      data-pointed={marks ? true : undefined}
      data-fresh={names.includes(props.freshPlace ?? "") || undefined}
      data-actionable={has(props.actionable)}
      data-target={has(targetPlaces(props.chain))}
      data-free={has(zones?.free)}
      data-suggested={names.includes(zones?.suggested ?? "") || undefined}
      data-ghost={preview ? true : undefined}
    >
      <PointedMarks marks={marks} />
      <LockedMark on={!card && props.locked?.has(place)} />
      {card && <CardView key={card.code} {...props} card={card} place={place} />}
      {preview && (
        <>
          <span className="card ghost" aria-hidden="true">
            <CardImage card={preview} size="p" width={56} height={82} />
          </span>
          {preview.arrows !== undefined && <LinkArrows arrows={preview.arrows} place={place} />}
        </>
      )}
      <ZoneButton
        {...props}
        place={free}
        pressed={ghost ? names.includes(ghost.place) : undefined}
      />
      <ChainBadge links={links.get(place)} />
    </li>
  );
}
