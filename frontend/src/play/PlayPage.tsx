import { Link } from "react-router";
import { useSession } from "../account/api.ts";
import { useCharacters } from "../characters/api.ts";
import { useOpenRooms } from "../rooms/api.ts";
import { RoomCard } from "../rooms/RoomCard.tsx";
import { ChallengerHero } from "./ChallengerHero.tsx";
import { PlayDoor } from "./PlayDoor.tsx";

export function PlayPage() {
  const user = useSession().data?.user;
  const characters = useCharacters(Boolean(user));
  const rooms = useOpenRooms(Boolean(user));
  const open = rooms.data?.open ?? [];

  if (user && (characters.isPending || rooms.isPending)) {
    return (
      <main className="page play">
        <h1>Jogar</h1>
        <p role="status">Carregando…</p>
      </main>
    );
  }

  const rival = characters.data?.characters;
  return (
    <main className="page play">
      <h1>Jogar</h1>
      <ul className="play-doors">
        <li className="challenger-door">
          {rival && rival.length > 0 ? (
            <ChallengerHero characters={rival} friends={false} card={false} />
          ) : (
            <PlayDoor
              kicker="Contra o computador"
              title="Personagens"
              text="O computador joga com os decks do anime. Vencer libera o próximo, e a primeira vitória contra cada um dá a carta dele."
              to="/personagens"
              action="Ver os personagens"
              art={46986414}
            />
          )}
        </li>
        <li>
          <PlayDoor
            kicker="Lições na mesa"
            title="Aprender"
            text="Do primeiro ataque à Invocação-Pêndulo, uma lição curta para cada mecânica."
            to="/aprender"
            action="Ver as lições"
            art={46986414}
          />
        </li>
        <li>
          <PlayDoor
            kicker="Com os amigos"
            title="Salas"
            text="Crie uma sala e mande o código, ou entre numa sala aberta. Para uma melhor de 3, é só jogar a revanche."
            to="/salas"
            action="Criar ou entrar"
            art={57116033}
          />
        </li>
        <li>
          <PlayDoor
            kicker="Últimos 7 dias"
            title="Replays"
            text="Reveja seus duelos lance por lance, contra jogadores e personagens."
            to="/replays"
            action="Ver replays"
            art={24094653}
          />
        </li>
      </ul>

      {user && (
        <section aria-labelledby="open-rooms-title" className="play-rooms">
          <h2 id="open-rooms-title">Salas abertas</h2>
          {rooms.isSuccess && open.length === 0 && (
            <p className="muted">
              Nenhuma sala aberta agora. <Link to="/salas">Crie uma</Link> e mande o código para um
              amigo.
            </p>
          )}
          {open.length > 0 && (
            <>
              <ul className="room-cards">
                {open.slice(0, 3).map((room) => (
                  <RoomCard key={room.code} room={room} />
                ))}
              </ul>
              {open.length > 3 && (
                <p>
                  <Link to="/salas">{`Ver as ${open.length} salas`}</Link>
                </p>
              )}
            </>
          )}
        </section>
      )}
    </main>
  );
}
