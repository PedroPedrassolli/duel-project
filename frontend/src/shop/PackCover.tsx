import { CardImage } from "../catalog/CardImage.tsx";
import { IMAGE_WIDTHS } from "../catalog/cards.ts";
import { LockIcon } from "../LockIcon.tsx";

export function PackCover({
  image,
  name,
  cards,
  locked,
  priority,
}: {
  image: number | undefined;
  name: string;
  cards: number;
  locked: boolean;
  priority: boolean;
}) {
  return (
    <span className="pack-cover" aria-hidden="true">
      <span className="pack-foil">
        <span className="pack-count">{cards} cartas</span>
        <span className="card-art pack-window">
          {image !== undefined && (
            <CardImage
              card={{ image }}
              size="m"
              width={IMAGE_WIDTHS.m}
              height={391}
              lazy
              priority={priority}
            />
          )}
        </span>
        <span className="pack-name">{name}</span>
      </span>
      {locked && <LockIcon className="pack-lock" />}
    </span>
  );
}
