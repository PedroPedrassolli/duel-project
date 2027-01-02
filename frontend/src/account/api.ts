import { useInfiniteQuery, useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import { request, type Avatar, type User } from "../api.ts";
import { forgetPersonalData } from "../browserData.ts";
import { forgetHomeSnapshot } from "../homeSnapshot.ts";
import { isPersonalQuery, queryKeys } from "../queryKeys.ts";
import type { EraId } from "../eras/eras.ts";
import { sessionWithEras } from "../eras/session.ts";

export function useSession() {
  return useQuery({
    queryKey: queryKeys.session,
    queryFn: sessionWithEras,
    staleTime: 5 * 60 * 1000,
  });
}

function useRefreshSession() {
  const client = useQueryClient();
  return () => {
    forgetHomeSnapshot();
    client.removeQueries({ predicate: (query) => isPersonalQuery(query.queryKey) });
    return client.invalidateQueries({ queryKey: queryKeys.session });
  };
}

export function useForgetAccount() {
  const refresh = useRefreshSession();
  return () => {
    forgetPersonalData(localStorage, sessionStorage);
    return refresh();
  };
}

export function useLogIn() {
  const refresh = useRefreshSession();
  return useMutation({
    mutationFn: (form: { email: string; password: string }) =>
      request<{ user: User }>("POST", "/api/session", form),
    onSuccess: refresh,
  });
}

type SignUpForm = {
  email: string;
  password: string;
  nickname: string;
  birth_date: string;
  terms_accepted: boolean;
};

export function useSignUp() {
  const refresh = useRefreshSession();
  return useMutation({
    mutationFn: (form: SignUpForm) => request<{ user: User }>("POST", "/api/registrations", form),
    onSuccess: refresh,
  });
}

export function useLogOut() {
  const forget = useForgetAccount();
  return useMutation({ mutationFn: () => request("DELETE", "/api/session"), onSuccess: forget });
}

type Results = { wins: number; losses: number; draws: number };

export type AvatarChoice = {
  key: string;
  label: string;
  unlocked: boolean;
  image?: number | null;
  era?: EraId;
};

export type Profile = {
  nickname: string;
  avatar: Avatar | null;
  member_since: string;
  level: number;
  dp: number;
  next_level: { earned: number; from: number; to: number } | null;
  record: {
    player: Results;
    character: Results;
    surrenders: number;
    streak: number;
    best_streak: number;
  };
  characters: { beaten: number; total: number; cards: { name: string; image: number | null }[] };
  challenges: { done: number; total: number };
  collection: { owned: number; cards: number; percent: number };
  decks: number;
  avatars: AvatarChoice[];
};

export type DpMovement = {
  id: number;
  amount: number;
  balance_after: number;
  reason: string;
  note: string | null;
  created_at: string;
};

export function useProfile(enabled: boolean) {
  return useQuery({
    queryKey: queryKeys.profile,
    queryFn: async () => (await request<{ data: Profile }>("GET", "/api/me/profile")).data,
    enabled,
  });
}

export function useDpHistory(enabled: boolean) {
  return useInfiniteQuery({
    queryKey: queryKeys.dpHistory,
    queryFn: ({ pageParam }) =>
      request<{ data: DpMovement[]; meta: { next: number | null } }>(
        "GET",
        pageParam ? `/api/me/dp?before=${pageParam}` : "/api/me/dp",
      ),
    initialPageParam: 0,
    getNextPageParam: (page) => page.meta.next ?? undefined,
    enabled,
  });
}

export const chooseAvatar = async (avatar: string) =>
  (await request<{ user: User }>("PATCH", "/api/me/avatar", { avatar })).user;

export const resendVerification = () => request("POST", "/api/email_verification");

export const verifyEmail = (token: string) =>
  request("PATCH", "/api/email_verification", { token });

export const askPasswordReset = (email: string) => request("POST", "/api/password", { email });

export const resetPassword = (token: string, password: string) =>
  request("PATCH", "/api/password", { token, password });

export const deleteAccount = (password: string) => request("DELETE", "/api/me", { password });
