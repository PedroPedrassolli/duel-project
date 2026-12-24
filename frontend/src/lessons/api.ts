import { useQuery } from "@tanstack/react-query";
import { request } from "../api.ts";
import type { EngineCard, MatchState } from "../duel/api.ts";
import type { EraId } from "../eras/eras.ts";

export type Trail = "basico" | EraId;
export type LessonSummary = {
  id: string;
  trail: Trail;
  name: string;
  summary: string;
  done?: boolean;
};
export type LessonState = Omit<MatchState, "id" | "players">;
export type LessonStep = {
  text: string;
  alone?: boolean;
  answer: Record<string, unknown>;
  state: LessonState;
};
export type Lesson = {
  id: string;
  trail: Trail;
  name: string;
  ending: string;
  cards: Record<string, EngineCard>;
  steps: LessonStep[];
  end: LessonState;
};

export const useLessons = () =>
  useQuery({
    queryKey: ["lessons"],
    queryFn: async () => (await request<{ data: LessonSummary[] }>("GET", "/api/lessons")).data,
  });

export const useLesson = (id: string) =>
  useQuery({
    queryKey: ["lessons", id],
    queryFn: async () => (await request<{ data: Lesson }>("GET", `/api/lessons/${id}`)).data,
    staleTime: Infinity,
  });
