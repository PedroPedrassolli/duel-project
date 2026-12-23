import { Link } from "react-router";
import { AvatarBadge } from "../account/AvatarBadge.tsx";
import { eraLimitText } from "../eras/eras.ts";
import type { RoomSummary } from "./api.ts";
import { decisionChip, duelChip } from "./times.ts";

export function RoomCard({ room }: { room: RoomSummary }) {
  return (
    <li className="room-card">
      <AvatarBadge nickname={room.owner} avatar={room.owner_avatar} />
      <h3>
        <Link to={`/salas/${room.code}`}>Sala de {room.owner}</Link>
      </h3>
      <span className="room-seats">
        {room.players} de {room.seats}
      </span>
      <ul className="room-chips" aria-label="Regras">
        {room.max_era && <li className="era-limit">{eraLimitText(room.max_era)}</li>}
        <li>{room.banlist ? "Banlist do jogo" : "Sem banlist"}</li>
        <li>{room.destiny_draw ? "Com Saque do Destino" : "Sem Saque do Destino"}</li>
        <li>{decisionChip(room.decision_seconds)}</li>
        <li>{duelChip(room.duel_minutes)}</li>
      </ul>
      <Link
        className="cta room-enter"
        to={`/salas/${room.code}`}
        aria-label={`Entrar na sala de ${room.owner}`}
      >
        Entrar
      </Link>
    </li>
  );
}
