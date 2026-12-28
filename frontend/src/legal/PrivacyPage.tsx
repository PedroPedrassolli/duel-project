import { Link } from "react-router";
import { LegalVersion } from "./LegalVersion.tsx";
import { ContactEmail } from "./ContactEmail.tsx";
import { BRAND } from "../brand.ts";

const STORED_DATA = [
  ["E-mail", "Entrar, confirmar a conta e trocar a senha"],
  ["Senha", "Entrar. Guardamos só um resumo criptográfico (bcrypt), nunca a senha"],
  ["Apelido", "Mostrar você para os outros jogadores"],
  [
    "Faixa de idade (13 a 17 ou 18+)",
    "Cumprir a idade mínima. A data de nascimento serve só para calcular a faixa e não é guardada",
  ],
  [
    "Datas de criação da conta, do aceite dos termos e desta política, de confirmação do e-mail, de cada login e do último acesso",
    "Funcionar e manter a conta segura. Não guardamos IP nem navegador do login",
  ],
  ["Coleção e decks", "O jogo em si"],
  [
    "Duelos: o deck usado, as jogadas e o resultado",
    "Mostrar o replay e a lista dos seus duelos. Cada duelo sai do banco 7 dias depois de acabar",
  ],
  [
    "Avatar escolhido",
    "Mostrar você para os outros jogadores, ao lado do apelido, nas salas e nos replays",
  ],
  [
    "Resumo dos seus duelos (vitórias, derrotas, empates, desistências e sequências)",
    "Mostrar o seu perfil, que só você vê",
  ],
  [
    "Suspensões e ajustes de DP feitos pela moderação, com o motivo e a data",
    "Fazer valer estas regras. Se a conta for excluída, o registro continua, sem ligação com ela",
  ],
  [
    "Reports de problema que você mandar: o motivo, o texto, a carta, o navegador e o que vai junto (tela, versão do app, erros recentes e, no duelo, a partida)",
    "Achar e corrigir o problema. O report some 90 dias depois de resolvido ou descartado; sem login, ele não fica ligado a conta nenhuma",
  ],
];

export function PrivacyPage() {
  return (
    <main className="page legal">
      <h1>Política de privacidade</h1>
      <LegalVersion />

      <h2>Quem cuida dos seus dados</h2>
      <p>
        Pedro Pedrassolli, mantenedor do {BRAND}, é o controlador dos dados (LGPD). Contato:{" "}
        <ContactEmail />.
      </p>

      <h2>O que guardamos e por quê</h2>
      <table>
        <thead>
          <tr>
            <th scope="col">Dado</th>
            <th scope="col">Para quê</th>
          </tr>
        </thead>
        <tbody>
          {STORED_DATA.map(([data, purpose]) => (
            <tr key={data}>
              <td>{data}</td>
              <td>{purpose}</td>
            </tr>
          ))}
        </tbody>
      </table>
      <p>
        A base legal é a execução do serviço que você pediu ao criar a conta (art. 7º, V) e, para a
        segurança, o legítimo interesse (art. 7º, IX).
      </p>

      <h2>Segurança</h2>
      <p>
        Para frear quem tenta adivinhar senhas ou encher o site de pedidos, contamos as tentativas
        de login, cadastro e troca de senha por e-mail e por endereço IP, e os reports de problema e
        as medidas de desempenho por endereço IP. Esses contadores somem em até 1 hora. A hospedagem
        também registra os acessos (IP e navegador) por pouco tempo, para manter o site no ar. Todo
        o site usa HTTPS.
      </p>

      <h2>Desempenho</h2>
      <p>
        Para saber se o site está rápido, o navegador manda, quando você sai de uma página, quanto
        tempo a tela levou para aparecer e responder (as métricas Web Vitals), quanto durou cada
        parte da resposta (espera, DNS, conexão e resposta), quanto a maior parte da tela levou para
        começar a baixar, baixar e ser desenhada, se a página abriu de novo, foi recarregada ou veio
        do botão voltar, e qual parte da tela demorou mais ou pulou, pelo nome técnico do elemento
        (como <code>img.hero-card</code>), nunca pelo que está escrito nela. Vão junto a tela, sem
        os números de duelo ou de sala, e o tipo de aparelho (celular ou computador). Essas medidas
        não ficam ligadas à sua conta nem ao IP e somem em 28 dias.
      </p>

      <h2>Cookies</h2>
      <p>
        Só os necessários: um para manter você logado (<code>session_id</code>) e um de segurança
        contra ataques de outros sites (<code>_gx_session</code>). Não usamos cookie de propaganda
        nem de estatística. O navegador também guarda a língua escolhida para o texto das cartas,
        uma cópia do catálogo para abrir mais rápido e, da sua conta, as escolhas do duelo, o último
        deck usado contra os personagens, o rascunho de um report e um resumo da tela inicial
        (apelido, personagens, totais da coleção e dos desafios e DP), para ela abrir na hora; sair
        da conta apaga esses quatro.
      </p>

      <h2>Com quem os dados ficam</h2>
      <p>
        Usamos serviços de terceiros, que tratam os dados só para nos atender: Google Cloud
        (hospedagem, com servidor em São Paulo), Supabase (banco de dados, em São Paulo), Brevo
        (envio de e-mail), GitHub (cópia de segurança criptografada), Cloudflare (imagens das
        cartas, sem dado de conta) e Slack (aviso de report novo para o mantenedor, sem dado de
        conta nem o texto do report). Algumas dessas empresas ficam fora do Brasil, o que é uma
        transferência internacional de dados (art. 33). Não vendemos dados nem usamos para
        propaganda.
      </p>

      <h2>Por quanto tempo</h2>
      <p>
        Enquanto a conta existir. Ao excluir a conta, apagamos na hora a conta, a coleção, os decks
        e os reports de problema. Uma vez por semana fazemos uma cópia de segurança criptografada do
        banco, que fica guardada por 30 dias: o que você apagar some também das cópias em até 30
        dias.
      </p>

      <h2>Seus direitos (art. 18)</h2>
      <p>
        Em <Link to="/perfil">Meu perfil</Link> você baixa todos os seus dados (num arquivo JSON) e
        exclui a conta. Para corrigir um dado, tirar uma dúvida ou fazer outro pedido, escreva para{" "}
        <ContactEmail />.
      </p>

      <h2>Crianças e adolescentes</h2>
      <p>
        O cadastro é a partir dos 13 anos. Pedimos o mínimo de dados e não mostramos propaganda.
      </p>

      <h2>Mudanças</h2>
      <p>Quando esta política mudar, avisamos no site.</p>
      <p>
        Veja também os <Link to="/termos">Termos de uso</Link>.
      </p>
    </main>
  );
}
