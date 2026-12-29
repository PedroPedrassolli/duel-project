import type { Avatar } from "../api.ts";

const COLORS = ["red", "yellow", "blue"];

export const colorClass = (avatar?: Avatar | null) =>
  avatar && COLORS.includes(avatar.key) ? ` avatar-${avatar.key}` : "";
