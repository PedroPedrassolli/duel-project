import { Link } from "react-router";
import { ExternalLink } from "../ExternalLink.tsx";
import { LegalVersion } from "./LegalVersion.tsx";
import { ContactEmail } from "./ContactEmail.tsx";
import { BRAND } from "../brand.ts";

const SOURCE_URL = "https://github.com/PedroPedrassolli/duel-project";

export function TermsPage() {
  return (
    <main className="page legal">
      <h1>Termos de uso</h1>
      <LegalVersion />
      <ol>
        <li>
          <strong>O que é o {BRAND}.</strong> Um projeto de fã, sem fins lucrativos, para jogar
          duelos de cartas online. O código é aberto, sob a licença AGPL-3.0 (
          <ExternalLink href={SOURCE_URL}>código-fonte</ExternalLink>). Não temos ligação com a
          Konami nem aprovação dela; Yu-Gi-Oh! é marca registrada da Konami. Os dados das cartas vêm
          da Yugipedia (CC BY-SA); as imagens, do YGOPRODeck e da Yugipedia, com o verso; e 39
          cartas do anime são montagens de artistas do DeviantArt: AlanMac95, benux69, exile0025,
          florinu123, Gena97Random, grezar, JAM4077, LigerrFanArt, manticoreGreltin125,
          The-KC-Express e YuaraSerenah.
        </li>
        <li>
          <strong>Quem pode criar conta.</strong> Quem tem 13 anos ou mais. Quem tem menos de 18
          deve usar com o conhecimento dos pais ou responsáveis. Uma conta por pessoa, com dados
          verdadeiros. Cuidar da senha é com você.
        </li>
        <li>
          <strong>Como se comportar.</strong> Apelido sem palavrão nem ofensa. Nada de trapaça, de
          explorar falha do jogo (se achar uma, avise) ou de usar programa para jogar por você.
          Podemos suspender ou apagar a conta de quem descumprir estas regras.
        </li>
        <li>
          <strong>Cartas, DP e pacotes.</strong> Tudo no jogo é virtual, não vale dinheiro e não
          pode ser vendido nem trocado fora do jogo. Como o projeto está em construção, regras,
          cartas e saldos podem mudar ou ser reiniciados.
        </li>
        <li>
          <strong>Sem garantia.</strong> O site é oferecido como está: pode sair do ar, mudar ou
          acabar, e dados podem se perder. Não cobramos nada e não prometemos funcionamento
          contínuo.
        </li>
        <li>
          <strong>Mudanças.</strong> Quando estes termos mudarem, avisamos no site. Continuar usando
          depois do aviso é aceitar a versão nova.
        </li>
        <li>
          <strong>Contato.</strong> <ContactEmail />.
        </li>
      </ol>
      <p>
        Veja também a <Link to="/privacidade">Política de privacidade</Link>.
      </p>
    </main>
  );
}
