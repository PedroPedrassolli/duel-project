import type { Avatar } from "../api.ts";
import { imageUrl } from "../catalog/cards.ts";
import { colorClass } from "./avatar.ts";

export function AvatarBadge(props: { nickname: string; avatar?: Avatar | null; large?: boolean }) {
  const { avatar } = props;
  if (avatar?.image) {
    return (
      <span className="avatar-initial avatar-card" aria-hidden="true">
        <img src={imageUrl(avatar.image, props.large ? "m" : "p")} alt="" decoding="async" />
      </span>
    );
  }
  return (
    <span className={`avatar-initial${colorClass(avatar)}`} aria-hidden="true">
      {props.nickname.slice(0, 1).toUpperCase()}
    </span>
  );
}
