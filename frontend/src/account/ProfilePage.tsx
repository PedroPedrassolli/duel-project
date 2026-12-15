import { useState, type FormEvent } from "react";
import { useMutation, useQueryClient } from "@tanstack/react-query";
import { Link } from "react-router";
import { ApiError, type User } from "../api.ts";
import { day, moment } from "../dates.ts";
import { imageUrl } from "../catalog/cards.ts";
import { LoadError } from "../LoadError.tsx";
import { PageNotice } from "../PageNotice.tsx";
import { SignInFirst } from "../SignInFirst.tsx";
import { PlainDialog } from "../PlainDialog.tsx";
import { AvatarBadge } from "./AvatarBadge.tsx";
import { LEDGER } from "./ledger.ts";
import {
  chooseAvatar,
  useDpHistory,
  useProfile,
  type Profile,
  useForgetAccount,
  useLogOut,
  useSession,
  deleteAccount,
} from "./api.ts";
import { duelTotals, levelProgress } from "./profile.ts";
import { TextField } from "./TextField.tsx";
import { useFirstErrorFocus } from "./useFirstErrorFocus.ts";
import { InstallApp } from "../install/InstallApp.tsx";
import { formatNumber } from "../format.ts";
import { queryKeys } from "../queryKeys.ts";
import { BusyButton } from "../BusyButton.tsx";
import { DpAmount } from "../DpAmount.tsx";

const AGE_GROUPS = { "13-17": "13 a 17 anos", "18+": "18 anos ou mais" };

const count = (value: number, one: string, many: string) =>
  `${formatNumber(value)} ${value === 1 ? one : many}`;

const results = (side: Profile["record"]["player"]) =>
  `${count(side.wins, "vitória", "vitórias")}, ${count(side.losses, "derrota", "derrotas")} e ${count(side.draws, "empate", "empates")}`;

export function ProfilePage() {
  const session = useSession();
  const user = session.data?.user;
  const forget = useForgetAccount();
  const [password, setPassword] = useState("");
  const [confirming, setConfirming] = useState(false);
  const destroy = useMutation({
    mutationFn: () => deleteAccount(password),
    onSuccess: forget,
  });
  const profile = useProfile(Boolean(user));
  const history = useDpHistory(Boolean(user));
  const form = useFirstErrorFocus(destroy.error);

  if (destroy.isSuccess) {
    return (
      <PageNotice title="Conta excluída">
        <p role="status">Apagamos sua conta e tudo o que era dela.</p>
        <p>
          <Link to="/">Voltar para o começo</Link>
        </p>
      </PageNotice>
    );
  }
  if (session.isSuccess && !user) {
    return <SignInFirst title="Meu perfil" reason="para ver o seu perfil" />;
  }
  if (!user) return null;

  function submit(event: FormEvent) {
    event.preventDefault();
    if (confirming) destroy.mutate();
    else setConfirming(true);
  }
  const fields = destroy.error instanceof ApiError ? destroy.error.fields : {};

  if (profile.isPending || history.isPending) {
    return (
      <main className="page profile-page">
        <h1>Meu perfil</h1>
        <ProfileHead user={user} profile={undefined} />
        <p role="status">Carregando o perfil…</p>
      </main>
    );
  }

  return (
    <main className="page profile-page">
      <h1>Meu perfil</h1>
      <ProfileHead user={user} profile={profile.data} />
      {profile.isError && (
        <LoadError what="o perfil" error={profile.error} onRetry={() => profile.refetch()} />
      )}
      {profile.data && (
        <>
          <DuelRecord profile={profile.data} />
          <Progress profile={profile.data} />
          <DpHistory history={history} />
        </>
      )}

      <section aria-labelledby="conta" className="profile-section profile-account">
        <h2 id="conta">Conta</h2>
        <div>
          <dl className="account-data">
            <dt>E-mail</dt>
            <dd>
              {user.email} ({user.email_verified ? "confirmado" : "ainda não confirmado"})
            </dd>
            <dt>Apelido</dt>
            <dd>{user.nickname}</dd>
            <dt>Faixa de idade</dt>
            <dd>{AGE_GROUPS[user.age_group]}</dd>
          </dl>
          <LogOutButton />
          <InstallApp />
        </div>
        <div>
          <h3>Seus dados</h3>
          <p>
            Baixe tudo o que guardamos sobre você num arquivo JSON: conta, coleção, decks, duelos,
            DP, reports e o resto.
          </p>
          <p>
            <a className="cta" href="/api/me/export" download>
              Baixar meus dados
            </a>
          </p>
        </div>
        <div>
          <h3>Excluir conta</h3>
          <p>
            Apaga na hora a conta e tudo o que é dela; os duelos com outros jogadores ficam sem o
            seu nome. Não dá para desfazer.
          </p>
          <form ref={form} className="form" onSubmit={submit} noValidate>
            <TextField
              label="Senha"
              type="password"
              autoComplete="current-password"
              hint="Para confirmar que é você."
              value={password}
              onChange={setPassword}
              errors={fields.password}
            />
            {destroy.error && !fields.password && (
              <p role="alert" className="form-error">
                {destroy.error instanceof ApiError
                  ? destroy.error.message
                  : "Sem conexão. Tente de novo."}
              </p>
            )}
            <BusyButton
              type="submit"
              className="danger"
              busy={destroy.isPending}
              disabled={password === ""}
            >
              {confirming ? "Confirmar: excluir minha conta" : "Excluir minha conta"}
            </BusyButton>
          </form>
        </div>
      </section>
    </main>
  );
}

function LogOutButton() {
  const logOut = useLogOut();
  return (
    <p className="account-actions">
      <Link to="/desafios">Ver as missões e os desafios</Link>
      <BusyButton
        type="button"
        className="cta secondary"
        busy={logOut.isPending}
        onClick={() => logOut.mutate()}
      >
        Sair da conta
      </BusyButton>
    </p>
  );
}

function ProfileHead(props: { user: User; profile: Profile | undefined }) {
  const { user, profile } = props;
  const [choosing, setChoosing] = useState(false);
  const progress = profile && levelProgress(profile.next_level);
  return (
    <div className="profile-head">
      <AvatarBadge nickname={user.nickname} avatar={user.avatar} />
      <p className="profile-name">{user.nickname}</p>
      <p className="profile-chips">
        <span className="level-chip">Nível {user.level}</span>
        <DpAmount className="wallet-chip" value={user.dp} />
      </p>
      {profile && (
        <div className="profile-more">
          <p className="hint">Membro desde {day(profile.member_since)}</p>
          {progress ? (
            <p className="profile-level">
              <progress value={progress.done} max={progress.span} aria-hidden="true" />
              <span>
                {formatNumber(progress.missing)} DP de duelos para o nível {user.level + 1}
              </span>
            </p>
          ) : (
            <p className="hint">Nível máximo.</p>
          )}
          <button type="button" className="secondary" onClick={() => setChoosing(true)}>
            Trocar avatar
          </button>
        </div>
      )}
      {profile && (
        <AvatarDialog
          open={choosing}
          user={user}
          profile={profile}
          onClose={() => setChoosing(false)}
        />
      )}
    </div>
  );
}

function AvatarDialog(props: { open: boolean; user: User; profile: Profile; onClose: () => void }) {
  const client = useQueryClient();
  const choose = useMutation({
    mutationFn: chooseAvatar,
    onSuccess: (user) => {
      client.setQueryData(queryKeys.session, (old: object | undefined) => old && { ...old, user });
      void client.invalidateQueries({ queryKey: queryKeys.profile });
    },
  });
  const current = props.user.avatar?.key;
  return (
    <PlainDialog id="avatar-title" title="Trocar avatar" open={props.open} onClose={props.onClose}>
      <ul className="avatar-choices">
        {props.profile.avatars.map((choice) => (
          <li key={choice.key}>
            <BusyButton
              type="button"
              aria-pressed={choice.key === current}
              busy={choose.isPending}
              disabled={!choice.unlocked}
              aria-describedby={choice.unlocked ? undefined : `avatar-${choice.key}-dica`}
              onClick={() => choose.mutate(choice.key)}
            >
              <AvatarBadge
                nickname={props.user.nickname}
                avatar={{ key: choice.key, image: choice.image ?? undefined }}
              />
              <span>{choice.label}</span>
            </BusyButton>
            {!choice.unlocked && (
              <span id={`avatar-${choice.key}-dica`} className="hint">
                Vença {choice.label} para liberar
              </span>
            )}
          </li>
        ))}
      </ul>
      {choose.isError && (
        <p role="alert" className="form-error">
          {choose.error.message}
        </p>
      )}
      {choose.isSuccess && <p role="status">Avatar trocado.</p>}
    </PlainDialog>
  );
}

function DuelRecord({ profile }: { profile: Profile }) {
  const { record } = profile;
  const totals = duelTotals(record);
  return (
    <section aria-labelledby="perfil-duelos" className="profile-section">
      <h2 id="perfil-duelos">Duelos</h2>
      {totals.duels === 0 ? (
        <p>
          Você ainda não duelou. <Link to="/jogar">Jogue seu primeiro duelo</Link>
        </p>
      ) : (
        <>
          <dl className="profile-stats">
            <div>
              <dt>Duelos</dt>
              <dd>{formatNumber(totals.duels)}</dd>
            </div>
            <div>
              <dt>Vitórias</dt>
              <dd>{totals.rate}%</dd>
            </div>
            <div>
              <dt>Sequência de vitórias</dt>
              <dd>{formatNumber(record.streak)}</dd>
            </div>
            <div>
              <dt>Melhor sequência</dt>
              <dd>{formatNumber(record.best_streak)}</dd>
            </div>
            <div>
              <dt>Desistências</dt>
              <dd>{formatNumber(record.surrenders)}</dd>
            </div>
          </dl>
          <ul className="profile-results">
            <li>Contra jogadores: {results(record.player)}</li>
            <li>Contra personagens: {results(record.character)}</li>
          </ul>
          <p>
            <Link to="/replays">Ver os replays dos últimos 7 dias</Link>
          </p>
        </>
      )}
    </section>
  );
}

function Progress({ profile }: { profile: Profile }) {
  const { characters, challenges, collection } = profile;
  return (
    <section aria-labelledby="perfil-progresso" className="profile-section profile-half">
      <h2 id="perfil-progresso">Progresso</h2>
      <ul className="profile-progress">
        <li>
          <Link to="/personagens">Personagens vencidos</Link>: {characters.beaten} de{" "}
          {characters.total}
          {characters.cards.length > 0 && (
            <ul className="profile-cards" aria-label="Cartas ganhas">
              {characters.cards.map((card) => (
                <li key={card.name}>
                  {card.image ? (
                    <img src={imageUrl(card.image, "p")} alt={card.name} width={56} height={82} />
                  ) : (
                    card.name
                  )}
                </li>
              ))}
            </ul>
          )}
        </li>
        <li>
          <Link to="/desafios">Desafios</Link>: {challenges.done} de {challenges.total}
        </li>
        <li>
          <Link to="/colecao">Coleção</Link>: {formatNumber(collection.owned)} de{" "}
          {formatNumber(collection.cards)} cartas ({collection.percent.toLocaleString("pt-BR")}%)
        </li>
        <li>
          <Link to="/decks">Decks</Link>: {profile.decks}
        </li>
      </ul>
    </section>
  );
}

function DpHistory({ history }: { history: ReturnType<typeof useDpHistory> }) {
  const rows = history.data?.pages.flatMap((page) => page.data) ?? [];
  return (
    <section aria-labelledby="perfil-dp" className="profile-section profile-half">
      <h2 id="perfil-dp">Extrato de DP</h2>
      {history.isError && (
        <LoadError what="o extrato" error={history.error} onRetry={() => history.refetch()} />
      )}
      {history.isSuccess && rows.length === 0 && <p>Nenhuma movimentação ainda.</p>}
      <ul className="admin-rows">
        {rows.map((row) => (
          <li key={row.id}>
            <span>
              <strong>
                {row.amount > 0 ? "+" : ""}
                {formatNumber(row.amount)} DP
              </strong>
              : {LEDGER[row.reason] ?? row.reason}
              {row.note && ` (${row.note})`}
            </span>
            <span className="hint">
              Saldo {formatNumber(row.balance_after)} DP, em {moment(row.created_at)}
            </span>
          </li>
        ))}
      </ul>
      {history.hasNextPage && (
        <p className="actions">
          <BusyButton
            type="button"
            className="secondary"
            busy={history.isFetchingNextPage}
            onClick={() => history.fetchNextPage()}
          >
            Carregar mais
          </BusyButton>
        </p>
      )}
    </section>
  );
}
