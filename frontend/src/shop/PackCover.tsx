import { CardImage } from "../catalog/CardImage.tsx";
import { IMAGE_WIDTHS } from "../catalog/cards.ts";
import { LockIcon } from "../LockIcon.tsx";

export function PackCover({
  image,
  locked,
  priority,
}: {
  image: number | undefined;
  locked: boolean;
  priority: boolean;
}) {
  return (
    <span className="pack-cover" aria-hidden="true">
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
      {locked && <LockIcon className="pack-lock" />}
    </span>
  );
}
