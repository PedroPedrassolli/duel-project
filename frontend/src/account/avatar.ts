import type { Avatar } from "../api.ts";

const DORMS = ["red", "yellow", "blue"];

export const dormClass = (avatar?: Avatar | null) =>
  avatar && DORMS.includes(avatar.key) ? ` avatar-${avatar.key}` : "";
