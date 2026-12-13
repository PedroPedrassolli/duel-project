import { ApiError } from "../api.ts";

export function errorMessage(error: Error) {
  return error instanceof ApiError ? error.message : "Sem conexão. Tente de novo.";
}
