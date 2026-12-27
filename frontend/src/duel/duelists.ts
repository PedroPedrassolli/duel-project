import type { Avatar } from "../api.ts";

export type Duelist = { team: number; nickname: string; avatar?: Avatar | null };

export type Portraits = Map<number, Avatar | null | undefined>;

export const namesOf = (players: Duelist[]) =>
  [0, 1].map((team) => players.find((player) => player.team === team)?.nickname ?? "Duelista");

export const portraitsOf = (players: Duelist[]): Portraits =>
  new Map(players.map((player) => [player.team, player.avatar]));
