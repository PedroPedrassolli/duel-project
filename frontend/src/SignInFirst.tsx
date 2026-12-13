import { useLocation, Link } from "react-router";
import { PageNotice } from "./PageNotice.tsx";

export function SignInFirst({ title, reason }: { title: string; reason: string }) {
  const { pathname, search } = useLocation();
  return (
    <PageNotice title={title}>
      <p>
        <Link to="/entrar" state={{ from: pathname + search }}>
          Entre na sua conta
        </Link>{" "}
        {reason}.
      </p>
    </PageNotice>
  );
}
