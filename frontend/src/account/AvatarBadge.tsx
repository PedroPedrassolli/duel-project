import type { Avatar } from "../api.ts";
import { imageUrl } from "../catalog/cards.ts";

const DORMS = ["red", "yellow", "blue"];

export function AvatarBadge(props: { nickname: string; avatar?: Avatar | null; large?: boolean }) {
  const { avatar } = props;
  if (avatar?.image) {
    return (
      <span className="avatar-initial avatar-card" aria-hidden="true">
        <img src={imageUrl(avatar.image, props.large ? "m" : "p")} alt="" decoding="async" />
      </span>
    );
  }
  const dorm = avatar && DORMS.includes(avatar.key) ? ` avatar-${avatar.key}` : "";
  return (
    <span className={`avatar-initial${dorm}`} aria-hidden="true">
      {props.nickname.slice(0, 1).toUpperCase()}
    </span>
  );
}
