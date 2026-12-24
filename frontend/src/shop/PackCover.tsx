import { CardImage } from "../catalog/CardImage.tsx";
import { IMAGE_WIDTHS } from "../catalog/cards.ts";
import { LockIcon } from "../LockIcon.tsx";
import "./packs.css";

export function PackCover({
  image,
  name,
  label,
  locked = false,
  priority,
}: {
  image: number | undefined;
  name?: string;
  label: string;
  locked?: boolean;
  priority: boolean;
}) {
  return (
    <span className="pack-cover" aria-hidden="true">
      <span className="pack-foil">
        <span className="pack-count">{label}</span>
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
        {name && <span className="pack-name">{name}</span>}
      </span>
      {locked && <LockIcon className="pack-lock" />}
    </span>
  );
}
