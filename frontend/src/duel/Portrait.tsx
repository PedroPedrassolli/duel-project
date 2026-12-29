import type { Avatar } from "../api.ts";
import { colorClass } from "../account/avatar.ts";
import { imageUrl } from "../catalog/cards.ts";
import { initial } from "./lpGauge.ts";

export function Portrait({ name, avatar }: { name: string; avatar?: Avatar | null }) {
  return (
    <span className={`side-portrait${colorClass(avatar)}`} aria-hidden="true">
      {avatar?.image ? (
        <img src={imageUrl(avatar.image, "p")} alt="" decoding="async" />
      ) : (
        initial(name)
      )}
    </span>
  );
}
