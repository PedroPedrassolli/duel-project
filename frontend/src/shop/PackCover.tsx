import { CardImage } from "../catalog/CardImage.tsx";
import { IMAGE_WIDTHS } from "../catalog/cards.ts";
import { LockIcon } from "../LockIcon.tsx";

export function PackCover({
  image,
  name,
  locked,
  priority,
}: {
  image: number | undefined;
  name: string;
  locked: boolean;
  priority: boolean;
}) {
  return (
    <span className="pack-cover" aria-hidden="true">
      <span className="pack-foil">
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
